import Toybox.Lang;
import Toybox.WatchUi;

class NearbyDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class NearbyMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _stops as Array<Dictionary>;

    function initialize(stops as Array<Dictionary>) {
        Menu2InputDelegate.initialize();
        _stops = stops;
    }

    function onSelect(item as MenuItem) as Void {
        var menu = WatchUi.getCurrentView();
        if (!(menu instanceof NearbyMenu)) {
            return;
        }
        var idx = (menu as NearbyMenu).indexFor(item.getId());
        if (idx < 0 || idx >= _stops.size()) {
            return;
        }
        var stop = _stops[idx] as Dictionary;
        var ctx = {
            "stopUid" => JsonUtil.asString(stop, "stopUid"),
            "stopName" => JsonUtil.asString(stop, "stopName"),
            "city" => JsonUtil.asString(stop, "city"),
            "customName" => JsonUtil.asString(stop, "stopName"),
        } as Dictionary;
        WatchUi.pushView(new StopEtaMenu(ctx, false), new StopEtaDelegate(ctx, false), WatchUi.SLIDE_LEFT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}