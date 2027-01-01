package mint.motion;

import flixel.util.FlxTimer;

/**
 * A timer class that fixes issues FlxTimer had.
 */
@:access(flixel.util.FlxTimerManager)
class MintTimer extends FlxTimer
{
    public function new()
    {
        super();
    }

    /**
     * Calls a function after a set amount of time.
     * @param time The time to wait in seconds.
     * @param onComplete The function that gets called.
     * @return The timer itself.
     */
    public static function wait(time:Float, onComplete:Void->Void):FlxTimer
    {
        return new MintTimer().start(time, (_) -> onComplete());
    }

    /**
     * Calls a function a set amount of times.
     * @param time The time between each call in seconds.
     * @param onComplete The function that gets called with the number of the current loop as the argument.
     * @param loops How many times the function gets called. 0 will loop forever.
     * @return The timer itself.
     */
    public static function loop(time:Float, onComplete:Int->Void, loops:Int = 0):FlxTimer
    {
        return new MintTimer().start(time, (timer) -> onComplete(timer.elapsedLoops), loops);
    }

    /**
     * Starts the timer instance.
     * @param time How long a loop takes in seconds.
     * @param onComplete The function that gets called after every loop.
     * @param loops How many times the timer loops. 0 will loop forever.
     * @return The timer itself.
     */
    override function start(time:Float = 1, ?onComplete:FlxTimer->Void, loops:Int = 1):FlxTimer
    {
        manager._timers?.remove(this);
        manager = FlxTimer.globalManager;

        _inManager = false;

        return super.start(time, onComplete, loops);
    }

    /**
     * Updates the time of the timer.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        _timeCounter += elapsed;

        if (_timeCounter >= time)
            _loopsCounter++;
    }

    /**
     * Calls the function once for every finished loop.
     */
    override function onLoopFinished():Void
    {
        if (_timeCounter < time)
            return;

        if (!active)
        {
            _loopsCounter--;
            return;
        }

        _timeCounter -= time;
        finished = loops > 0 && _loopsCounter >= loops;

        super.onLoopFinished();

        if (active && time > 0 && _timeCounter >= time)
        {
            _loopsCounter++;
            onLoopFinished();
        }
    }
}
