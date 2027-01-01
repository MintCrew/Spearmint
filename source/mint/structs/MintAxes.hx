package mint.structs;

import flixel.util.FlxAxes;

/**
 * Every axis that can be used.
 */
@:forward(x, y)
enum abstract MintAxes(FlxAxes) from FlxAxes to FlxAxes
{
    var X = FlxAxes.X;
    var Y = FlxAxes.Y;

    var XY = FlxAxes.XY;
    var NONE = FlxAxes.NONE;

    /**
     * Turns a string into axes.
     * @param name The name of the axes.
     * @return The axes.
     */
    @:from
    static function fromString(name:String):MintAxes
    {
        return FlxAxes.fromString(name);
    }

    /**
     * Turns the axes into a string.
     * @return The name of the axes in uppercase.
     */
    @:to
    function toString():String
    {
        return this.toString().toUpperCase();
    }
}
