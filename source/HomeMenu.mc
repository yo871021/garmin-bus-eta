import Toybox.Lang;
import Toybox.WatchUi;

class HomeMenu extends WatchUi.Menu2 {

    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.home_title)});
        rebuild();
    }

    function onShow() as Void {
        rebuild();
        WatchUi.requestUpdate();
    }

    function rebuild() as Void {
        MenuUtil.clearMenu(self);

        var stopCount = FavoriteStorage.loadAll().size();
        var stopSub as String? = null;
        if (stopCount > 0) {
            var template = WatchUi.loadResource(Rez.Strings.stops_count) as String;
            stopSub = Lang.format(template, [stopCount.format("%d")]);
        }
        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.action_fav_stops) as String,
                stopSub,
                BusEtaConstants.ID_FAV_STOPS,
                {}
            )
        );

        var routeCount = FavoriteStorage.loadFavoriteRoutes().size();
        var routeSub as String? = null;
        if (routeCount > 0) {
            routeSub = routeCount.format("%d");
        }
        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.action_fav_routes) as String,
                routeSub,
                BusEtaConstants.ID_FAV_ROUTES,
                {}
            )
        );

        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.action_nearby) as String,
                null,
                BusEtaConstants.ID_NEARBY,
                {}
            )
        );
        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.action_settings) as String,
                null,
                BusEtaConstants.ID_SETTINGS,
                {}
            )
        );
    }
}
