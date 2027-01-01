package backend.caching.components;

import haxe.Int64;

import haxe.io.Bytes;

import sys.io.File;

import lime.media.AudioBuffer;
import lime.media.AudioManager;

import lime.media.miniaudio.MASound;
import lime.media.miniaudio.MASoundConfig;

import backend.caching.Cache;
import backend.caching.CacheComponent;

/**
 * The data of a cached sound.
 */
typedef SoundData =
{
    /**
     * The bytes of the sound's file. Only used for streamed audio.
     */
    var ?bytes:Bytes;

    /**
     * The fully decoded sound. Only used for short audios under 10 seconds.
     */
    var ?buffer:AudioBuffer;
}

/**
 * The cache component for audios.
 */
class AudioCache extends CacheComponent<SoundData>
{
    /**
     * Gets a sound and loads it if it isn't already cached. Sounds longer than 10 seconds get streamed by default.
     * @param path The path of the sound without the extension.
     * @return The sound itself.
     */
    public function get(path:String):AudioBuffer
    {
        var file:String = '$path.ogg';

        if (!Cache.check(file))
            return get("audios/fallback");

        var time:Float = Cache.modified(file);

        if (times.get(path) != time)
        {
            times.set(path, time);
            assets.set(path, decode(file));
        }

        var sound:SoundData = assets.get(path);

        // streamed sounds cant use the same buffer
        return sound.buffer ?? AudioBuffer.fromBytes(sound.bytes, true);
    }

    /**
     * Opens only a part of a sound. Gets streamed straight from the file and never gets cached.
     * @param path The path of the sound without the extension.
     * @param start The time the part starts at in milliseconds.
     * @param end The time the part ends at in milliseconds. Goes until the end of the sound by default.
     * @return The part of the sound.
     */
    public function getPartial(path:String, start:Float, ?end:Float):AudioBuffer
    {
        var file:String = '$path.ogg';

        if (!Cache.check(file))
            return get("audios/fallback");

        var sound:AudioBuffer = AudioBuffer.fromFile(Cache.resolve(file), true);
        var config:MASoundConfig = MASoundConfig.init();

        config.rangeBegInPCMFrames = frameAt(sound, start);

        if (end != null)
            config.rangeEndInPCMFrames = frameAt(sound, end);

        @:privateAccess
        {
            config.pDataSource = sound.__srcMADecoder;
        }

        MASound.init(AudioManager.engine, config).uninit();

        return sound;
    }

    /**
     * Gets the frame of a sound at a specific time.
     * @param sound The sound itself.
     * @param time The time in milliseconds.
     * @return The frame at that time. Or the last one if the sound is shorter.
     */
    function frameAt(sound:AudioBuffer, time:Float):Int
    {
        return Std.int(Math.min(time / 1000 * sound.sampleRate, Int64.toInt(sound.frames)));
    }

    /**
     * Preloads multiple sounds at once.
     * @param paths The paths of the sounds without the extension.
     */
    public function preload(paths:Array<String>):Void
    {
        load(paths, "ogg", decode, assets.set);
    }

    /**
     * Loads a sound file.
     * @param file The path of the sound including its extension.
     * @return The data of the sound.
     */
    function decode(file:String):SoundData
    {
        var path:String = Cache.resolve(file);

        // check audio length without decoding the whole thing
        var stream:AudioBuffer = AudioBuffer.fromFile(path, true);
        var shouldBeStreamed:Bool = stream.frames > stream.sampleRate * 10;

        stream.dispose();

        return shouldBeStreamed ? {bytes: File.getBytes(path)} : {buffer: AudioBuffer.fromFile(path)};
    }
}
