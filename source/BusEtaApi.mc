import Toybox.Communications;
import Toybox.Lang;

typedef ApiCallback as Method(responseCode as Number, data as Lang.Object?) as Void;

class BusEtaApi {

    private var _requestType as Symbol or Null = null;
    private var _callback as ApiCallback or Null = null;

    private var _jsonGetOptions as Dictionary = {
        :method => Communications.HTTP_REQUEST_METHOD_GET,
        :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
    };

    function initialize() {
    }

    function fetchStopEta(stopUid as String, callback as ApiCallback) as Void {
        beginRequest(:stopEta, callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/stops/" + stopUid + "/eta";
        Communications.makeWebRequest(url, {}, _jsonGetOptions, method(:onResponse));
    }

    function fetchNearby(lat as Double, lon as Double, callback as ApiCallback) as Void {
        beginRequest(:nearby, callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/stops/nearby";
        var params = {
            "lat" => lat,
            "lon" => lon,
            "radius" => BusEtaConstants.NEARBY_RADIUS_M,
        } as Dictionary;
        Communications.makeWebRequest(url, params, _jsonGetOptions, method(:onResponse));
    }

    function searchRoutes(keyword as String, callback as ApiCallback) as Void {
        beginRequest(:routeSearch, callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/routes/search";
        var params = { "keyword" => keyword } as Dictionary;
        Communications.makeWebRequest(url, params, _jsonGetOptions, method(:onResponse));
    }

    function fetchRouteEta(routeUid as String, direction as Number, callback as ApiCallback) as Void {
        beginRequest(:routeEta, callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/routes/uid/" + routeUid + "/eta";
        var params = { "direction" => direction } as Dictionary;
        Communications.makeWebRequest(url, params, _jsonGetOptions, method(:onResponse));
    }

    function createSyncSession(body as Dictionary, callback as ApiCallback) as Void {
        beginRequest(:syncCreate, callback);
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

    function fetchSyncSession(code as String, callback as ApiCallback) as Void {
        beginRequest(:syncFetch, callback);
        var url = BusEtaConstants.API_BASE + "/api/v1/sync/sessions/" + code;
        Communications.makeWebRequest(url, {}, _jsonGetOptions, method(:onResponse));
    }

    private function beginRequest(requestType as Symbol, callback as ApiCallback) as Void {
        _requestType = requestType;
        _callback = callback;
    }

    function onResponse(responseCode as Number, data as Dictionary or String or Null) as Void {
        var cb = _callback;
        _callback = null;
        _requestType = null;
        if (cb != null) {
            cb.invoke(responseCode, data);
        }
    }
}