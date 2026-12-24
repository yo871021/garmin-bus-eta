import Toybox.Lang;
import Toybox.WatchUi;

class NearbyDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}

class NearbyMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as NearbyMenu;

    function initialize(menu as NearbyMenu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var idx = _menu.indexFor(item.getId());
        if (idx < 0 || idx >= _menu.stops().size()) {
            return;
        }
        var stop = _menu.stops()[idx] as Dictionary;
        var ctx = {
            "stopUid" => JsonUtil.asString(stop, "stopUid"),
            "stopName" => JsonUtil.asString(stop, "stopName"),
            "city" => JsonUtil.asString(stop, "city"),
            "customName" => JsonUtil.asString(stop, "stopName"),
        } as Dictionary;
        var etaMenu = new StopEtaMenu(ctx, false);
        WatchUi.pushView(etaMenu, new StopEtaDelegate(etaMenu), WatchUi.SLIDE_LEFT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}