package backend.caching.components;

import cpp.NativeArray;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxFramesCollection;

import lime.graphics.Image;

import openfl.display.BitmapData;
import openfl.display3D.Context3D;
import openfl.display3D.textures.TextureBase;

import backend.caching.Cache;
import backend.caching.CacheComponent;

/**
 * The cache component for textures.
 */
class TextureCache extends CacheComponent<FlxGraphic>
{
    /**
     * Gets a graphic and loads it if it isn't already cached.
     * @param path The path of the image without the extension.
     * @return The image.
     */
    public function get(path:String):FlxGraphic
    {
        var file:String = '$path.png';

        if (!Cache.check(file))
            return get("images/coconut");

        var time:Float = Cache.modified(file);

        if (times.get(path) != time)
        {
            times.set(path, time);
            uploadTexture(path, decode(file));
        }

        return useAsset(path);
    }

    /**
     * Gets the frames of a spritesheet and loads it if it isn't already cached.
     * @param path The path of the spritesheet without the extension.
     * @param extension The extension of its data file.
     * @return The frames themselves. Or the entire image if the sheet can't be loaded.
     */
    public function getSheet(path:String, extension:String):FlxFramesCollection
    {
        var graphic:FlxGraphic = get(path);
        var file:String = '$path.$extension';

        if (!assets.exists(path) || !Cache.check(file))
            return graphic.imageFrame;

        var time:Float = Cache.modified(file);

        if (times.get(file) != time)
            graphic.getFramesCollections(ATLAS).resize(0);

        times.set(file, time);

        if (graphic.atlasFrames == null)
        {
            if (extension == "xml")
                FlxAtlasFrames.fromSparrow(graphic, Cache.getText(file));
            else
                FlxAtlasFrames.fromAseprite(graphic, Cache.getText(file));
        }

        return graphic.atlasFrames;
    }

    /**
     * Adds a graphic that's already loaded to the cache and replaces the old one if there is any.
     * @param path The path the image gets cached in.
     * @param image The image itself.
     * @return The cached image.
     */
    public function add(path:String, image:Image):FlxGraphic
    {
        uploadTexture(path, image);
        users.set(path, 1);

        return assets.get(path);
    }

    /**
     * Gets a graphic that's drawn with code instead of loaded from a file.
     * @param path The name the image gets cached in.
     * @param draw The function that draws the image. Only called if the image isn't cached yet.
     * @return The cached image.
     */
    public function create(path:String, draw:Void->BitmapData):FlxGraphic
    {
        if (!assets.exists(path))
        {
            var image:Image = draw().image;

            image.format = RGBA32;
            uploadTexture(path, image);
        }

        return useAsset(path);
    }

    /**
     * Preloads multiple images at once.
     * @param paths The paths of the images without the extension.
     */
    public function preload(paths:Array<String>):Void
    {
        load(paths, "png", decode, uploadTexture);
    }

    /**
     * Loads an image file.
     * @param file The path of the image.
     * @return The image itself.
     */
    function decode(file:String):Image
    {
        var image:Image = Image.fromFile(Cache.resolve(file));
        image.premultiplied = true;
        return image;
    }

    /**
     * Uploads an image to the GPU.
     * @param path The path the image gets cached in.
     * @param image The image itself.
     */
    function uploadTexture(path:String, image:Image):Void
    {
        var context:Context3D = FlxG.stage.context3D;
        var graphic:FlxGraphic = assets.get(path);

        @:privateAccess
        {
            var texture:TextureBase = new TextureBase(context, RGBA);

            texture.__width = image.width;
            texture.__height = image.height;
            texture.__textureID = context.bgfx.createTexture2D(image.width, image.height, false, 1, RGBA8, 0, context.bgfx.copy(image.data));

            NativeArray.setSize(image.data.buffer.getData(), 0);

            var bitmap:BitmapData = BitmapData.fromTexture(texture, false);

            if (graphic == null)
            {
                graphic = FlxGraphic.fromBitmapData(bitmap, false, null, false);
                graphic.persist = true;
            }
            else
            {
                graphic.bitmap.dispose();
                graphic.bitmap = bitmap;

                graphic.imageFrame = null;
                graphic.getFramesCollections(TILES).resize(0);
                graphic.getFramesCollections(ATLAS).resize(0);
            }
        }

        assets.set(path, graphic);
    }

    /**
     * Destroys a graphic.
     * @param graphic The graphic that gets destroyed.
     */
    override function dispose(graphic:FlxGraphic):Void
    {
        graphic.destroy();
    }
}
