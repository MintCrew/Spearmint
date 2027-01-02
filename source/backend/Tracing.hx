package backend;

import flixel.util.FlxColor;

import haxe.Log;
import haxe.PosInfos;

import backend.native.Console;

/**
 * A trace level definable.
 */
typedef TraceLevel =
{
    /**
     * The name/key of the level.
     */
    var name:String;

    /**
     * The display text of the level.
     */
    var display:String;

    /**
     * The color of the box the level display text is sitting at.
     */
    var color:FlxColor;
}

/**
 * A backend class utilizing the ANSI escape codes to create some cool and stylized traces.
 * It's use case is pretty straightforward.
 * 
 * For example:
 * trace("this is my trace", LEVEL_NAME);
 * Replace "LEVEL_NAME" with the trace level you would wanna use as a string (not the display name).
 * 
 * trace("this is trace", "trace"); [the second argument can be left out since the "trace" level is used by default]
 * trace("this is info", "info");
 * trace("this is warning", "warning");
 * trace("this is error", "error);
 * 
 * trace("this is info without the class path", "info", false);
 */
class Tracing
{
    /**
     * A map containing all avaliable tracing levels.
     */
    static var levels:Map<String, TraceLevel> = new Map<String, TraceLevel>();

    /**
     * Initializes the new tracing system, overriding Haxe's default trace function.
     */
    public static function init():Void
    {
        Console.enableColors();

        addLevel({name: "trace", display: "TRACE", color: 0xFFB4B4B4});
        addLevel({name: "info", display: "INFO", color: 0xFF7CC4FF});
        addLevel({name: "warning", display: "WARNING", color: 0xFFFFD75F});
        addLevel({name: "error", display: "ERROR", color: 0xFFFF5F5F});

        addLevel({name: "modding", display: "MODDING", color: 0xFFA690E2});
        addLevel({name: "scripting", display: "SCRIPTING", color: 0xFF6BBF7B});

        var print:(Dynamic, ?PosInfos) -> Void = Log.trace;

        Log.trace = function(value:Dynamic, ?infos:PosInfos):Void
        {
            if (infos.className == "insanity.ConfigUtil")
                throw Std.string(value).replace("WARNING: ", "");

            var level:TraceLevel = levels[infos.customParams == null ? "trace" : Std.string(infos.customParams[0])];

            if (level == null)
            {
                print(value, infos);
                return;
            }

            var textColor:FlxColor = level.color.luminance > 0.5 ? FlxColor.BLACK : FlxColor.WHITE;
            var finalStr:String = makeBox(level.display, level.color, textColor);

            if (infos.customParams == null || infos.customParams[1] != false)
                finalStr += makeBox('${infos.fileName}:${infos.lineNumber}', 0xFF606060, FlxColor.WHITE);

            Sys.println('$finalStr \x1b[97m$value\x1b[0m');
        };
    }

    /**
     * Makes a box with text inside of it.
     * @param text The text inside the box.
     * @param color The color of the box.
     * @param textColor The color of the text.
     * @return A string formatted as an ANSI escape code.
     */
    static function makeBox(text:String, color:FlxColor, textColor:FlxColor):String
    {
        return '\x1b[48;2;${color.red};${color.green};${color.blue}m\x1b[38;2;${textColor.red};${textColor.green};${textColor.blue}m $text \x1b[0m';
    }

    /**
     * Adds a new level.
     * @param level The new level's data.
     */
    public static function addLevel(level:TraceLevel):Void
    {
        levels[level.name] = level;
    }

    /**
     * Removes a level.
     * @param name The name of the level that should be removed.
     */
    public static function removeLevel(name:String):Void
    {
        levels.remove(name);
    }
}
