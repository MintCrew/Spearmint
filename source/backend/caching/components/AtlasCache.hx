package backend.caching.components;

import animate.FlxAnimateFrames;
import animate.internal.FilterRenderer;

import flixel.graphics.FlxGraphic;

import haxe.io.Path;

import backend.caching.Cache;
import backend.caching.CacheComponent;

/**
 * The cache component for Animate atlases.
 */
class AtlasCache extends CacheComponent<FlxAnimateFrames>
{
    /**
     * Gets an Animate atlas and loads it if it isn't already cached.
     * @param path The path of the atlas' folder.
     * @return The atlas itself.
     */
    public function get(path:String):FlxAnimateFrames
    {
        if (!Cache.check('$path/Animation.json'))
            return null;

        var maps:Array<String> = [];
        var time:Float = 0;

        for (file in Cache.readDirectory(path))
        {
            time += Cache.modified('$path/$file');

            if (file.startsWith("spritemap") && Path.extension(file) == "json")
                maps.push('$path/${Path.withoutExtension(file)}');
        }

        var folder:String = Path.directory(Cache.resolve('${maps[0]}.json'));
        maps = maps.filter((map) -> Cache.resolve('$map.json').startsWith(folder));

        for (map in maps)
            Cache.used.set(map, true);

        if (needsLoading(path, time))
        {
            if (assets.exists(path))
                remove(path);

            var pages:Array<SpritemapInput> = [];

            for (map in maps)
                pages.push({source: Cache.getGraphic(map), json: Cache.getText('$map.json')});

            var atlas:FlxAnimateFrames = FlxAnimateFrames.fromAnimate(Cache.getText('$path/Animation.json'), pages, null, path);

            atlas.parent.persist = true;

            assets.set(path, atlas);
            times.set(path, time);
        }

        Cache.used.set(path, true);

        return useAsset(path);
    }

    /**
     * Releases an atlas from the cache by its graphic. It gets cleared as soon as nothing uses it anymore.
     * @param graphic The graphic of the atlas that was being used.
     */
    public function releaseGraphic(graphic:FlxGraphic):Void
    {
        for (path => atlas in assets)
        {
            if (atlas.parent == graphic)
            {
                removeUser(path);
                return;
            }
        }
    }

    /**
     * Destroys an atlas and releases every graphic it was using.
     * @param atlas The atlas that gets destroyed.
     */
    override function dispose(atlas:FlxAnimateFrames):Void
    {
        @:privateAccess
        {
            for (graphic in atlas.usedGraphics.copy())
            {
                graphic.getFramesCollections(ATLAS).resize(0);
                Cache.releaseGraphic(graphic);
            }
        }

        atlas.destroy();

        // probably make this a PR lol
        FilterRenderer.matrixPool.clear();
    }
}
