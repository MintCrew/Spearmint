package backend.caching;

import haxe.io.Path;

import sys.FileSystem;
import sys.io.File;

import animate.FlxAnimateFrames;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxBitmapFont;
import flixel.graphics.frames.FlxFramesCollection;

import flixel.system.FlxAssets.FlxShader;

import hxvlc.flixel.FlxInternalVideo;

import lime.graphics.Image;
import lime.media.AudioBuffer;

import openfl.display.BitmapData;

import backend.caching.components.AtlasCache;
import backend.caching.components.AudioCache;
import backend.caching.components.FontCache;
import backend.caching.components.ShaderCache;
import backend.caching.components.TextureCache;
import backend.caching.components.VideoCache;

/**
 * A robust mark-and-sweep caching system.
 */
class Cache
{
    /**
     * Every asset the current state needs or is using by its path. If a path is set to false that means its being preloaded.
     */
    public static var used:Map<String, Bool> = [];

    /**
     * Every asset that gets preloaded when the game opens. These paths don't get cleared.
     */
    public static var initialAssets:Array<String> = ["images/coconut", "audios/fallback"];

    /**
     * The cache for Animate atlases.
     */
    static var atlases:AtlasCache = new AtlasCache();

    /**
     * The cache for font files and bitmap fonts.
     */
    static var fonts:FontCache = new FontCache();

    /**
     * The cache for textures.
     */
    static var textures:TextureCache = new TextureCache();

    /**
     * The cache for audios.
     */
    static var audios:AudioCache = new AudioCache();

    /**
     * The cache for shaders.
     */
    static var shaders:ShaderCache = new ShaderCache();

    /**
     * The cache for videos.
     */
    static var videos:VideoCache = new VideoCache();

    /**
     * Every cache component grouped in one array.
     */
    static var components:Array<CacheComponent<Dynamic>> =[atlases, fonts, textures, audios, shaders, videos];

    /**
     * The folders the assets get searched in.
     */
    static var folders:Array<String> = ["assets/"];

    /**
     * Switches to a mod's assets folder and makes every cached asset check its file again for any updates.
     * @param name The name of the mod's folder. An invalid mod just reverts to the base assets.
     */
    public static function loadMod(name:String):Void
    {
        folders = name == null ? ["assets/"] : ['mods/$name/assets/', "assets/"];

        for (component in components)
            component.refresh();
    }

    /**
     * Checks if a path already starts with `assets` or `mods`.
     * @param path The path to check.
     * @return Whether the path starts with one of the two or not.
     */
    static function hasRoot(path:String):Bool
    {
        return ["assets", "mods"].contains(path.split("/")[0]);
    }

    /**
     * Finds every folder a path exists in. Paths that try to go back a folder with `..` DON'T WORK!!
     * @param path The path to search for.
     * @return Every full path that was found.
     */
    static function findPaths(path:String):Array<String>
    {
        if ('/$path/'.replace("\\", "/").contains("/../"))
            return [];

        var assetsRoots:Array<String> = hasRoot(path) ? [""] : folders;
        var assetsFound:Array<String> = [];

        for (folder in assetsRoots)
        {
            if (FileSystem.exists(folder + path))
                assetsFound.push(folder + path);
        }

        return assetsFound;
    }

    /**
     * Checks if a file or folder exists.
     * @param path The path of the file including its extension, or the path of the folder.
     * @return Whether it exists or not.
     */
    public static function exists(path:String):Bool
    {
        return findPaths(path).length > 0;
    }

    /**
     * Checks if a file or folder exists.
     * @param path The path of the file including its extension, or the path of the folder.
     * @return Whether it exists or not.
     */
    public static function check(path:String):Bool
    {
        if (exists(path))
            return true;

        trace('[assets/$path] File is not found!', "warning");
        return false;
    }

    /**
     * Turns an asset's path into its full path.
     * @param path The path of the file or folder.
     * @return The full path inside the mod or the base assets.
     */
    public static function resolve(path:String):String
    {
        return findPaths(path)[0] ?? 'assets/$path';
    }

    /**
     * Finds the first file that exists. Files in the current mod always come first.
     * @param paths The paths of the files with their extensions.
     * @return The path of the file that was found.
     */
    public static function findFile(paths:Array<String>):String
    {
        var found:Array<String> = paths.filter(exists);
        var modFiles:Array<String> = found.filter((path) -> resolve(path).startsWith(folders[0]));

        return modFiles[0] ?? found[0];
    }

    /**
     * Gets the full path a file should be saved in and creates its folder if it's missing.
     * @param path The path of the file.
     * @return The full path inside the current mod or base assets.
     */
    public static function savePath(path:String):String
    {
        var file:String = hasRoot(path) ? path : folders[0] + path;

        FileSystem.createDirectory(Path.directory(file));
        return file;
    }

    /**
     * Checks if a file is also in the base assets while a mod is loaded.
     * @param path The path of the file.
     * @return Whether the base assets have it or not. Always false if a mod is not enabled.
     */
    public static function isBase(path:String):Bool
    {
        return folders.length > 1 && FileSystem.exists('assets/$path');
    }

    /**
     * Gets the last time a file has been changed.
     * @param path The path of the file with its extension.
     * @return The time in milliseconds.
     */
    public static function modified(path:String):Float
    {
        return FileSystem.stat(resolve(path)).mtime.getTime();
    }

    /**
     * Renames or moves a file or folder.
     * @param path The current path.
     * @param newPath The new path.
     */
    public static function rename(path:String, newPath:String):Void
    {
        FileSystem.rename(savePath(path), savePath(newPath));
    }

    /**
     * Creates a folder.
     * @param path The path of the new folder.
     */
    public static function createDirectory(path:String):Void
    {
        FileSystem.createDirectory(savePath(path));
    }

    /**
     * Copies a file or an entire folder.
     * @param source The full path of the file or folder that gets copied.
     * @param path The path the copy gets saved in.
     */
    public static function copy(source:String, path:String):Void
    {
        if (!FileSystem.exists(source))
            return;

        if (FileSystem.isDirectory(source))
        {
            for (file in FileSystem.readDirectory(source))
                copy('$source/$file', '$path/$file');

            return;
        }

        File.copy(source, savePath(path));
    }

    /**
     * Permanently deletes a file, or a folder..
     * @param path The full path of the file or folder.
     */
    public static function delete(path:String):Void
    {
        if (FileSystem.isDirectory(path))
        {
            for (file in FileSystem.readDirectory(path))
                delete('$path/$file');

            FileSystem.deleteDirectory(path);
            return;
        }

        FileSystem.deleteFile(path);
    }

    /**
     * Gets everything inside a folder.
     * @param path The path of the folder.
     * @return The names of the files and folders in alphabetical order.
     */
    public static function readDirectory(path:String):Array<String>
    {
        var names:Array<String> = [];

        for (folder in findPaths(path))
        {
            if (!FileSystem.isDirectory(folder))
                continue;

            for (name in FileSystem.readDirectory(folder))
            {
                if (!names.contains(name))
                    names.push(name);
            }
        }

        names.sort(Reflect.compare);
        return names;
    }

    /**
     * Recursively reads a folder.
     * @param path The path of the folder.
     * @return The path of each file, starting from the folder.
     */
    public static function readDirectoryRecursive(path:String):Array<String>
    {
        var files:Array<String> = [];

        for (name in readDirectory(path))
        {
            if (!FileSystem.isDirectory(resolve('$path/$name')))
            {
                files.push(name);
                continue;
            }

            for (file in readDirectoryRecursive('$path/$name'))
                files.push('$name/$file');
        }

        return files;
    }

    /**
     * Gets a graphic and loads it if it isn't cached yet.
     * @param path The path of the image without the extension.
     * @return The image. Or a coconut if it doesn't exist.
     */
    public static function getGraphic(path:String):FlxGraphic
    {
        used.set(path, true);
        return textures.get(path);
    }

    /**
     * Adds a graphic that's already loaded to the cache and replaces the old one if there is any.
     * @param path The path the image gets cached under.
     * @param image The image itself.
     * @return The cached image.
     */
    public static function addGraphic(path:String, image:Image):FlxGraphic
    {
        used.set(path, true);
        return textures.add(path, image);
    }

    /**
     * Gets an graphic that's drawn with code instead of loaded from a file.
     * @param path The name the image gets cached under.
     * @param draw The function that draws the image. Only called if the image isn't cached yet.
     * @return The cached image.
     */
    public static function createGraphic(path:String, draw:Void->BitmapData):FlxGraphic
    {
        used.set(path, true);
        return textures.create(path, draw);
    }

    /**
     * Releases a graphic from the cache. It gets cleared as soon as nothing uses it anymore.
     * @param graphic The image the sprite was using.
     */
    public static function releaseGraphic(graphic:FlxGraphic):Void
    {
        textures.release(graphic);
        atlases.releaseGraphic(graphic);
    }

    /**
     * Gets the frames of a spritesheet and loads it if it isn't cached yet.
     * @param path The path of the spritesheet without the extension.
     * @param extension The extension of its data file. "xml" for Sparrow sheets and "json" for Aseprite sheets.
     * @return The frames themselves. Or the entire image if the sheet can't be loaded.
     */
    public static function getSheet(path:String, extension:String):FlxFramesCollection
    {
        used.set(path, true);
        return textures.getSheet(path, extension);
    }

    /**
     * Gets an Animate atlas and loads it if it isn't cached yet.
     * @param path The path of the atlas' folder.
     * @return The atlas itself.
     */
    public static function getAtlas(path:String):FlxAnimateFrames
    {
        return atlases.get(path);
    }

    /**
     * Gets a font and loads it if it isn't cached yet.
     * @param path The path of the font file without the extension, or the path of the bitmap font's folder.
     * @param size The size of the font. Bitmap fonts don't read this argument.
     * @return The font itself.
     */
    public static function getFont(path:String, size:Int):FlxBitmapFont
    {
        return fonts.get(path, size);
    }

    /**
     * Adds every letter of a text the font doesn't have yet. Does nothing for bitmap fonts.
     * @param font The font that needs the letters.
     * @param text The text with the letters.
     */
    public static function fillFont(font:FlxBitmapFont, text:String):Void
    {
        fonts.fill(font, text);
    }

    /**
     * Releases a font from the cache. It gets cleared once nothing uses it anymore.
     * @param font The font that was being used.
     */
    public static function releaseFont(font:FlxBitmapFont):Void
    {
        fonts.release(font);
    }

    /**
     * Reads a text file. They don't get cached.
     * @param path The path of the file with its extension.
     * @return Everything written in the file.
     */
    public static function getText(path:String):String
    {
        return File.getContent(resolve(path)).replace("\u{FEFF}", "");
    }

    /**
     * Gets a sound and loads it if it isn't cached yet. Sounds longer than 10 seconds get streamed automatically.
     * @param path The path of the sound without the extension.
     * @return The sound itself. Or the fallback sound if it doesn't exist.
     */
    public static function getSound(path:String):AudioBuffer
    {
        used.set(path, true);
        return audios.get(path);
    }

    /**
     * Gets only a part of a sound. They don't get cached.
     * @param path The path of the sound without the extension.
     * @param start The time the part starts at in milliseconds.
     * @param end The time the part ends at in milliseconds. Goes until the end of the sound by default.
     * @return The part of the sound. Or the fallback sound if it doesn't exist.
     */
    public static function getPartialSound(path:String, start:Float, ?end:Float):AudioBuffer
    {
        return audios.getPartial(path, start, end);
    }

    /**
     * Gets a shader and compiles it if it isn't cached yet.
     * @param path The path of the shader without the extension.
     * @return The shader itself.
     */
    public static function getShader(path:String):FlxShader
    {
        return shaders.get(path);
    }

    /**
     * Gets a video from the cache.
     * @param path The path of the video without the extension.
     * @return The video itself.
     */
    public static function getVideo(path:String):FlxInternalVideo
    {
        return videos.get(path);
    }

    /**
     * Preloads multiple images, sounds, shaders and videos at once.
     * @param paths The paths of the files without the extension. Preloading a folder is also supported!
     */
    public static function preload(paths:Array<String>):Void
    {
        var files:Array<String> = paths.copy();

        for (path in paths)
        {
            var folder:String = Path.removeTrailingSlashes(path);

            for (file in readDirectoryRecursive(folder))
            {
                var entry:String = Path.withoutExtension('$folder/$file');

                if (!files.contains(entry))
                    files.push(entry);
            }
        }

        for (file in files)
        {
            if (!used.exists(file))
                used.set(file, false);
        }

        textures.preload(files);
        audios.preload(files);
        shaders.preload(files);
        videos.preload(files);
    }

    /**
     * Clears every asset the current state isn't using anymore.
     */
    public static function clearUnused():Void
    {
        for (component in components)
            component.clearUnused();
    }

    /**
     * Clears every cached asset, even the ones that are still being used.
     */
    public static function clear():Void
    {
        for (component in components)
            component.clear();
    }
}
