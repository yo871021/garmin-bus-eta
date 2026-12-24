import Toybox.Lang;
import Toybox.WatchUi;

class RouteSearchView extends RouteSearchHub {
    function initialize() {
        RouteSearchHub.initialize();
    }
}

class RouteSearchDelegate extends WatchUi.Menu2InputDelegate {

    private var _api as BusEtaApi or Null = null;

    function initialize() {
        Menu2InputDelegate.initialize();
        _api = new BusEtaApi();
    }

    function onSelect(item as MenuItem) as Void {
        var hub = WatchUi.getCurrentView();
        if (!(hub instanceof RouteSearchHub)) {
            return;
        }
        var menu = hub as RouteSearchHub;
        var id = item.getId();
        if (id == :clear) {
            menu.clearKeyword();
            WatchUi.requestUpdate();
            return;
        }
        if (id == :backspace) {
            menu.backspace();
            WatchUi.requestUpdate();
            return;
        }
        if (id == :search) {
            if (menu.keyword.length() == 0) {
                return;
            }
            _api.searchRoutes(menu.keyword, method(:onSearchResponse));
            return;
        }
        if (id == :preview) {
            return;
        }
        var label = item.getLabel().toString();
        if (label != null && label.length() > 0) {
            menu.appendChar(label);
            WatchUi.requestUpdate();
        }
    }

    function onSearchResponse(code as Number, data as Lang.Object?) as Void {
        var routes = [] as Array<Dictionary>;
        if (code == 200) {
            var list = JsonUtil.asArray(data);
            if (list != null) {
                for (var i = 0; i < list.size(); i += 1) {
                    if (list[i] instanceof Dictionary) {
                        routes.add(list[i] as Dictionary);
                    }
                }
            }
        }
        WatchUi.pushView(new RouteSearchResultsMenu(routes), new RouteSearchResultsDelegate(routes), WatchUi.SLIDE_LEFT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class RouteSearchResultsMenu extends WatchUi.Menu2 {

    private var _routes as Array<Dictionary>;
    private var _indexByItemId as Dictionary = {};

    function initialize(routes as Array<Dictionary>) {
        _routes = routes;
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.search_go)});
        if (_routes.size() == 0) {
            addItem(new WatchUi.MenuItem("—", null, :empty, {}));
            return;
        }
        for (var i = 0; i < _routes.size(); i += 1) {
            var r = _routes[i] as Dictionary;
            var name = JsonUtil.asString(r, "routeName");
            var dest = JsonUtil.asString(r, "destination");
            var itemId = ("rs" + i.toString()) as Symbol;
            _indexByItemId.put(itemId, i);
            addItem(new WatchUi.MenuItem(name, dest, itemId, {}));
        }
    }

    function indexFor(id as Symbol) as Number {
        var v = _indexByItemId.get(id);
        return v instanceof Number ? (v as Number) : -1;
    }

    function routes() as Array<Dictionary> {
        return _routes;
    }
}

class RouteSearchResultsDelegate extends WatchUi.Menu2InputDelegate {

    private var _routes as Array<Dictionary>;

    function initialize(routes as Array<Dictionary>) {
        Menu2InputDelegate.initialize();
        _routes = routes;
    }

    function onSelect(item as MenuItem) as Void {
        var menu = WatchUi.getCurrentView();
        if (!(menu instanceof RouteSearchResultsMenu)) {
            return;
        }
        var idx = (menu as RouteSearchResultsMenu).indexFor(item.getId());
        if (idx < 0 || idx >= _routes.size()) {
            return;
        }
        var r = _routes[idx] as Dictionary;
        var routeUid = JsonUtil.asString(r, "routeUid");
        var routeName = JsonUtil.asString(r, "routeName");
        if (routeUid == null || routeName == null) {
            return;
        }
        WatchUi.pushView(
            new RouteStopsView(routeUid, routeName, 0),
            new RouteStopsDelegate(routeUid, routeName, 0),
            WatchUi.SLIDE_LEFT
        );
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}