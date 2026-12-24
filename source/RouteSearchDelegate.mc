import Toybox.Lang;
import Toybox.WatchUi;

class RouteSearchView extends RouteSearchHub {
    function initialize() {
        RouteSearchHub.initialize();
    }
}

class RouteSearchDelegate extends WatchUi.Menu2InputDelegate {

    private var _hub as RouteSearchHub;
    private var _api as BusEtaApi or Null = null;

    function initialize(hub as RouteSearchHub) {
        Menu2InputDelegate.initialize();
        _hub = hub;
        _api = new BusEtaApi();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == :clear) {
            _hub.clearKeyword();
            WatchUi.requestUpdate();
            return;
        }
        if (id == :backspace) {
            _hub.backspace();
            WatchUi.requestUpdate();
            return;
        }
        if (id == :search) {
            if (_hub.keyword.length() == 0) {
                return;
            }
            _api.searchRoutes(_hub.keyword, method(:onSearchResponse));
            return;
        }
        if (id == :preview) {
            return;
        }
        var label = item.getLabel();
        if (label != null) {
            var ch = label.toString();
            if (ch.length() > 0) {
                _hub.appendChar(ch);
                WatchUi.requestUpdate();
            }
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
        var resultsMenu = new RouteSearchResultsMenu(routes);
        WatchUi.pushView(resultsMenu, new RouteSearchResultsDelegate(resultsMenu), WatchUi.SLIDE_LEFT);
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
            var itemId = "rs" + i.toString();
            _indexByItemId.put(itemId, i);
            addItem(new WatchUi.MenuItem(name, dest, itemId, {}));
        }
    }

    function indexFor(id as Lang.Object) as Number {
        var v = _indexByItemId.get(id);
        return v instanceof Number ? (v as Number) : -1;
    }

    function routes() as Array<Dictionary> {
        return _routes;
    }
}

class RouteSearchResultsDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as RouteSearchResultsMenu;

    function initialize(menu as RouteSearchResultsMenu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var idx = _menu.indexFor(item.getId());
        if (idx < 0 || idx >= _menu.routes().size()) {
            return;
        }
        var r = _menu.routes()[idx] as Dictionary;
        var routeUid = JsonUtil.asString(r, "routeUid");
        var routeName = JsonUtil.asString(r, "routeName");
        if (routeUid == null || routeName == null) {
            return;
        }
        var routeView = new RouteStopsView(routeUid, routeName, 0);
        WatchUi.pushView(routeView, new RouteStopsDelegate(routeView), WatchUi.SLIDE_LEFT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}