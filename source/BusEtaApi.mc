import Toybox.Communications;
import Toybox.Lang;

typedef ApiCallback as Method(responseCode as Number, data as Lang.Object?) as Void;

class BusEtaApi {

    private var _callback as ApiCallback or Null = null;

    private var _jsonGetOptions as Dictionary = {
        :method => Communications.HTTP_REQUEST_METHOD_GET,
        :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
    };

    function initialize() {
    }

    function fetchStopEta(stopUid as String, callback as ApiCallback) as Void {
        beginRequest(callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/stops/" + stopUid + "/eta";
        Communications.makeWebRequest(url, {}, _jsonGetOptions, method(:onResponse));
    }

    function fetchNearby(lat as Double, lon as Double, callback as ApiCallback) as Void {
        beginRequest(callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/stops/nearby";
        var params = {
            "lat" => lat,
            "lon" => lon,
            "radius" => BusEtaConstants.NEARBY_RADIUS_M,
        } as Dictionary;
        Communications.makeWebRequest(url, params, _jsonGetOptions, method(:onResponse));
    }

    function fetchRouteEta(routeUid as String, direction as Number, callback as ApiCallback) as Void {
        beginRequest(callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/routes/uid/" + routeUid + "/eta";
        var params = { "direction" => direction } as Dictionary;
        Communications.makeWebRequest(url, params, _jsonGetOptions, method(:onResponse));
    }

    function createSyncSession(body as Dictionary, callback as ApiCallback) as Void {
        beginRequest(callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/sync/sessions";
        Communications.makeWebRequest(
            url,
            body,
            {
                :method => Communications.HTTP_REQUEST_METHOD_POST,
                :headers => { "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON },
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            },
            method(:onResponse)
        );
    }

    //! Watch heartbeat + conditional poll:
    //! ?client=watch refreshes watchLastSeenAt; sinceVersion enables HTTP 304 when unchanged.
    function fetchSyncSession(code as String, sinceVersion as Number, callback as ApiCallback) as Void {
        beginRequest(callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/sync/sessions/" + code;
        var params = {
            "client" => "watch",
            "sinceVersion" => sinceVersion,
        } as Dictionary;
        Communications.makeWebRequest(url, params, _jsonGetOptions, method(:onResponse));
    }

    //! Watch leaving QR setup — marks session CLOSED so the web UI shows 已斷線.
    function closeSyncSession(code as String, callback as ApiCallback) as Void {
        beginRequest(callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/sync/sessions/" + code;
        Communications.makeWebRequest(
            url,
            {},
            {
                :method => Communications.HTTP_REQUEST_METHOD_DELETE,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            },
            method(:onResponse)
        );
    }

    private function beginRequest(callback as ApiCallback) as Void {
        _callback = callback;
    }

    //! SDK 9.3.1 makeWebRequest requires this exact data union.
    //! Callers still instanceof-check before casting.
    function onResponse(responseCode as Number, data as Dictionary or String or Null) as Void {
        var cb = _callback;
        _callback = null;
        if (cb != null) {
            cb.invoke(responseCode, data);
        }
    }
}
