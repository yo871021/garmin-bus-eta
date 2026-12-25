import Toybox.Lang;
import Toybox.WatchUi;

class RouteStopsView extends WatchUi.Menu2 {

    private var _routeUid as String;
    private var _routeName as String;
    private var _direction as Number;
    private var _departure as String or Null = null;
    private var _destination as String or Null = null;
    private var _indexByItemId as Dictionary = {};
    private var _api as BusEtaApi or Null = null;
    private var _backoff as PollBackoff;
    private var _autoRefreshActive as Boolean = false;
    private var _requestInFlight as Boolean = false;
    private var _silentLoad as Boolean = false;

    function initialize(
        routeUid as String,
        routeName as String,
        direction as Number,
        departure as String or Null,
        destination as String or Null
    ) {
        _routeUid = routeUid;
        _routeName = routeName;
        _direction = direction;
        _departure = departure;
        _destination = destination;
        _api = new BusEtaApi();
        _backoff = new PollBackoff(
            BusEtaConstants.AUTO_REFRESH_MS,
            BusEtaConstants.AUTO_REFRESH_CAP_MS
        );
        Menu2.initialize({:title => titled()});
        setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
    }

    function onShow() as Void {
        _autoRefreshActive = true;
        // Immediate load; one-shot next poll is scheduled when the response completes.
        refreshNow();
    }

    function onHide() as Void {
        _autoRefreshActive = false;
        _backoff.stop();
    }

    function routeUid() as String {
        return _routeUid;
    }

    function routeName() as String {
        return _routeName;
    }

    function direction() as Number {
        return _direction;
    }

    function setDirection(direction as Number) as Void {
        _direction = direction;
    }

    //! Terminus of the *current* direction (dir 0 → destination, dir 1 → departure).
    function currentDirectionDest() as String or Null {
        if (_direction == 0) {
            return _destination;
        }
        return _departure;
    }

    //! Destination of the *other* direction (for "往 XX" switch subtitle).
    function otherDirectionDest() as String or Null {
        if (_direction == 0) {
            return _departure;
        }
        return _destination;
    }

    function switchDirectionSubtitle() as String {
        var toward = towardLabel(otherDirectionDest());
        if (toward != null) {
            return toward;
        }
        return WatchUi.loadResource(Rez.Strings.switch_direction_hint) as String;
    }

    //! Title: `路線名 · 往XX (去程/回程)` when terminus known; else `路線名 · 去程/回程`.
    private function titled() as String {
        var dirLabel = EtaText.directionLabel(_direction);
        var toward = towardLabel(currentDirectionDest());
        if (toward != null) {
            return _routeName + " · " + toward + " (" + dirLabel + ")";
        }
        return _routeName + " · " + dirLabel;
    }

    private function towardLabel(dest as String or Null) as String or Null {
        if (dest != null && dest.length() > 0) {
            var template = WatchUi.loadResource(Rez.Strings.toward_destination) as String;
            return Lang.format(template, [dest]);
        }
        return null;
    }

    //! Manual START refresh / direction switch: fire now and reset backoff to base.
    function refreshNow() as Void {
        _backoff.reset();
        _backoff.stop();
        loadRoute(false);
    }

    function loadRoute(silent as Boolean) as Void {
        if (silent && _requestInFlight) {
            return;
        }
        _requestInFlight = true;
        _silentLoad = silent;
        setTitle(titled());
        if (!silent) {
            setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
        }
        _api.fetchRouteEta(_routeUid, _direction, method(:onRouteResponse));
    }

    function onAutoRefresh() as Void {
        loadRoute(true);
    }

    function onRouteResponse(code as Number, data as Lang.Object?) as Void {
        _requestInFlight = false;
        if (code == 200 && data instanceof Dictionary) {
            _backoff.onSuccess();
            applyRouteEta(data as Dictionary);
            WatchUi.requestUpdate();
        } else {
            if (PollBackoff.isTransientFailure(code)) {
                _backoff.onFailure();
            }
            if (!_silentLoad) {
                setStatus(UiText.httpErrorMessage(code));
                WatchUi.requestUpdate();
            }
        }
        scheduleNextRefresh();
    }

    private function scheduleNextRefresh() as Void {
        if (!_autoRefreshActive) {
            return;
        }
        _backoff.schedule(method(:onAutoRefresh));
    }

    function setStatus(message as String) as Void {
        MenuUtil.clearMenu(self);
        addItem(new WatchUi.MenuItem(message, null, :status, {}));
    }

    function applyRouteEta(data as Dictionary) as Void {
        var parsed = RouteEtaModel.parse(data, _direction, _departure, _destination);
        var routeName = JsonUtil.asString(parsed, "routeName");
        if (routeName != null) {
            _routeName = routeName;
        }
        _departure = JsonUtil.asString(parsed, "departure");
        _destination = JsonUtil.asString(parsed, "destination");
        setTitle(titled());

        MenuUtil.clearMenu(self);
        _indexByItemId = {};

        var stops = JsonUtil.asArray(parsed.get("stops"));
        if (stops == null) {
            return;
        }
        for (var i = 0; i < stops.size(); i += 1) {
            var item = stops[i];
            if (!(item instanceof Dictionary)) {
                continue;
            }
            var row = item as Dictionary;
            var stopName = JsonUtil.asString(row, "stopName");
            if (stopName == null) {
                stopName = "—";
            }
            var sub = JsonUtil.asString(row, "sub");
            var itemId = "st" + i.toString();
            _indexByItemId.put(itemId, i);
            addItem(new WatchUi.MenuItem(stopName, sub, itemId, {}));
        }
        // Stops only — direction / refresh live in the START action menu.
    }
}
