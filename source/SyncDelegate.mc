import Toybox.Lang;
import Toybox.WatchUi;

class SyncDelegate extends WatchUi.BehaviorDelegate {

    private var _view as SyncView;

    function initialize(view as SyncView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onBack() as Boolean {
        if (_view.hasActiveSession()) {
            var dialog = new WatchUi.Confirmation(
                WatchUi.loadResource(Rez.Strings.sync_confirm_done) as String
            );
            WatchUi.pushView(
                dialog,
                new SyncExitConfirmDelegate(_view),
                WatchUi.SLIDE_IMMEDIATE
            );
            return true;
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    //! START / SELECT: retry session creation after network / cold-start failure.
    function onSelect() as Boolean {
        _view.startSession();
        return true;
    }
}

class SyncExitConfirmDelegate extends WatchUi.ConfirmationDelegate {

    private var _view as SyncView;

    function initialize(view as SyncView) {
        ConfirmationDelegate.initialize();
        _view = view;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        // Pop the Confirmation first so SyncView is top again.
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        if (response == WatchUi.CONFIRM_NO) {
            // Stay on QR screen — SyncView.onShow resumes polling.
            return true;
        }
        if (response == WatchUi.CONFIRM_YES) {
            _view.closeSessionAndExit();
        }
        return true;
    }
}
