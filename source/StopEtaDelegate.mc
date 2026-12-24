import Toybox.Lang;
import Toybox.WatchUi;

class StopEtaDelegate extends WatchUi.Menu2InputDelegate {

    private var _context as Dictionary;
    private var _hasFavorite as Boolean;
    private var _api as BusEtaApi or Null = null;

    function initialize(context as Dictionary, hasFavorite as Boolean) {
        Menu2InputDelegate.initialize();
        _context = context;
        _hasFavorite = hasFavorite;
        _api = new BusEtaApi();
    }

    function onShow() as Void {
        loadEta();
    }

    function loadEta() as Void {
        var menu = WatchUi.getCurrentView();
        if (menu instanceof StopEtaMenu) {
            (menu as StopEtaMenu).setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
        }
        var stopUid = _context.get("stopUid") as String;
        _api.fetchStopEta(stopUid, method(:onEtaResponse));
    }

    function onEtaResponse(code as Number, data as Lang.Object?) as Void {
        var menu = WatchUi.getCurrentView();
        if (!(menu instanceof StopEtaMenu)) {
            return;
        }
        var etaMenu = menu as StopEtaMenu;
        if (code != 200 || !(data instanceof Dictionary)) {
            var msg = code == 401
                ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                : (WatchUi.loadResource(Rez.Strings.error_network) as String);
            etaMenu.setStatus(msg);
            WatchUi.requestUpdate();
            return;
        }
        etaMenu.applyStopEta(data as Dictionary);
        WatchUi.requestUpdate();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == BusEtaConstants.ID_REFRESH) {
            loadEta();
            return;
        }
        if (id == BusEtaConstants.ID_FILTER && _hasFavorite) {
            WatchUi.pushView(
                new RouteFilterMenu(_context),
                new RouteFilterDelegate(_context),
                WatchUi.SLIDE_UP
            );
            return;
        }
        if (id == BusEtaConstants.ID_DELETE_FAV && _hasFavorite) {
            var favId = _context.get("favoriteId") as String;
            FavoriteStorage.removeById(favId);
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            return;
        }
        if (id == BusEtaConstants.ID_ADD_FAV && !_hasFavorite) {
            addEphemeralFavorite();
            return;
        }
        if (id == :status || id == :empty) {
            return;
        }

        var menu = WatchUi.getCurrentView();
        if (menu instanceof StopEtaMenu) {
            var etaMenu = menu as StopEtaMenu;
            var idx = etaMenu.rowIndexFromId(id);
            if (idx >= 0 && idx < etaMenu.etaRows().size()) {
                var row = etaMenu.etaRows()[idx] as Dictionary;
                var routeUid = row.get("routeUid") as String;
                var routeName = row.get("routeName") as String;
                var dir = row.get("dir") as Number;
                WatchUi.pushView(
                    new RouteStopsView(routeUid, routeName, dir),
                    new RouteStopsDelegate(routeUid, routeName, dir),
                    WatchUi.SLIDE_LEFT
                );
            }
        }
    }

    private function addEphemeralFavorite() as Void {
        var fav = {
            "favoriteId" => FavoriteStorage.newFavoriteId(),
            "stopUid" => _context.get("stopUid"),
            "stopName" => _context.get("stopName"),
            "customName" => _context.get("stopName"),
            "city" => _context.get("city"),
            "direction" => null,
            "routeFilter" => [] as Array<String>,
        } as Dictionary;
        FavoriteStorage.upsert(fav);
        _context = fav;
        _hasFavorite = true;
        var menu = WatchUi.getCurrentView();
        if (menu instanceof StopEtaMenu) {
            var etaMenu = menu as StopEtaMenu;
            etaMenu.setHasFavorite(true);
            etaMenu.rebuildList();
        }
        WatchUi.requestUpdate();
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}