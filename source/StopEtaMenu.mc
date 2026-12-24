import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class StopEtaMenu extends WatchUi.Menu2 {

    var _context as Dictionary;
    var _hasFavorite as Boolean;
    private var _etaRows as Array<Dictionary> = [];
    private var _indexByItemId as Dictionary = {};
    private var _api as BusEtaApi or Null = null;
    private var _refreshTimer as Timer.Timer or Null = null;
    private var _requestInFlight as Boolean = false;
    private var _silentLoad as Boolean = false;

    function initialize(context as Dictionary, hasFavorite as Boolean) {
        _context = context;
        _hasFavorite = hasFavorite;
        _api = new BusEtaApi();
        var title = JsonUtil.asString(context, "customName");
        if (title == null || title.length() == 0) {
            title = JsonUtil.asString(context, "stopName");
        }
        if (title == null || title.length() == 0) {
            title = "—";
        }
        Menu2.initialize({:title => title});
        setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
    }

    function onShow() as Void {
        loadEta(false);
        startAutoRefresh();
    }

    function onHide() as Void {
        stopAutoRefresh();
    }

    function context() as Dictionary {
        return _context;
    }

    function hasFavorite() as Boolean {
        return _hasFavorite;
    }

    function setHasFavorite(hasFavorite as Boolean) as Void {
        _hasFavorite = hasFavorite;
    }

    function replaceContext(favorite as Dictionary) as Void {
        _context = favorite;
        setHasFavorite(true);
        rebuildList();
    }

    function etaRows() as Array<Dictionary> {
        return _etaRows;
    }

    function loadEta(silent as Boolean) as Void {
        if (silent && _requestInFlight) {
            return;
        }
        var stopUid = JsonUtil.asString(_context, "stopUid");
        if (stopUid == null || stopUid.length() == 0) {
            if (!silent) {
                setStatus(WatchUi.loadResource(Rez.Strings.error_network) as String);
                WatchUi.requestUpdate();
            }
            return;
        }
        _requestInFlight = true;
        _silentLoad = silent;
        if (!silent) {
            setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
        }
        _api.fetchStopEta(stopUid, method(:onEtaResponse));
    }

    function onAutoRefresh() as Void {
        loadEta(true);
    }

    function onEtaResponse(code as Number, data as Lang.Object?) as Void {
        _requestInFlight = false;
        if (code != 200 || !(data instanceof Dictionary)) {
            if (!_silentLoad) {
                var msg = code == 401
                    ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                    : (WatchUi.loadResource(Rez.Strings.error_network) as String);
                setStatus(msg);
                WatchUi.requestUpdate();
            }
            return;
        }
        applyStopEta(data as Dictionary);
        WatchUi.requestUpdate();
    }

    function setStatus(message as String) as Void {
        MenuUtil.clearMenu(self);
        addItem(new WatchUi.MenuItem(message, null, :status, {}));
    }

    function applyStopEta(data as Dictionary) as Void {
        var stopName = JsonUtil.asString(data, "stopName");
        if (stopName != null) {
            _context.put("stopName", stopName);
        }
        var filter = FavoriteStorage.routeFilterFromFavorite(_hasFavorite ? _context : null);
        var dirFilter = FavoriteStorage.favoriteDirection(_hasFavorite ? _context : null);

        var etas = JsonUtil.asArray(data.get("etas"));
        if (etas == null) {
            etas = JsonUtil.asArray(data);
        }
        _etaRows = [] as Array<Dictionary>;
        _indexByItemId = {};

        if (etas != null) {
            for (var i = 0; i < etas.size(); i += 1) {
                var row = etas[i];
                if (!(row instanceof Dictionary)) {
                    continue;
                }
                var d = row as Dictionary;
                var routeUid = JsonUtil.asString(d, "routeUid");
                var routeName = JsonUtil.asString(d, "routeName");
                if (routeUid == null || routeName == null) {
                    continue;
                }
                var dir = JsonUtil.asNumber(d, "dir");
                if (dir == null) {
                    dir = JsonUtil.asNumber(d, "direction");
                }
                if (!EtaText.matchesRouteFilterDir(filter, routeUid, routeName, dir)) {
                    continue;
                }
                if (dirFilter != null && dir != null && dir != dirFilter) {
                    continue;
                }
                var status = JsonUtil.asString(d, "status");
                var etaSec = JsonUtil.asNumber(d, "etaSec");
                var etaMin = JsonUtil.asNumber(d, "estimateTime");
                if (etaMin == null) {
                    etaMin = JsonUtil.asNumber(d, "etaMinutes");
                }
                var dest = JsonUtil.asString(d, "destination");
                var etaLabel = EtaText.formatEtaLine(status, etaSec, etaMin);
                _etaRows.add({
                    "routeUid" => routeUid,
                    "routeName" => routeName,
                    "dir" => dir != null ? dir : 0,
                    "etaLabel" => etaLabel,
                    "destination" => dest,
                } as Dictionary);
            }
        }
        rebuildList();
    }

    function rebuildList() as Void {
        MenuUtil.clearMenu(self);
        if (_etaRows.size() == 0) {
            addItem(new WatchUi.MenuItem("—", null, :empty, {}));
        } else {
            for (var i = 0; i < _etaRows.size(); i += 1) {
                var row = _etaRows[i] as Dictionary;
                var routeName = JsonUtil.asString(row, "routeName");
                if (routeName == null) {
                    routeName = "—";
                }
                var etaLabel = JsonUtil.asString(row, "etaLabel");
                if (etaLabel == null) {
                    etaLabel = "";
                }
                var dest = JsonUtil.asString(row, "destination");
                var sub = etaLabel;
                if (dest != null && dest.length() > 0) {
                    sub = etaLabel + " · " + dest;
                }
                var itemId = "rt" + i.toString();
                _indexByItemId.put(itemId, i);
                addItem(new WatchUi.MenuItem(routeName, sub, itemId, {}));
            }
        }
        appendActions();
    }

    private function appendActions() as Void {
        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.refresh) as String,
                null,
                BusEtaConstants.ID_REFRESH,
                {}
            )
        );
        if (_hasFavorite) {
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.filter_routes) as String,
                    null,
                    BusEtaConstants.ID_FILTER,
                    {}
                )
            );
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.delete_favorite) as String,
                    null,
                    BusEtaConstants.ID_DELETE_FAV,
                    {}
                )
            );
        } else {
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.add_favorite) as String,
                    null,
                    BusEtaConstants.ID_ADD_FAV,
                    {}
                )
            );
        }
    }

    function rowIndexFromId(id as Lang.Object) as Number {
        var idx = _indexByItemId.get(id);
        if (idx instanceof Number) {
            return idx as Number;
        }
        return -1;
    }

    private function startAutoRefresh() as Void {
        stopAutoRefresh();
        _refreshTimer = new Timer.Timer();
        _refreshTimer.start(method(:onAutoRefresh), BusEtaConstants.AUTO_REFRESH_MS, true);
    }

    private function stopAutoRefresh() as Void {
        if (_refreshTimer != null) {
            _refreshTimer.stop();
            _refreshTimer = null;
        }
    }
}
