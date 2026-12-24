import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

//! Sync session lifecycle + polling. Painting → SyncQrPainter; input → SyncDelegate.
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
        SyncQrPainter.paint(dc, _code, _status, _qrRows, _awaitingManualRetry);
    }
}
