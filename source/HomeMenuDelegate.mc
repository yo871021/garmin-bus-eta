import Toybox.Lang;
import Toybox.WatchUi;

class HomeMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == BusEtaConstants.ID_NEARBY) {
            WatchUi.pushView(new NearbyView(), new NearbyDelegate(), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == BusEtaConstants.ID_SEARCH_ROUTE) {
            WatchUi.pushView(new RouteSearchView(), new RouteSearchDelegate(), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == BusEtaConstants.ID_SYNC) {
            WatchUi.pushView(new SyncView(), new SyncDelegate(), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == :empty) {
            return;
        }

        var menu = WatchUi.getCurrentView();
        if (menu instanceof HomeMenu) {
            var favId = (menu as HomeMenu).resolveFavoriteId(id);
            if (favId != null) {
                var fav = FavoriteStorage.getById(favId);
                if (fav != null) {
                    WatchUi.pushView(new StopEtaMenu(fav, true), new StopEtaDelegate(fav, true), WatchUi.SLIDE_LEFT);
                }
            }
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}