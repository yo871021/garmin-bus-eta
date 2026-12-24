import Toybox.Lang;
import Toybox.WatchUi;

class NearbyMenu extends WatchUi.Menu2 {

    private var _stops as Array<Dictionary>;
    private var _indexByItemId as Dictionary = {};

    function initialize(stops as Array<Dictionary>) {
        _stops = stops;
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.action_nearby)});
        rebuild();
    }

    function stops() as Array<Dictionary> {
        return _stops;
    }

    function rebuild() as Void {
        clearItems();
        _indexByItemId = {};
        for (var i = 0; i < _stops.size(); i += 1) {
            var s = _stops[i] as Dictionary;
            var name = JsonUtil.asString(s, "stopName");
            var dist = JsonUtil.asNumber(s, "distanceM");
            if (dist == null) {
                dist = JsonUtil.asNumber(s, "distance");
            }
            var sub = dist != null ? dist.format("%d") + "m" : "";
            var routes = JsonUtil.asArray(s.get("routes"));
            if (routes != null && routes.size() > 0) {
                var routeHint = "";
                for (var r = 0; r < routes.size() && r < 4; r += 1) {
                    if (routeHint.length() > 0) {
                        routeHint += " ";
                    }
                    routeHint += routes[r] as String;
                }
                if (routeHint.length() > 0) {
                    sub = sub.length() > 0 ? sub + " · " + routeHint : routeHint;
                }
            }
            var itemId = ("nb" + i.toString()) as Symbol;
            _indexByItemId.put(itemId, i);
            addItem(new WatchUi.MenuItem(name, sub.length() > 0 ? sub : null, itemId, {}));
        }
    }

    function indexFor(id as Symbol) as Number {
        var v = _indexByItemId.get(id);
        return v instanceof Number ? (v as Number) : -1;
    }

    private function clearItems() as Void {
        var items = getItems();
        for (var r = items.size() - 1; r >= 0; r -= 1) {
            removeItem(items[r] as WatchUi.MenuItem);
        }
    }
}