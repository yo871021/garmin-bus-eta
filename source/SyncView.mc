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

    function finishAndReturnHome() as Void {
        stopPolling();
        var home = new HomeMenu();
        WatchUi.switchToView(home, new HomeMenuDelegate(home), WatchUi.SLIDE_LEFT);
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
        _timer.start(method(:pollOnce), 4000, true);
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
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        var w = dc.getWidth();
        var hint = WatchUi.loadResource(Rez.Strings.sync_instruction) as String;
        dc.drawText(w / 2, 40, Graphics.FONT_SMALL, hint, Graphics.TEXT_JUSTIFY_CENTER);

        var codeText = _code.length() > 0 ? _code : "------";
        dc.drawText(w / 2, w / 2, Graphics.FONT_LARGE, codeText, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.drawText(w / 2, dc.getHeight() - 70, Graphics.FONT_TINY, _status, Graphics.TEXT_JUSTIFY_CENTER);
        var finishHint = WatchUi.loadResource(Rez.Strings.sync_finish_hint) as String;
        dc.drawText(w / 2, dc.getHeight() - 40, Graphics.FONT_XTINY, finishHint, Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class SyncDelegate extends WatchUi.BehaviorDelegate {

    private var _view as SyncView;

    function initialize(view as SyncView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onSelect() as Boolean {
        _view.finishAndReturnHome();
        return true;
    }

    function onBack() as Boolean {
        _view.finishAndReturnHome();
        return true;
    }
}