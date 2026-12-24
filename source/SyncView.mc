import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class SyncView extends WatchUi.View {

    private var _code as String or Null = null;
    private var _status as String;
    private var _api as BusEtaApi or Null = null;
    private var _pollBackoff as PollBackoff;
    private var _retryTimer as Timer.Timer or Null = null;
    private var _polling as Boolean = false;
    private var _lastAppliedVersion as Number = 0;
    private var _qrRows as Array<String>? = null;
    private var _isActive as Boolean = false;
    private var _createAttempt as Number = 0;
    private var _awaitingManualRetry as Boolean = false;

    function initialize() {
        View.initialize();
        _status = WatchUi.loadResource(Rez.Strings.loading) as String;
        _api = new BusEtaApi();
        _pollBackoff = new PollBackoff(
            BusEtaConstants.SYNC_POLL_MS,
            BusEtaConstants.SYNC_POLL_CAP_MS
        );
    }

    function onShow() as Void {
        _isActive = true;
        // Resume existing session after Confirmation NO; only create once.
        if (_code == null) {
            startSession();
        } else if ((_code as String).length() >= 6) {
            startPolling();
        }
    }

    function onHide() as Void {
        _isActive = false;
        stopPolling();
        stopRetryTimer();
    }

    function hasActiveSession() as Boolean {
        return _code != null && (_code as String).length() >= 6;
    }

    function sessionCode() as String or Null {
        return _code;
    }

    //! Public so SyncDelegate can re-request a session after cold-start failure.
    function startSession() as Void {
        stopPolling();
        stopRetryTimer();
        _code = null;
        _qrRows = null;
        _lastAppliedVersion = 0;
        _createAttempt = 0;
        _awaitingManualRetry = false;
        _status = WatchUi.loadResource(Rez.Strings.loading) as String;
        WatchUi.requestUpdate();
        requestCreateSession();
    }

    //! Stop polling, DELETE the session (marks CLOSED), then pop this view.
    function closeSessionAndExit() as Void {
        var code = _code;
        stopPolling();
        stopRetryTimer();
        _isActive = false;
        _code = null;
        if (code != null && (code as String).length() >= 6) {
            _api.closeSyncSession(code as String, method(:onCloseResponse));
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function onCloseResponse(code as Number, data as Lang.Object?) as Void {
        // Fire-and-forget: web polls status and shows 已斷線 when CLOSED.
    }

    private function requestCreateSession() as Void {
        if (!_isActive) {
            return;
        }
        var body = FavoriteStorage.syncCreateBody();
        _api.createSyncSession(body, method(:onCreateResponse));
    }

    function onCreateResponse(code as Number, data as Lang.Object?) as Void {
        if (!_isActive) {
            return;
        }
        if (code != 200 || !(data instanceof Dictionary)) {
            if (code != 401 && _createAttempt == 0) {
                // Cold-start / BLE timeout: auto-retry once after a short delay.
                _createAttempt = 1;
                _status = WatchUi.loadResource(Rez.Strings.sync_waking) as String;
                WatchUi.requestUpdate();
                stopRetryTimer();
                _retryTimer = new Timer.Timer();
                _retryTimer.start(method(:onCreateRetry), BusEtaConstants.SYNC_CREATE_RETRY_MS, false);
                return;
            }
            _awaitingManualRetry = true;
            if (code == 401) {
                _status = WatchUi.loadResource(Rez.Strings.error_unauthorized) as String;
            } else {
                var net = WatchUi.loadResource(Rez.Strings.error_network) as String;
                _status = net + " (" + code.format("%d") + ")";
            }
            WatchUi.requestUpdate();
            return;
        }
        var dict = data as Dictionary;
        var c = JsonUtil.syncCodeFromResponse(dict);
        if (c == null || c.length() < 6) {
            _awaitingManualRetry = true;
            _status = WatchUi.loadResource(Rez.Strings.error_network) as String;
            WatchUi.requestUpdate();
            return;
        }
        _code = c;
        var initialVersion = JsonUtil.versionFromResponse(dict);
        if (initialVersion != null) {
            _lastAppliedVersion = initialVersion;
        }
        // Server-computed modules only — never encode QR on-device (IQ! on Mk3).
        _qrRows = JsonUtil.qrRowsFromResponse(dict);
        _status = WatchUi.loadResource(Rez.Strings.sync_pending) as String;
        startPolling();
        WatchUi.requestUpdate();
    }

    function onCreateRetry() as Void {
        _retryTimer = null;
        if (!_isActive) {
            return;
        }
        _status = WatchUi.loadResource(Rez.Strings.sync_retrying) as String;
        WatchUi.requestUpdate();
        requestCreateSession();
    }

    function pollOnce() as Void {
        if (!_isActive || _code == null || (_code as String).length() == 0 || _polling) {
            return;
        }
        _polling = true;
        // Conditional poll: backend returns 304 when version has not advanced.
        _api.fetchSyncSession(_code as String, _lastAppliedVersion, method(:onFetchResponse));
    }

    function onFetchResponse(code as Number, data as Lang.Object?) as Void {
        _polling = false;
        if (!_isActive) {
            return;
        }
        // 304 Not Modified = successful no-change heartbeat: reset backoff, no storage write.
        if (code == 304) {
            _pollBackoff.onSuccess();
            scheduleNextPoll();
            return;
        }
        if (code != 200 || !(data instanceof Dictionary)) {
            if (PollBackoff.isTransientFailure(code)) {
                _pollBackoff.onFailure();
            }
            WatchUi.requestUpdate();
            scheduleNextPoll();
            return;
        }
        _pollBackoff.onSuccess();
        var dict = data as Dictionary;
        var status = JsonUtil.statusFromResponse(dict);
        var version = JsonUtil.versionFromResponse(dict);
        var payload = JsonUtil.syncPayloadFromResponse(dict);

        if (shouldApplySync(status, version, payload)) {
            FavoriteStorage.replaceFromSyncPayload(dict);
            if (version != null) {
                _lastAppliedVersion = version;
                var template = WatchUi.loadResource(Rez.Strings.sync_applied_version) as String;
                _status = Lang.format(template, [version.format("%d")]);
            } else {
                _status = WatchUi.loadResource(Rez.Strings.sync_success) as String;
            }
        } else if (status != null && status.toUpper().equals("PENDING")) {
            _status = WatchUi.loadResource(Rez.Strings.sync_pending) as String;
        } else if (status != null && status.toUpper().equals("WAITING")) {
            _status = WatchUi.loadResource(Rez.Strings.sync_pending) as String;
        }

        WatchUi.requestUpdate();
        scheduleNextPoll();
    }

    private function shouldApplySync(status as String?, version as Number?, payload as Dictionary?) as Boolean {
        if (payload == null) {
            return false;
        }
        var hasStops = JsonUtil.asArray(payload.get("favStops")) != null;
        var hasRoutes = JsonUtil.asArray(payload.get("favRoutes")) != null;
        if (!hasStops && !hasRoutes) {
            return false;
        }
        if (status != null && status.toUpper().equals("READY")) {
            return true;
        }
        if (version != null && version > _lastAppliedVersion && version > 1) {
            return true;
        }
        return false;
    }

    //! First poll fires after SYNC_POLL_MS — do not call pollOnce() here so
    //! onCreateResponse can finish and onUpdate can paint the QR immediately.
    //! Subsequent polls are one-shot-scheduled from onFetchResponse (backoff-aware).
    private function startPolling() as Void {
        if (!_isActive) {
            return;
        }
        stopPolling();
        _pollBackoff.reset();
        scheduleNextPoll();
    }

    private function scheduleNextPoll() as Void {
        if (!_isActive) {
            return;
        }
        _pollBackoff.schedule(method(:pollOnce));
    }

    private function stopPolling() as Void {
        _pollBackoff.stop();
        _polling = false;
    }

    private function stopRetryTimer() as Void {
        if (_retryTimer != null) {
            _retryTimer.stop();
            _retryTimer = null;
        }
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var codeLabel = _code;
        var codeLen = codeLabel != null ? (codeLabel as String).length() : 0;

        if (_qrRows == null) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            if (codeLen >= 6) {
                // qrRows absent/invalid: show the 6-char code for manual entry.
                dc.drawText(
                    w / 2,
                    h / 2 - 14,
                    Graphics.FONT_MEDIUM,
                    codeLabel as String,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
                );
                dc.drawText(
                    w / 2,
                    h / 2 + 18,
                    Graphics.FONT_XTINY,
                    _status,
                    Graphics.TEXT_JUSTIFY_CENTER
                );
            } else {
                dc.drawText(
                    w / 2,
                    h / 2,
                    Graphics.FONT_SMALL,
                    _status,
                    Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
                );
                if (_awaitingManualRetry) {
                    var hint = WatchUi.loadResource(Rez.Strings.sync_retry_hint) as String;
                    dc.drawText(
                        w / 2,
                        h / 2 + 28,
                        Graphics.FONT_XTINY,
                        hint,
                        Graphics.TEXT_JUSTIFY_CENTER
                    );
                }
            }
            return;
        }

        var rows = _qrRows as Array<String>;
        var modules = rows.size();
        var quiet = BusEtaConstants.QR_QUIET_ZONE;
        var layout = QrLayout.compute(w, h, modules, quiet, 40);
        var modulePx = layout[0] as Number;
        var qrPx = layout[1] as Number;
        var originX = layout[2] as Number;
        var originY = layout[3] as Number;
        var labelY = layout[4] as Number;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
        dc.fillRectangle(originX, originY, qrPx, qrPx);

        // Merge horizontal runs of dark modules ('1') into fewer fillRectangle calls.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        for (var r = 0; r < modules; r += 1) {
            var row = rows[r] as String;
            var chars = row.toCharArray();
            var y = originY + (r + quiet) * modulePx;
            var c = 0;
            while (c < modules) {
                if (chars[c] != '1') {
                    c += 1;
                    continue;
                }
                var runStart = c;
                c += 1;
                while (c < modules && chars[c] == '1') {
                    c += 1;
                }
                dc.fillRectangle(
                    originX + (runStart + quiet) * modulePx,
                    y,
                    (c - runStart) * modulePx,
                    modulePx
                );
            }
        }

        // QR path: only the 6-char code under the square (no status line).
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (codeLen >= 6 && labelY + 16 < h) {
            dc.drawText(
                w / 2,
                labelY,
                Graphics.FONT_TINY,
                codeLabel as String,
                Graphics.TEXT_JUSTIFY_CENTER
            );
        }
    }
}

class SyncDelegate extends WatchUi.BehaviorDelegate {

    private var _view as SyncView;

    function initialize(view as SyncView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onBack() as Boolean {
        if (_view.hasActiveSession()) {
            var dialog = new WatchUi.Confirmation(
                WatchUi.loadResource(Rez.Strings.sync_confirm_done) as String
            );
            WatchUi.pushView(
                dialog,
                new SyncExitConfirmDelegate(_view),
                WatchUi.SLIDE_IMMEDIATE
            );
            return true;
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    //! START / SELECT: retry session creation after network / cold-start failure.
    function onSelect() as Boolean {
        _view.startSession();
        return true;
    }
}

class SyncExitConfirmDelegate extends WatchUi.ConfirmationDelegate {

    private var _view as SyncView;

    function initialize(view as SyncView) {
        ConfirmationDelegate.initialize();
        _view = view;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        // Pop the Confirmation first so SyncView is top again.
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        if (response == WatchUi.CONFIRM_NO) {
            // Stay on QR screen — SyncView.onShow resumes polling.
            return true;
        }
        if (response == WatchUi.CONFIRM_YES) {
            _view.closeSessionAndExit();
        }
        return true;
    }
}
