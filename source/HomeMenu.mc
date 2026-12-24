import Toybox.Lang;
import Toybox.WatchUi;

class HomeMenu extends WatchUi.Menu2 {

    private var _favoriteIdByItemId as Dictionary = {};

    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.home_title)});
        rebuild();
    }

    function resolveFavoriteId(itemId as Symbol) as String? {
        return _favoriteIdByItemId.get(itemId) as String?;
    }

    function rebuild() as Void {
        _favoriteIdByItemId = {};
        var items = getItems();
        for (var r = items.size() - 1; r >= 0; r -= 1) {
            removeItem(items[r] as WatchUi.MenuItem);
        }

        var favorites = FavoriteStorage.loadAll();
        if (favorites.size() == 0) {
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.no_favorites) as String,
                    null,
                    :empty,
                    {}
                )
            );
        } else {
            for (var i = 0; i < favorites.size(); i += 1) {
                var fav = favorites[i] as Dictionary;
                var custom = fav.get("customName") as String;
                var stopName = fav.get("stopName") as String;
                var label = custom != null && custom.length() > 0 ? custom : stopName;
                var sub = EtaText.filterSummary(FavoriteStorage.routeFilterFromFavorite(fav));
                if (stopName != null && label != null && !label.equals(stopName)) {
                    sub = stopName + " · " + sub;
                }
                var favId = fav.get("favoriteId") as String;
                var itemId = ("fav" + i.toString()) as Symbol;
                _favoriteIdByItemId.put(itemId, favId);
                addItem(new WatchUi.MenuItem(label, sub, itemId, {}));
            }
        }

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
                WatchUi.loadResource(Rez.Strings.action_search_route) as String,
                null,
                BusEtaConstants.ID_SEARCH_ROUTE,
                {}
            )
        );
        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.action_sync) as String,
                null,
                BusEtaConstants.ID_SYNC,
                {}
            )
        );
    }
}