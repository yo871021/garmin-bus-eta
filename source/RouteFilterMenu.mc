import Toybox.Lang;
import Toybox.WatchUi;

class RouteFilterMenu extends WatchUi.Menu2 {

    private var _favorite as Dictionary;
    var _routeOptions as Array<Dictionary> = [];

    function initialize(favorite as Dictionary) {
        _favorite = favorite;
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.filter_routes)});
        rebuildFromEta([]);
    }

    function favorite() as Dictionary {
        return _favorite;
    }

    function rebuildFromEta(etas as Array<Dictionary>) as Void {
        var items = getItems();
        for (var r = items.size() - 1; r >= 0; r -= 1) {
            removeItem(items[r] as WatchUi.MenuItem);
        }

        var filter = FavoriteStorage.routeFilterFromFavorite(_favorite);
        _routeOptions = [] as Array<Dictionary>;

        if (etas.size() == 0) {
            addItem(new WatchUi.MenuItem(WatchUi.loadResource(Rez.Strings.loading) as String, null, :status, {}));
            return;
        }

        for (var i = 0; i < etas.size(); i += 1) {
            var row = etas[i] as Dictionary;
            var routeUid = row.get("routeUid") as String;
            var routeName = row.get("routeName") as String;
            var checked = filter.size() == 0 || EtaText.matchesRouteFilter(filter, routeUid, routeName);
            _routeOptions.add({"routeUid" => routeUid, "routeName" => routeName} as Dictionary);
            addItem(
                new WatchUi.CheckboxMenuItem(
                    routeName,
                    routeUid,
                    checked,
                    ("rf" + i.toString()) as Symbol,
                    {:index => i}
                )
            );
        }
    }

    function selectedFilters() as Array<String> {
        var items = getItems();
        var selected = [] as Array<String>;
        var optionIndex = 0;
        for (var i = 0; i < items.size(); i += 1) {
            var it = items[i];
            if (it instanceof WatchUi.CheckboxMenuItem) {
                var cb = it as WatchUi.CheckboxMenuItem;
                if (optionIndex < _routeOptions.size() && cb.isChecked()) {
                    var opt = _routeOptions[optionIndex] as Dictionary;
                    selected.add(opt.get("routeUid") as String);
                }
                optionIndex += 1;
            }
        }
        if (selected.size() == 0 || selected.size() == _routeOptions.size()) {
            return [] as Array<String>;
        }
        return selected;
    }
}