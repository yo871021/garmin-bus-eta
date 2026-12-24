import Toybox.Lang;
import Toybox.WatchUi;

class NearbyMenu extends WatchUi.Menu2 {

    private var _stops as Array<Dictionary>;
    private var _indexByItemId as Dictionary = {};

    function initialize(stops as Array<Dictionary>) {
        _stops = dedupeStops(stops);
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.action_nearby)});
        rebuild();
    }

    function stops() as Array<Dictionary> {
        return _stops;
    }

    //! Prefer stopUid; otherwise (stopName, distanceM) so duplicate GPS rows collapse.
    private function dedupeStops(stops as Array<Dictionary>) as Array<Dictionary> {
        var out = [] as Array<Dictionary>;
        var seenUid = {} as Dictionary;
        var seenNameDist = {} as Dictionary;
        for (var i = 0; i < stops.size(); i += 1) {
            var item = stops[i];
            if (!(item instanceof Dictionary)) {
                continue;
            }
            var d = item as Dictionary;
            var uid = JsonUtil.asString(d, "stopUid");
            if (uid != null && uid.length() > 0) {
                if (seenUid.get(uid) != null) {
                    continue;
                }
                seenUid.put(uid, true);
            } else {
                var name = JsonUtil.asString(d, "stopName");
                var dist = JsonUtil.asNumber(d, "distanceM");
                if (dist == null) {
                    dist = JsonUtil.asNumber(d, "distance");
                }
                var key = (name != null ? name : "") + "|"
                    + (dist != null ? (dist as Number).format("%d") : "");
                if (seenNameDist.get(key) != null) {
                    continue;
                }
                seenNameDist.put(key, true);
            }
            out.add(d);
        }
        return out;
    }

    private function routeLabelAt(routes as Array, r as Number) as String? {
        var item = routes[r];
        if (item instanceof String) {
            var s = item as String;
            if (s.length() > 0) {
                return s;
            }
            return null;
        }
        if (item instanceof Dictionary) {
            var d = item as Dictionary;
            var name = JsonUtil.asString(d, "routeName");
            if (name != null && name.length() > 0) {
                return name;
            }
            return JsonUtil.asString(d, "routeUid");
        }
        return null;
    }

    function rebuild() as Void {
        MenuUtil.clearMenu(self);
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
                    var routeLabel = routeLabelAt(routes as Array, r);
                    if (routeLabel == null) {
                        continue;
                    }
                    if (routeHint.length() > 0) {
                        routeHint += " ";
                    }
                    routeHint += routeLabel;
                }
                if (routeHint.length() > 0) {
                    sub = sub.length() > 0 ? sub + " · " + routeHint : routeHint;
                }
            }
            var itemId = "nb" + i.toString();
            _indexByItemId.put(itemId, i);
            addItem(new WatchUi.MenuItem(name, sub.length() > 0 ? sub : null, itemId, {}));
        }
    }

    function indexFor(id as Lang.Object) as Number {
        var v = _indexByItemId.get(id);
        return v instanceof Number ? (v as Number) : -1;
    }
}
