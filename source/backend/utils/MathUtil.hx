package backend.utils;

import flixel.FlxG;

import flixel.math.FlxMath;

/**
 * Utilities for performing mathematical operations.
 *
 * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/util/MathUtil.hx
 */
class MathUtil
{
    /**
     * Perform linear interpolation between the base and the target, based on the current framerate.
     * @param from The starting value, when `speed <= 0`.
     * @param to The ending value, when `speed >= 1`.
     * @param speed Value used to interpolate between `from` and `to`.
     *
     * @return The interpolated value.
     */
    public static function framerateLerp(from:Float, to:Float, speed:Float):Float
    {
        return FlxMath.lerp(from, to, FlxMath.getElapsedLerp(speed, FlxG.elapsed));
    }

    /**
     * Exponential decay interpolation.
     *
     * Framerate-independent because the rate-of-change is proportional to the difference, so you can
     * use the time elapsed since the last frame as `elapsed` and the function will be consistent.
     *
     * @param from The starting or current value.
     * @param to The value this function approaches.
     * @param elapsed The change in time along the function in seconds.
     * @param duration Time in seconds to reach `to` within `precision`, relative to the original distance.
     * @param precision Relative target precision of the interpolation. Defaults to 1% distance remaining.
     *
     * @see https://twitter.com/FreyaHolmer/status/1757918211679650262
     *
     * @return The interpolated value.
     */
    public static function smoothLerpPrecision(from:Float, to:Float, elapsed:Float, duration:Float, precision:Float = 1 / 100):Float
    {
        return FlxMath.lerp(to, from, Math.pow(precision, elapsed / duration));
    }

    /**
     * Snap a value to another if it's within a certain distance (inclusive).
     *
     * Helpful when using functions like `smoothLerpPrecision` to ensure the value actually reaches the target.
     *
     * @param value The base value to conditionally snap.
     * @param target The target value to snap to.
     * @param distance Maximum distance between the two for snapping to occur.
     *
     * @return `target` if `value` is within `distance` of it, otherwise `value`.
     */
    public static function snap(value:Float, target:Float, distance:Float):Float
    {
        return Math.abs(target - value) <= distance ? target : value;
    }
}
