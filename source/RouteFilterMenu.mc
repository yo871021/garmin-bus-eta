import Toybox.Lang;
import Toybox.WatchUi;

class RouteFilterMenu extends WatchUi.Menu2 {

    private var _favorite as Dictionary;
    var _routeOptions as Array<Dictionary> = [];
    private var _api as BusEtaApi or Null = null;
    private var _optionsReady as Boolean = false;

    function initialize(favorite as Dictionary) {
        _favorite = favorite;
        _api = new BusEtaApi();
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.filter_routes)});
        rebuildFromEta([] as Array<Dictionary>, false);
    }

    function onShow() as Void {
        _optionsReady = false;
        var stopUid = JsonUtil.asString(_favorite, "stopUid");
        if (stopUid == null || stopUid.length() == 0) {
            MenuUtil.clearMenu(self);
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.error_network) as String,
                    null,
                    :status,
                    {}
                )
            );
            WatchUi.requestUpdate();
            return;
        }
        _api.fetchStopEta(stopUid, method(:onEtaResponse));
    }

    function onEtaResponse(code as Number, data as Lang.Object?) as Void {
        if (code != 200 || !(data instanceof Dictionary)) {
            _optionsReady = false;
            MenuUtil.clearMenu(self);
            var msg = code == 401
                ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                : (WatchUi.loadResource(Rez.Strings.error_network) as String);
            addItem(new WatchUi.MenuItem(msg, null, :status, {}));
            WatchUi.requestUpdate();
            return;
        }
        var etas = JsonUtil.asArray((data as Dictionary).get("etas"));
        var rows = [] as Array<Dictionary>;
        if (etas != null) {
            for (var i = 0; i < etas.size(); i += 1) {
                var e = etas[i];
                if (e instanceof Dictionary) {
                    rows.add(e as Dictionary);
                }
            }
        }
        rebuildFromEta(rows, true);
        WatchUi.requestUpdate();
    }

    function favorite() as Dictionary {
        return _favorite;
    }

    function optionsReady() as Boolean {
        return _optionsReady;
    }

    function rebuildFromEta(etas as Array<Dictionary>, ready as Boolean) as Void {
        MenuUtil.clearMenu(self);

        var filter = FavoriteStorage.routeFilterFromFavorite(_favorite);
        _routeOptions = [] as Array<Dictionary>;
        _optionsReady = false;
        var seen = {} as Dictionary;

        if (etas.size() == 0) {
            addItem(new WatchUi.MenuItem(WatchUi.loadResource(Rez.Strings.loading) as String, null, :status, {}));
            return;
        }

        for (var i = 0; i < etas.size(); i += 1) {
            var row = etas[i] as Dictionary;
            var routeUid = JsonUtil.asString(row, "routeUid");
            var routeName = JsonUtil.asString(row, "routeName");
            if (routeUid == null || routeName == null) {
                continue;
            }
            var dir = JsonUtil.asNumber(row, "dir");
            if (dir == null) {
                dir = JsonUtil.asNumber(row, "direction");
            }

            var token = routeUid;
            var key = routeUid;
            var sub = routeUid;
            if (dir != null) {
                token = routeUid + ":" + (dir as Number).toString();
                key = token;
                sub = EtaText.directionLabel(dir as Number);
            }
            if (seen.hasKey(key)) {
                continue;
            }
            seen.put(key, true);

            var checked = filter.size() == 0
                || EtaText.matchesRouteFilterDir(filter, routeUid, routeName, dir);
            _routeOptions.add({
                "routeUid" => routeUid,
                "routeName" => routeName,
                "dir" => dir,
                "token" => token,
            } as Dictionary);
            addItem(
                new WatchUi.CheckboxMenuItem(
                    routeName,
                    sub,
                    "rf" + _routeOptions.size().toString(),
                    checked,
                    {}
                )
            );
        }
        _optionsReady = ready && _routeOptions.size() > 0;
    }

    function selectedFilters() as Array<String> {
        var selected = [] as Array<String>;
        var optionIndex = 0;
        var i = 0;
        while (true) {
            var item = getItem(i);
            if (item == null) {
                break;
            }
            if (item instanceof WatchUi.CheckboxMenuItem) {
                var cb = item as WatchUi.CheckboxMenuItem;
                if (optionIndex < _routeOptions.size() && cb.isChecked()) {
                    var opt = _routeOptions[optionIndex] as Dictionary;
                    var token = JsonUtil.asString(opt, "token");
                    if (token != null) {
                        selected.add(token);
                    }
                }
                optionIndex += 1;
            }
            i += 1;
        }
        if (selected.size() == 0 || selected.size() == _routeOptions.size()) {
            return [] as Array<String>;
        }
        return selected;
    }
}
