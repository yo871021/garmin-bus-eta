import Toybox.Lang;
import Toybox.Timer;

//! One-shot poll scheduler with exponential backoff on consecutive transient failures.
//! Views own an instance; HTTP stays in BusEtaApi, persistence in FavoriteStorage.
class PollBackoff {

    private var _baseMs as Number;
    private var _capMs as Number;
    private var _delayMs as Number;
    private var _timer as Timer.Timer or Null = null;

    function initialize(baseMs as Number, capMs as Number) {
        _baseMs = baseMs;
        _capMs = capMs;
        _delayMs = baseMs;
    }

    function delayMs() as Number {
        return _delayMs;
    }

    function baseMs() as Number {
        return _baseMs;
    }

    function reset() as Void {
        _delayMs = _baseMs;
    }

    //! Success (HTTP 200 / 304): return to base interval immediately.
    function onSuccess() as Void {
        reset();
    }

    //! Consecutive network / 5xx: base → 2× → 4× … capped.
    function onFailure() as Void {
        var next = _delayMs * 2;
        if (next > _capMs) {
            next = _capMs;
        }
        if (next < _baseMs) {
            next = _baseMs;
        }
        _delayMs = next;
    }

    function stop() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    //! Schedule a single fire after the current delay (never repeating).
    function schedule(callback as Method) as Void {
        stop();
        _timer = new Timer.Timer();
        _timer.start(callback, _delayMs, false);
    }

    //! Connect IQ: code ≤ 0 is BLE/network failure; ≥ 500 is server error.
    static function isTransientFailure(code as Number) as Boolean {
        return code <= 0 || code >= 500;
    }
}
