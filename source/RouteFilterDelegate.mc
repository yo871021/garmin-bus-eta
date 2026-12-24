import Toybox.Lang;
import Toybox.WatchUi;

class RouteFilterDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as RouteFilterMenu;

    function initialize(menu as RouteFilterMenu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onBack() as Void {
        var favorite = _menu.favorite();
        favorite.put("routeFilter", _menu.selectedFilters());
        FavoriteStorage.upsert(favorite);
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}