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
            var favId = JsonUtil.asString(_menu.context(), "favoriteId");
            if (favId != null) {
                FavoriteStorage.removeById(favId);
            }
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
            var routeUid = JsonUtil.asString(row, "routeUid");
            var routeName = JsonUtil.asString(row, "routeName");
            if (routeUid == null || routeName == null) {
                return;
            }
            var dir = JsonUtil.asNumber(row, "dir");
            if (dir == null) {
                dir = 0;
            }
            var rowDest = JsonUtil.asString(row, "destination");
            var departure = null as String or Null;
            var destination = null as String or Null;
            // ETA "destination" is the terminus of *this* direction.
            if ((dir as Number) == 0) {
                destination = rowDest;
            } else {
                departure = rowDest;
            }
            var routeView = new RouteStopsView(
                routeUid,
                routeName,
                dir as Number,
                departure,
                destination
            );
            WatchUi.pushView(routeView, new RouteStopsDelegate(routeView), WatchUi.SLIDE_LEFT);
        }
    }

    private function addEphemeralFavorite() as Void {
        var ctx = _menu.context();
        var stopUid = JsonUtil.asString(ctx, "stopUid");
        if (stopUid == null || stopUid.length() == 0) {
            return;
        }
        var stopName = JsonUtil.asString(ctx, "stopName");
        var fav = {
            "favoriteId" => FavoriteStorage.newFavoriteId(),
            "customName" => stopName,
            "stopUid" => stopUid,
            "stopName" => stopName,
            "city" => JsonUtil.asString(ctx, "city"),
            "direction" => null,
            "routeUids" => [] as Array<String>,
        } as Dictionary;
        FavoriteStorage.upsert(fav);
        _menu.replaceContext(fav);
        WatchUi.requestUpdate();
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
