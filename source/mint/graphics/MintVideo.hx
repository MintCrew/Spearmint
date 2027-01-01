package mint.graphics;

import haxe.Int64;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;

import hxvlc.flixel.FlxInternalVideo;

import backend.caching.Cache;

import backend.native.VLC;

/**
 * A simple video class.
 */
class MintVideo extends MintSprite
{
    /**
     * The volume of the video.
     */
    public var volume(default, set):Float = 1;

    function set_volume(value:Float):Float
    {
        var changed:Bool = volume != value;

        volume = value;

        if (video != null)
            applyVolume();

        if (changed && onVolumeChange != null)
            onVolumeChange(volume);

        return volume;
    }

    /**
     * The current time of the video in milliseconds.
     */
    public var time(default, set):Float = 0;

    function set_time(value:Float):Float
    {
        time = value;

        if (video != null)
            video.time = Int64.fromFloat(time);

        return time;
    }

    /**
     * The length of the video in milliseconds.
     */
    public var length(default, null):Float = 0;

    /**
     * Whether the video is currently playing or not.
     */
    public var playing(default, null):Bool = false;

    /**
     * Function that gets called when the volume changes.
     */
    public var onVolumeChange:Float->Void;

    /**
     * Function that gets called when the video finishes.
     */
    public var onFinish:Void->Void;

    /**
     * The video that gets played.
     */
    var video:FlxInternalVideo;

    /**
     * Whether the video has been played yet or not.
     */
    var started:Bool = false;

    /**
     * Loads a video.
     * @param path The path of the video without the extension.
     * @param folder The folder the video is in.
     * @return The video itself.
     */
    override function load(path:String, ?folder:String = "videos"):MintVideo
    {
        unload();
        video = Cache.getVideo('$folder/$path');

        if (video == null)
            return this;

        changeFrames('$folder/$path', FlxGraphic.fromBitmapData(video.bitmapData, false, null, false).imageFrame);
        applyVolume();

        length = Int64.toInt(video.length);

        video.onTimeChanged.add(syncTime);
        video.onEndReached.add(finish);

        FlxG.signals.focusGained.add(resumeVideo);

        video.visible = false;
        FlxG.game.addChild(video);

        return this;
    }

    /**
     * Plays the video.
     * @return The video itself.
     */
    public function play():MintVideo
    {
        playing = true;

        if (video == null)
            finish();
        else
        {
            started = true;
            video.play();
        }

        return this;
    }

    /**
     * Pauses the video.
     * @return The video itself.
     */
    public function pause():MintVideo
    {
        playing = false;
        video?.pause();

        return this;
    }

    /**
     * Resumes the video once the game isn't frozen anymore.
     */
    function resumeVideo():Void
    {
        if (playing)
            video.resume();
    }

    /**
     * Stops the video and calls the finish callback.
     */
    function finish():Void
    {
        playing = false;

        if (video != null)
            VLC.stop(video);

        if (onFinish != null)
            onFinish();
    }

    /**
     * Syncs the time with the video.
     * @param value The current time of the video in milliseconds.
     */
    function syncTime(value:Int64):Void
    {
        @:bypassAccessor
        {
            time = Int64.toInt(value);
        }
    }

    /**
     * Applies the proper volume to the video.
     */
    function applyVolume():Void
    {
        video.volumeAdjust = volume;
        video.volume = FlxG.sound.muted ? 0 : FlxG.sound.volume * volume;
    }

    /**
     * Unloads the current video file.
     */
    function unload():Void
    {
        playing = false;
        started = false;

        if (video == null)
            return;

        FlxG.game.removeChild(video);

        video.onTimeChanged.remove(syncTime);
        video.onEndReached.remove(finish);

        FlxG.signals.focusGained.remove(resumeVideo);

        VLC.close(video);

        video = null;

        time = 0;
        length = 0;
    }

    /**
     * Updates the video and its time.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (!playing)
            return;

        @:bypassAccessor
        {
            time += elapsed * 1000;
        }
    }

    /**
     * Draws the video once it has started playing.
     */
    override function draw():Void
    {
        if (started)
            super.draw();
    }

    /**
     * Destroys the video and unloads its file.
     */
    override function destroy():Void
    {
        unload();
        super.destroy();
    }
}
