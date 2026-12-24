import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class RouteStopsView extends WatchUi.Menu2 {

    private var _routeUid as String;
    private var _routeName as String;
    private var _direction as Number;
    private var _indexByItemId as Dictionary = {};

    function initialize(routeUid as String, routeName as String, direction as Number) {
        _routeUid = routeUid;
        _routeName = routeName;
        _direction = direction;
        Menu2.initialize({:title => _routeName});
        setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
    }

    function routeUid() as String {
        return _routeUid;
    }

    function routeName() as String {
        return _routeName;
    }

    function direction() as Number {
        return _direction;
    }

    function setDirection(direction as Number) as Void {
        _direction = direction;
    }

    function setStatus(message as String) as Void {
        clearItems();
        addItem(new WatchUi.MenuItem(message, null, :status, {}));
    }

    function applyRouteEta(data as Dictionary) as Void {
        var routeName = JsonUtil.asString(data, "routeName");
        if (routeName != null) {
            _routeName = routeName;
        }

        var stops = JsonUtil.asArray(data.get("stops"));
        var buses = JsonUtil.asArray(data.get("buses"));
        var busBySeq = {};
        if (buses != null) {
            for (var b = 0; b < buses.size(); b += 1) {
                var bus = buses[b];
                if (!(bus instanceof Dictionary)) {
                    continue;
                }
                var bd = bus as Dictionary;
                var seq = JsonUtil.asNumber(bd, "seq");
                if (seq != null) {
                    busBySeq.put(seq, bd);
                }
            }
        }

        clearItems();
        _indexByItemId = {};

        if (stops != null) {
            for (var i = 0; i < stops.size(); i += 1) {
                var s = stops[i];
                if (!(s instanceof Dictionary)) {
                    continue;
                }
                var sd = s as Dictionary;
                var stopName = JsonUtil.asString(sd, "stopName");
                if (stopName == null) {
                    stopName = "—";
                }
                var seq = JsonUtil.asNumber(sd, "seq");
                var sub = "";
                var bus = seq != null ? busBySeq.get(seq) : null;
                var marker = WatchUi.loadResource(Rez.Strings.bus_marker) as String;
                if (bus instanceof Dictionary) {
                    var busDict = bus as Dictionary;
                    var plate = JsonUtil.asString(busDict, "plate");
                    var status = JsonUtil.asString(busDict, "status");
                    var etaSec = JsonUtil.asNumber(busDict, "etaSec");
                    var etaLabel = EtaText.formatEtaLine(status, etaSec, null);
                    sub = marker + (plate != null ? " " + plate + " " : " ") + etaLabel;
                } else {
                    var status = JsonUtil.asString(sd, "status");
                    var etaSec = JsonUtil.asNumber(sd, "etaSec");
                    if (status != null || etaSec != null) {
                        sub = EtaText.formatEtaLine(status, etaSec, null);
                    }
                }
                var itemId = ("st" + i.toString()) as Symbol;
                _indexByItemId.put(itemId, i);
                addItem(new WatchUi.MenuItem(stopName, sub.length() > 0 ? sub : null, itemId, {}));
            }
        }

        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.switch_direction) as String,
                null,
                BusEtaConstants.ID_SWITCH_DIR,
                {}
            )
        );
        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.refresh) as String,
                null,
                BusEtaConstants.ID_REFRESH,
                {}
            )
        );
    }

    private function clearItems() as Void {
        var items = getItems();
        for (var r = items.size() - 1; r >= 0; r -= 1) {
            removeItem(items[r] as WatchUi.MenuItem);
        }
    }
}