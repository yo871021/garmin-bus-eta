import Toybox.Lang;
import Toybox.WatchUi;

//! Shared watch UI copy helpers (no networking / storage).
module UiText {

    function httpErrorMessage(code as Number) as String {
        if (code == 401) {
            return WatchUi.loadResource(Rez.Strings.error_unauthorized) as String;
        }
        return WatchUi.loadResource(Rez.Strings.error_network) as String;
    }
}
