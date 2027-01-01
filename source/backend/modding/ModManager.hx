package backend.modding;

import sys.FileSystem;
import sys.io.File;

import backend.Configs;

import backend.caching.Cache;

/**
 * A simple mod manager class.
 */
class ModManager
{
    /**
     * The name of the currently enabled mod.
     */
    public static var currentMod(default, null):String;

    /**
     * The name of every mod in the mods folder.
     */
    public static var list(get, never):Array<String>;

    static function get_list():Array<String>
    {
        return Cache.readDirectory("mods").filter((name) -> FileSystem.isDirectory('mods/$name'));
    }

    /**
     * Creates the mods folder and enables the last used mod.
     */
    public static function init():Void
    {
        try
        {
            Cache.createDirectory("mods");
        }
        catch (e:Dynamic)
        {
            trace('Mod folder could not be created! ($e)', "modding");
        }

        var savePath:String = Configs.folder + "mods.sav";

        if (FileSystem.exists(savePath))
            switchMod(File.getContent(savePath));
    }

    /**
     * Switches to a mod and saves it.
     * @param name The name of the mod's folder.
     */
    public static function switchMod(?name:String = ""):Void
    {
        if (name != "" && !Cache.exists('mods/$name'))
        {
            trace('[$name] Mod is not found!', "modding");
            return;
        }

        currentMod = name == "" ? null : name;
        Cache.loadMod(currentMod);

        FileSystem.createDirectory(Configs.folder);
        File.saveContent(Configs.folder + "mods.sav", name);
    }
}
