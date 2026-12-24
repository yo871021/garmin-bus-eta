import Toybox.Lang;
import Toybox.WatchUi;

class HomeMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as HomeMenu;

    function initialize(menu as HomeMenu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == BusEtaConstants.ID_NEARBY) {
            WatchUi.pushView(new NearbyView(), new NearbyDelegate(), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == BusEtaConstants.ID_SEARCH_ROUTE) {
            var hub = new RouteSearchView();
            WatchUi.pushView(hub, new RouteSearchDelegate(hub), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == BusEtaConstants.ID_SYNC) {
            var syncView = new SyncView();
            WatchUi.pushView(syncView, new SyncDelegate(syncView), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == :empty) {
            return;
        }

        var favId = _menu.resolveFavoriteId(id);
        if (favId != null) {
            var fav = FavoriteStorage.getById(favId);
            if (fav != null) {
                var etaMenu = new StopEtaMenu(fav, true);
                WatchUi.pushView(etaMenu, new StopEtaDelegate(etaMenu), WatchUi.SLIDE_LEFT);
            }
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}