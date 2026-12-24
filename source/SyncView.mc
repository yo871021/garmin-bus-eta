import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class SyncView extends WatchUi.View {

    private var _code as String = "";
    private var _status as String;
    private var _api as BusEtaApi or Null = null;
    private var _timer as Timer.Timer or Null = null;
    private var _polling as Boolean = false;
    private var _lastAppliedVersion as Number = 0;
    private var _qr as Array<Array<Number>>? = null;

    function initialize() {
        View.initialize();
        _status = WatchUi.loadResource(Rez.Strings.loading) as String;
        _api = new BusEtaApi();
    }

    function onShow() as Void {
        startSession();
    }

    function onHide() as Void {
        stopPolling();
    }

    private function startSession() as Void {
        _code = "";
        _qr = null;
        _lastAppliedVersion = 0;
        _status = WatchUi.loadResource(Rez.Strings.loading) as String;
        WatchUi.requestUpdate();
        var body = FavoriteStorage.syncCreateBody();
        _api.createSyncSession(body, method(:onCreateResponse));
    }

    function onCreateResponse(code as Number, data as Lang.Object?) as Void {
        if (code != 200 || !(data instanceof Dictionary)) {
            _status = code == 401
                ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                : (WatchUi.loadResource(Rez.Strings.error_network) as String);
            WatchUi.requestUpdate();
            return;
        }
        var dict = data as Dictionary;
        var c = JsonUtil.syncCodeFromResponse(dict);
        if (c == null || c.length() < 6) {
            _status = WatchUi.loadResource(Rez.Strings.error_network) as String;
            WatchUi.requestUpdate();
            return;
        }
        _code = c;
        var initialVersion = JsonUtil.versionFromResponse(dict);
        if (initialVersion != null) {
            _lastAppliedVersion = initialVersion;
        }
        var url = BusEtaConstants.WEB_BASE + "/?code=" + _code;
        _qr = QrEncoder.encode(url);
        _status = WatchUi.loadResource(Rez.Strings.sync_pending) as String;
        startPolling();
        WatchUi.requestUpdate();
    }

    function pollOnce() as Void {
        if (_code.length() == 0 || _polling) {
            return;
        }
        _polling = true;
        _api.fetchSyncSession(_code, method(:onFetchResponse));
    }

    function onFetchResponse(code as Number, data as Lang.Object?) as Void {
        _polling = false;
        if (code != 200 || !(data instanceof Dictionary)) {
            WatchUi.requestUpdate();
            return;
        }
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
        }

        WatchUi.requestUpdate();
    }

    private function shouldApplySync(status as String?, version as Number?, payload as Dictionary?) as Boolean {
        if (payload == null) {
            return false;
        }
        var hasStops = JsonUtil.asArray(payload.get("favoriteStops")) != null
            || JsonUtil.asArray(payload.get("favStops")) != null;
        var hasRoutes = JsonUtil.asArray(payload.get("favoriteRoutes")) != null;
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

    private function startPolling() as Void {
        stopPolling();
        _timer = new Timer.Timer();
        _timer.start(method(:pollOnce), BusEtaConstants.SYNC_POLL_MS, true);
        pollOnce();
    }

    private function stopPolling() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
        _polling = false;
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_qr == null) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(
                w / 2,
                h / 2,
                Graphics.FONT_SMALL,
                _status,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
            return;
        }

        var matrix = _qr as Array<Array<Number>>;
        var modules = matrix.size();
        var quiet = BusEtaConstants.QR_QUIET_ZONE;
        var total = modules + quiet * 2;

        // Leave room for status + code label under the QR on round AMOLED.
        var maxSide = w < h ? w : h;
        var bottomReserve = 56;
        var topReserve = 8;
        var usable = maxSide - bottomReserve - topReserve;
        if (usable < 120) {
            usable = maxSide * 3 / 4;
        }
        var modulePx = usable / total;
        if (modulePx < 2) {
            modulePx = 2;
        }
        var qrPx = modulePx * total;
        var originX = (w - qrPx) / 2;
        var originY = topReserve + ((usable - qrPx) / 2);
        if (originY < topReserve) {
            originY = topReserve;
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
        dc.fillRectangle(originX, originY, qrPx, qrPx);

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        for (var r = 0; r < modules; r += 1) {
            var row = matrix[r] as Array<Number>;
            for (var c = 0; c < modules; c += 1) {
                if ((row[c] as Number) != 0) {
                    dc.fillRectangle(
                        originX + (c + quiet) * modulePx,
                        originY + (r + quiet) * modulePx,
                        modulePx,
                        modulePx
                    );
                }
            }
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var labelY = originY + qrPx + 6;
        if (labelY + 36 < h) {
            dc.drawText(w / 2, labelY, Graphics.FONT_TINY, _code, Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(w / 2, labelY + 18, Graphics.FONT_XTINY, _status, Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            dc.drawText(w / 2, h - 28, Graphics.FONT_XTINY, _code, Graphics.TEXT_JUSTIFY_CENTER);
        }
    }
}

class SyncDelegate extends WatchUi.BehaviorDelegate {

    function initialize(view as SyncView) {
        BehaviorDelegate.initialize();
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
