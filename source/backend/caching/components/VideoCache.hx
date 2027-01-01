package backend.caching.components;

import hxvlc.flixel.FlxInternalVideo;

import backend.caching.Cache;
import backend.caching.CacheComponent;

import backend.native.VLC;

import backend.utils.ThreadUtil;

/**
 * The cache component for videos.
 */
class VideoCache extends CacheComponent<FlxInternalVideo>
{
    /**
     * Gets a video and loads it if it isn't already cached.
     * @param path The path of the video without the extension.
     * @return The video itself.
     */
    public function get(path:String):FlxInternalVideo
    {
        if (!Cache.check('$path.mp4'))
            return null;

        if (isOutdated(path))
            ThreadUtil.wait([path], open);

        var video:FlxInternalVideo = assets.get(path);

        assets.remove(path);
        times.remove(path);

        return video;
    }

    /**
     * Preloads multiple videos at once.
     * @param paths The paths of the videos without the extension.
     */
    public function preload(paths:Array<String>):Void
    {
        var queue:Array<String> = paths.filter((path) -> Cache.exists('$path.mp4') && isOutdated(path));
        ThreadUtil.wait(queue, open);
    }

    /**
     * Checks if a video isn't cached yet or if its file has been updated.
     * @param path The path of the video without the extension.
     * @return Whether the video needs loading or not.
     */
    function isOutdated(path:String):Bool
    {
        return times.get(path) != Cache.modified('$path.mp4');
    }

    /**
     * Loads a video file.
     * @param path The path of the video without the extension.
     * @param done The function that gets called once the video is loaded.
     */
    function open(path:String, done:Void->Void):Void
    {
        var video:FlxInternalVideo = new FlxInternalVideo();
        dispose(assets.get(path));

        assets.set(path, video);
        times.set(path, Cache.modified('$path.mp4'));

        video.onVideoFormatSetup.add(() -> video.pause());
        video.onPaused.add(done, true);

        video.load(Cache.resolve('$path.mp4'));
        video.volume = 0;
        video.play();
    }

    /**
     * Destroys a video.
     * @param video The video that gets destroyed.
     */
    override function dispose(video:FlxInternalVideo):Void
    {
        if (video != null)
            VLC.close(video);
    }
}
