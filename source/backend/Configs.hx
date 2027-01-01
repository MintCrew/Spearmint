package backend;

import flixel.input.keyboard.FlxKey;

import haxe.Serializer;
import haxe.Unserializer;

import sys.FileSystem;
import sys.io.File;

import backend.utils.SystemUtil;

/**
 * Handles the engine's configs. Heavily inspired off of Heaps.IO.
 */
class Configs
{
    /**
     * Gets the folder where the configs should be saved in.
     */
    public static var folder(get, never):String;

    static function get_folder():String
    {
        switch (SystemUtil.getOS())
        {
            case "Windows":
                return Sys.getEnv("APPDATA") + "/FunkinSpearmint/";

            case "Mac":
                return Sys.getEnv("HOME") + "/Library/Application Support/FunkinSpearmint/";

            default:
                return (Sys.getEnv("XDG_DATA_HOME") ?? Sys.getEnv("HOME") + "/.local/share") + "/FunkinSpearmint/";
        }
    }

    /**
     * A map containing base engine configs. 
     */
    static var engine:Map<String, Dynamic>;

    /**
     * Gets a key from the engine's configs.
     * @param key The key itself.
     * @return The data it's storing.
     */
    public static function get(key:String):Dynamic
    {
        return engine.get(key);
    }

    /**
     * Sets a value to a given key. 
     * @param key The key that needs to be updated.
     * @param value The new value.
     */
    public static function set(key:String, value:Dynamic):Void
    {
        engine.set(key, value);
    }

    /**
     * Saves the config file.
     */
    public static function save():Void
    {
        FileSystem.createDirectory(folder);
        File.saveContent(folder + "configs.sav", Serializer.run(engine));
    }

    /**
     * Unserializes and loads the config file with all of the required default values. 
     */
    public static function load():Void
    {
        engine =
        [
            "renderer" => switch (SystemUtil.getOS())
            {
                case "Windows":
                    "direct3d11";

                case "Mac":
                    "metal";

                default:
                    "vulkan";
            },

            "framerate" => 60,

            "uiLeft" => [FlxKey.LEFT, FlxKey.A],
            "uiDown" => [FlxKey.DOWN, FlxKey.S],
            "uiUp" => [FlxKey.UP, FlxKey.W],
            "uiRight" => [FlxKey.RIGHT, FlxKey.D],

            "accept" => [FlxKey.ENTER, FlxKey.SPACE],
            "back" => [FlxKey.ESCAPE, FlxKey.BACKSPACE],

            "volume" => 1,
            "muted" => false,

            "volumeUp" => [FlxKey.PLUS, FlxKey.NUMPADPLUS],
            "volumeDown" => [FlxKey.MINUS, FlxKey.NUMPADMINUS],
            "volumeMute" => [FlxKey.ZERO, FlxKey.NUMPADZERO]
        ];

        try
        {
            var saved:Dynamic = Unserializer.run(File.getContent(folder + "configs.sav"));

            for (key in engine.keys())
            {
                if (saved.get(key) != null)
                    engine.set(key, saved.get(key));
            }
        }
        catch (error) {}
    }
}
