import Toybox.Lang;
import Toybox.WatchUi;

class StopEtaDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as StopEtaMenu;

    function initialize(menu as StopEtaMenu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == BusEtaConstants.ID_REFRESH) {
            _menu.loadEta(false);
            return;
        }
        if (id == BusEtaConstants.ID_FILTER && _menu.hasFavorite()) {
            var filterMenu = new RouteFilterMenu(_menu.context());
            WatchUi.pushView(filterMenu, new RouteFilterDelegate(filterMenu), WatchUi.SLIDE_UP);
            return;
        }
        if (id == BusEtaConstants.ID_DELETE_FAV && _menu.hasFavorite()) {
            var favId = _menu.context().get("favoriteId") as String;
            FavoriteStorage.removeById(favId);
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            return;
        }
        if (id == BusEtaConstants.ID_ADD_FAV && !_menu.hasFavorite()) {
            addEphemeralFavorite();
            return;
        }
        if (id == :status || id == :empty) {
            return;
        }

        var idx = _menu.rowIndexFromId(id);
        if (idx >= 0 && idx < _menu.etaRows().size()) {
            var row = _menu.etaRows()[idx] as Dictionary;
            var routeUid = row.get("routeUid") as String;
            var routeName = row.get("routeName") as String;
            var dir = row.get("dir") as Number;
            var routeView = new RouteStopsView(routeUid, routeName, dir);
            WatchUi.pushView(routeView, new RouteStopsDelegate(routeView), WatchUi.SLIDE_LEFT);
        }
    }

    private function addEphemeralFavorite() as Void {
        var ctx = _menu.context();
        var fav = {
            "favoriteId" => FavoriteStorage.newFavoriteId(),
            "stopUid" => ctx.get("stopUid"),
            "stopName" => ctx.get("stopName"),
            "customName" => ctx.get("stopName"),
            "city" => ctx.get("city"),
            "direction" => null,
            "routeFilter" => [] as Array<String>,
        } as Dictionary;
        FavoriteStorage.upsert(fav);
        _menu.replaceContext(fav);
        WatchUi.requestUpdate();
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}