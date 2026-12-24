import Toybox.Lang;
import Toybox.WatchUi;

module MenuUtil {

    function clearMenu(menu as WatchUi.Menu2) as Void {
        while (menu.deleteItem(0) != null) {
        }
    }

    function foregroundView() as WatchUi.View? {
        var current = WatchUi.getCurrentView();
        if (current instanceof Array) {
            var pair = current as Array;
            if (pair.size() > 0) {
                var v = pair[0];
                if (v instanceof WatchUi.View) {
                    return v as WatchUi.View;
                }
            }
            return null;
        }
        if (current instanceof WatchUi.View) {
            return current as WatchUi.View;
        }
        return null;
    }
}