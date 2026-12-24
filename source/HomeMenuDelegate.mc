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
        if (id == BusEtaConstants.ID_FAV_STOPS) {
            var stops = new FavoriteStopsMenu();
            WatchUi.pushView(stops, new FavoriteStopsDelegate(stops), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == BusEtaConstants.ID_FAV_ROUTES) {
            var routes = new FavoriteRoutesMenu();
            WatchUi.pushView(routes, new FavoriteRoutesDelegate(routes), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == BusEtaConstants.ID_NEARBY) {
            WatchUi.pushView(new NearbyView(), new NearbyDelegate(), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == BusEtaConstants.ID_SETTINGS) {
            var syncView = new SyncView();
            WatchUi.pushView(syncView, new SyncDelegate(syncView), WatchUi.SLIDE_LEFT);
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
