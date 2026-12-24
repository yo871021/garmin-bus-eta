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
        _status = WatchUi.loadResource(Rez.Strings.loading) as String;
        WatchUi.requestUpdate();
        _api.createSyncSession(method(:onCreateResponse));
    }

    function onCreateResponse(code as Number, data as Lang.Object?) as Void {
        if (code != 200 || !(data instanceof Dictionary)) {
            _status = code == 401
                ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                : (WatchUi.loadResource(Rez.Strings.error_network) as String);
            WatchUi.requestUpdate();
            return;
        }
        var c = JsonUtil.syncCodeFromResponse(data as Dictionary);
        if (c == null || c.length() < 6) {
            _status = WatchUi.loadResource(Rez.Strings.error_network) as String;
            WatchUi.requestUpdate();
            return;
        }
        _code = c;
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
        if (status != null && status.toUpper().equals("PENDING")) {
            _status = WatchUi.loadResource(Rez.Strings.sync_pending) as String;
            WatchUi.requestUpdate();
            return;
        }
        FavoriteStorage.replaceFromSyncPayload(dict);
        _status = WatchUi.loadResource(Rez.Strings.sync_success) as String;
        stopPolling();
        WatchUi.requestUpdate();
        var home = new HomeMenu();
        WatchUi.switchToView(home, new HomeMenuDelegate(), WatchUi.SLIDE_LEFT);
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
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        var w = dc.getWidth();
        var hint = WatchUi.loadResource(Rez.Strings.sync_instruction) as String;
        dc.drawText(w / 2, 40, Graphics.FONT_SMALL, hint, Graphics.TEXT_JUSTIFY_CENTER);

        var codeText = _code.length() > 0 ? _code : "------";
        dc.drawText(w / 2, w / 2, Graphics.FONT_NUMBER_HOT, codeText, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.drawText(w / 2, dc.getHeight() - 70, Graphics.FONT_TINY, _status, Graphics.TEXT_JUSTIFY_CENTER);
        var check = WatchUi.loadResource(Rez.Strings.sync_check) as String;
        dc.drawText(w / 2, dc.getHeight() - 40, Graphics.FONT_XTINY, check + " (SELECT)", Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class SyncDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        var view = WatchUi.getCurrentView();
        if (view instanceof SyncView) {
            (view as SyncView).pollOnce();
        }
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}