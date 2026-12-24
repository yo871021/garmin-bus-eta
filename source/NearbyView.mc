import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.WatchUi;

class NearbyView extends WatchUi.View {

    private var _status as String;
    private var _api as BusEtaApi or Null = null;
    private var _active as Boolean = false;

    function initialize() {
        View.initialize();
        _status = WatchUi.loadResource(Rez.Strings.gps_acquiring) as String;
        _api = new BusEtaApi();
    }

    function onShow() as Void {
        _active = true;
        requestLocation();
    }

    function onHide() as Void {
        _active = false;
        Position.enableLocationEvents(Position.LOCATION_DISABLE, null);
    }

    private function requestLocation() as Void {
        _status = WatchUi.loadResource(Rez.Strings.gps_acquiring) as String;
        WatchUi.requestUpdate();

        var info = Position.getInfo();
        if (info != null && info.position != null) {
            onLocation(info);
            return;
        }

        Position.enableLocationEvents(Position.LOCATION_ONE_SHOT, method(:onLocation));
    }

    function onLocation(info as Position.Info) as Void {
        if (!_active) {
            return;
        }
        if (info == null || info.position == null) {
            _status = WatchUi.loadResource(Rez.Strings.gps_failed) as String;
            WatchUi.requestUpdate();
            return;
        }
        _status = WatchUi.loadResource(Rez.Strings.loading) as String;
        WatchUi.requestUpdate();
        var coords = info.position.toDegrees();
        if (coords == null || coords.size() < 2) {
            _status = WatchUi.loadResource(Rez.Strings.gps_failed) as String;
            WatchUi.requestUpdate();
            return;
        }
        var lat = coords[0];
        var lon = coords[1];
        _api.fetchNearby(lat, lon, method(:onNearbyResponse));
    }

    function onNearbyResponse(code as Number, data as Lang.Object?) as Void {
        if (!_active) {
            return;
        }
        if (code != 200) {
            _status = code == 401
                ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                : (WatchUi.loadResource(Rez.Strings.error_network) as String);
            WatchUi.requestUpdate();
            return;
        }
        var list = JsonUtil.asArray(data);
        var rows = [] as Array<Dictionary>;
        if (list != null) {
            for (var i = 0; i < list.size(); i += 1) {
                if (list[i] instanceof Dictionary) {
                    rows.add(list[i] as Dictionary);
                }
            }
        }
        if (rows.size() == 0) {
            _status = WatchUi.loadResource(Rez.Strings.no_nearby) as String;
            WatchUi.requestUpdate();
            return;
        }
        _active = false;
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        var nearbyMenu = new NearbyMenu(rows);
        WatchUi.pushView(nearbyMenu, new NearbyMenuDelegate(nearbyMenu), WatchUi.SLIDE_LEFT);
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            dc.getWidth() / 2,
            dc.getHeight() / 2,
            Graphics.FONT_MEDIUM,
            _status,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }
}
