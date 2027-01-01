package mint.structs;

import openfl.display.BlendMode;

/**
 * Every blend mode that a sprite can apply.
 */
enum abstract MintBlend(BlendMode) from BlendMode to BlendMode
{
    var NORMAL = BlendMode.NORMAL;

    var ADD = BlendMode.ADD;
    var SUBTRACT = BlendMode.SUBTRACT;

    var MULTIPLY = BlendMode.MULTIPLY;
    var SCREEN = BlendMode.SCREEN;
    var OVERLAY = BlendMode.OVERLAY;

    var DARKEN = BlendMode.DARKEN;
    var LIGHTEN = BlendMode.LIGHTEN;

    var HARDLIGHT = BlendMode.HARDLIGHT;
    var SOFTLIGHT = BlendMode.SOFTLIGHT;

    var COLORDODGE = BlendMode.COLORDODGE;
    var COLORBURN = BlendMode.COLORBURN;

    var DIFFERENCE = BlendMode.DIFFERENCE;
    var EXCLUSION = BlendMode.EXCLUSION;
    var INVERT = BlendMode.INVERT;

    var HUE = BlendMode.HUE;
    var SATURATION = BlendMode.SATURATION;
    var COLOR = BlendMode.COLOR;
    var LUMINOSITY = BlendMode.LUMINOSITY;

    var ALPHA = BlendMode.ALPHA;
    var ERASE = BlendMode.ERASE;

    var LAYER = BlendMode.LAYER;
    var SHADER = BlendMode.SHADER;

    /**
     * Turns a string into a blend mode.
     * @param name The name of the blend mode in uppercase.
     * @return The blend mode.
     */
    @:from
    static function fromString(name:String):MintBlend
    {
        return (name?.toLowerCase() : BlendMode);
    }

    /**
     * Turns the blend mode into a string.
     * @return The name of the blend mode in uppercase.
     */
    @:to
    function toString():String
    {
        return (this : String)?.toUpperCase();
    }
}
