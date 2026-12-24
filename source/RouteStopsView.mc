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

    //! Destination of the *other* direction (for "往 XX" switch subtitle).
    function otherDirectionDest() as String or Null {
        if (_direction == 0) {
            return _departure;
        }
        return _destination;
    }

    function switchDirectionSubtitle() as String {
        var other = otherDirectionDest();
        if (other != null && other.length() > 0) {
            var template = WatchUi.loadResource(Rez.Strings.toward_destination) as String;
            return Lang.format(template, [other]);
        }
        return WatchUi.loadResource(Rez.Strings.switch_direction_hint) as String;
    }

    private function titled() as String {
        return _routeName + " · " + EtaText.directionLabel(_direction);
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
                var msg = code == 401
                    ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                    : (WatchUi.loadResource(Rez.Strings.error_network) as String);
                setStatus(msg);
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
        var routeName = JsonUtil.asString(data, "routeName");
        if (routeName != null) {
            _routeName = routeName;
        }
        setTitle(titled());

        var stops = JsonUtil.asArray(data.get("stops"));
        var buses = JsonUtil.asArray(data.get("buses"));
        var busBySeq = {} as Dictionary;
        if (buses != null) {
            for (var b = 0; b < buses.size(); b += 1) {
                var bus = buses[b];
                if (!(bus instanceof Dictionary)) {
                    continue;
                }
                var bd = bus as Dictionary;
                var seq = JsonUtil.asNumber(bd, "seq");
                if (seq != null) {
                    busBySeq.put(seq, bd);
                }
            }
        }

        // Learn endpoints from the last stop of the current direction.
        if (stops != null && stops.size() > 0) {
            var lastStop = stops[stops.size() - 1];
            if (lastStop instanceof Dictionary) {
                var lastName = JsonUtil.asString(lastStop as Dictionary, "stopName");
                if (lastName != null && lastName.length() > 0) {
                    if (_direction == 0) {
                        _destination = lastName;
                    } else {
                        _departure = lastName;
                    }
                }
            }
        }

        MenuUtil.clearMenu(self);
        _indexByItemId = {};

        if (stops != null) {
            for (var i = 0; i < stops.size(); i += 1) {
                var s = stops[i];
                if (!(s instanceof Dictionary)) {
                    continue;
                }
                var sd = s as Dictionary;
                var stopName = JsonUtil.asString(sd, "stopName");
                if (stopName == null) {
                    stopName = "—";
                }
                var stopSeq = JsonUtil.asNumber(sd, "seq");
                var sub = "";
                var matchedBus = stopSeq != null ? busBySeq.get(stopSeq) : null;
                var marker = WatchUi.loadResource(Rez.Strings.bus_marker) as String;
                if (matchedBus instanceof Dictionary) {
                    var busDict = matchedBus;
                    var plate = JsonUtil.asString(busDict, "plate");
                    var status = JsonUtil.asString(busDict, "status");
                    var busEtaSec = JsonUtil.asNumber(busDict, "etaSec");
                    var etaLabel = EtaText.formatEtaLine(status, busEtaSec, null);
                    sub = marker + (plate != null ? " " + plate + " " : " ") + etaLabel;
                } else {
                    var stopStatus = JsonUtil.asString(sd, "status");
                    var stopEtaSec = JsonUtil.asNumber(sd, "etaSec");
                    if (stopStatus != null || stopEtaSec != null) {
                        sub = EtaText.formatEtaLine(stopStatus, stopEtaSec, null);
                    }
                }
                var itemId = "st" + i.toString();
                _indexByItemId.put(itemId, i);
                addItem(new WatchUi.MenuItem(stopName, sub.length() > 0 ? sub : null, itemId, {}));
            }
        }
        // Stops only — direction / refresh live in the START action menu.
    }
}
