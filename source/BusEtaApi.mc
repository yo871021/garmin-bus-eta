import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

typedef ApiCallback as Lang.Method(responseCode as Number, data as Lang.Object?) as Void;

class BusEtaApi {

    private var _requestType as Symbol or Null = null;
    private var _callback as ApiCallback or Null = null;

    function initialize() {
    }

    function fetchStopEta(stopUid as String, callback as ApiCallback) as Void {
        _requestType = :stopEta;
        _callback = callback;
        var url = BusEtaConstants.API_BASE + "/api/v1/stops/" + stopUid + "/eta";
        Communications.makeWebRequest(url, null, {:responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON}, method(:onResponse));
    }

    function fetchNearby(lat as Float, lon as Float, callback as ApiCallback) as Void {
        _requestType = :nearby;
        _callback = callback;
        var url = BusEtaConstants.API_BASE + "/api/v1/stops/nearby?lat=" + lat.format("%.6f") + "&lon=" + lon.format("%.6f") + "&radius=" + BusEtaConstants.NEARBY_RADIUS_M;
        Communications.makeWebRequest(url, null, {:responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON}, method(:onResponse));
    }

    function searchRoutes(keyword as String, callback as ApiCallback) as Void {
        _requestType = :routeSearch;
        _callback = callback;
        var url = BusEtaConstants.API_BASE + "/api/v1/routes/search?keyword=" + uriEncode(keyword);
        Communications.makeWebRequest(url, null, {:responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON}, method(:onResponse));
    }

    function fetchRouteEta(routeUid as String, direction as Number, callback as ApiCallback) as Void {
        _requestType = :routeEta;
        _callback = callback;
        var url = BusEtaConstants.API_BASE + "/api/v1/routes/uid/" + routeUid + "/eta?direction=" + direction.format("%d");
        Communications.makeWebRequest(url, null, {:responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON}, method(:onResponse));
    }

    function createSyncSession(callback as ApiCallback) as Void {
        _requestType = :syncCreate;
        _callback = callback;
        var url = BusEtaConstants.API_BASE + "/api/v1/sync/sessions";
        Communications.makeWebRequest(
            url,
            {},
            {
                :method => Communications.REQUEST_POST,
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON,
            },
            method(:onResponse)
        );
    }

    function fetchSyncSession(code as String, callback as ApiCallback) as Void {
        _requestType = :syncFetch;
        _callback = callback;
        var url = BusEtaConstants.API_BASE + "/api/v1/sync/sessions/" + code;
        Communications.makeWebRequest(url, null, {:responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON}, method(:onResponse));
    }

    function onResponse(responseCode as Number, data as Dictionary or String or Null) as Void {
        if (_callback != null) {
            _callback.call([responseCode, data]);
        }
        _callback = null;
        _requestType = null;
    }

    private function uriEncode(text as String) as String {
        // Minimal encoding for route keywords (digits, Chinese, prefixes).
        return text;
    }
}