import Toybox.Lang;
import Toybox.WatchUi;

class FavoriteStopsMenu extends WatchUi.Menu2 {

    private var _favoriteIdByItemId as Dictionary = {};

    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.fav_stops_title)});
        rebuild();
    }

    function onShow() as Void {
        rebuild();
        WatchUi.requestUpdate();
    }

    function resolveFavoriteId(itemId as Lang.Object) as String? {
        var v = _favoriteIdByItemId.get(itemId);
        if (v instanceof String) {
            return v as String;
        }
        return null;
    }

    function rebuild() as Void {
        _favoriteIdByItemId = {};
        MenuUtil.clearMenu(self);

        var favorites = FavoriteStorage.loadAll();
        if (favorites.size() == 0) {
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.no_fav_stops) as String,
                    null,
                    :empty,
                    {}
                )
            );
            return;
        }

        for (var i = 0; i < favorites.size(); i += 1) {
            var item = favorites[i];
            if (!(item instanceof Dictionary)) {
                continue;
            }
            var fav = item as Dictionary;
            var custom = JsonUtil.asString(fav, "customName");
            var stopName = JsonUtil.asString(fav, "stopName");
            var label = custom != null && custom.length() > 0 ? custom : stopName;
            if (label == null || label.length() == 0) {
                label = "—";
            }
            var sub = EtaText.filterSummary(FavoriteStorage.routeFilterFromFavorite(fav));
            if (stopName != null && label != null && !label.equals(stopName)) {
                sub = stopName + " · " + sub;
            }
            var favId = JsonUtil.asString(fav, "favoriteId");
            if (favId == null || favId.length() == 0) {
                continue;
            }
            var itemId = "fav" + i.toString();
            _favoriteIdByItemId.put(itemId, favId);
            addItem(new WatchUi.MenuItem(label, sub, itemId, {}));
        }
    }
}

class FavoriteStopsDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as FavoriteStopsMenu;

    function initialize(menu as FavoriteStopsMenu) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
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
