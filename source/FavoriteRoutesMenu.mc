import Toybox.Lang;
import Toybox.WatchUi;

class FavoriteRoutesMenu extends WatchUi.Menu2 {

    private var _routes as Array<Dictionary> = [];
    private var _indexByItemId as Dictionary = {};

    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.fav_routes_title)});
        rebuild();
    }

    function onShow() as Void {
        rebuild();
        WatchUi.requestUpdate();
    }

    function routes() as Array<Dictionary> {
        return _routes;
    }

    function indexFor(id as Lang.Object) as Number {
        var v = _indexByItemId.get(id);
        return v instanceof Number ? (v as Number) : -1;
    }

    function rebuild() as Void {
        MenuUtil.clearMenu(self);
        _indexByItemId = {};
        _routes = FavoriteStorage.loadFavoriteRoutes();

        if (_routes.size() == 0) {
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.no_fav_routes) as String,
                    null,
                    :empty,
                    {}
                )
            );
            return;
        }

        for (var i = 0; i < _routes.size(); i += 1) {
            var item = _routes[i];
            if (!(item instanceof Dictionary)) {
                continue;
            }
            var route = item as Dictionary;
            var name = JsonUtil.asString(route, "customName");
            if (name == null || name.length() == 0) {
                name = JsonUtil.asString(route, "routeName");
            }
            if (name == null || name.length() == 0) {
                name = JsonUtil.asString(route, "routeUid");
            }
            if (name == null || name.length() == 0) {
                name = "—";
            }

            // Bidirectional endpoints (not 去程/回程) — users switch direction after opening.
            var dest = JsonUtil.asString(route, "destination");
            var dep = JsonUtil.asString(route, "departure");
            var hasDest = dest != null && dest.length() > 0;
            var hasDep = dep != null && dep.length() > 0;
            var sub = null;
            if (hasDest && hasDep) {
                sub = "往" + dest + "/往" + dep;
            } else if (hasDest) {
                sub = "往" + dest;
            } else if (hasDep) {
                sub = "往" + dep;
            }

            var itemId = "fr" + i.toString();
            _indexByItemId.put(itemId, i);
            addItem(new WatchUi.MenuItem(name, sub, itemId, {}));
        }
    }
}

class FavoriteRoutesDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as FavoriteRoutesMenu;

    function initialize(menu as FavoriteRoutesMenu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == :empty) {
            return;
        }
        var idx = _menu.indexFor(id);
        if (idx < 0 || idx >= _menu.routes().size()) {
            return;
        }
        var route = _menu.routes()[idx] as Dictionary;
        var routeUid = JsonUtil.asString(route, "routeUid");
        if (routeUid == null) {
            return;
        }
        var routeName = JsonUtil.asString(route, "customName");
        if (routeName == null || routeName.length() == 0) {
            routeName = JsonUtil.asString(route, "routeName");
        }
        if (routeName == null || routeName.length() == 0) {
            routeName = routeUid;
        }
        var dir = JsonUtil.asNumber(route, "direction");
        if (dir == null) {
            dir = 0;
        }
        var departure = JsonUtil.asString(route, "departure");
        var destination = JsonUtil.asString(route, "destination");
        var routeView = new RouteStopsView(
            routeUid,
            routeName,
            dir as Number,
            departure,
            destination
        );
        WatchUi.pushView(routeView, new RouteStopsDelegate(routeView), WatchUi.SLIDE_LEFT);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
