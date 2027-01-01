package mint.audio;

import flixel.FlxG;
import flixel.math.FlxMath;

import lime.media.AudioBuffer;
import lime.media.AudioFilter;
import lime.media.AudioManager;
import lime.media.AudioSource;

import lime.media.miniaudio.MANode;
import lime.media.miniaudio.MASoundConfig;
import lime.media.miniaudio.MASoundGroup;

import backend.caching.Cache;

/**
 * A sound class with effects support.
 */
class MintSound
{
    /**
     * The volume of the sound.
     */
    public var volume(default, set):Float = 1;

    function set_volume(value:Float):Float
    {
        var changed:Bool = volume != value;

        volume = value;
        source.gain = volume;

        if (changed && onVolumeChange != null)
            onVolumeChange(volume);

        return volume;
    }

    /**
     * The pitch of the sound.
     */
    public var pitch(default, set):Float = 1;

    function set_pitch(value:Float):Float
    {
        pitch = value;
        source.pitch = pitch;

        return pitch;
    }

    /**
     * Whether the sound should loop or not.
     */
    public var looped(default, set):Bool = false;

    function set_looped(value:Bool):Bool
    {
        looped = value;
        source.loop = looped;

        return looped;
    }

    /**
     * Whether the sound is currently playing or not.
     */
    public var playing(get, never):Bool;

    function get_playing():Bool
    {
        return source.playing;
    }

    /**
     * Whether the sound has finished or not.
     */
    public var finished(get, never):Bool;

    function get_finished():Bool
    {
        return active && !playing;
    }

    /**
     * The current time of the sound in milliseconds.
     */
    public var time(get, set):Float;

    function get_time():Float
    {
        if (!playing)
            return source.currentTime;

        return source.currentTime - AudioManager.engine.get_latency() * pitch;
    }

    function set_time(value:Float):Float
    {
        source.currentTime = FlxMath.bound(value, 0, length);
        return value;
    }

    /**
     * The length of the sound in milliseconds.
     */
    public var length(default, null):Float = 0;

    /**
     * The path of the sound.
     */
    public var path(default, null):String = "";

    /**
     * Whether the sound should still keep playing after switching states or not.
     */
    public var persist:Bool = false;

    /**
     * Function that gets called every frame while the sound is active.
     */
    public var onUpdate:Float->Void;

    /**
     * Function that gets called when the volume changes.
     */
    public var onVolumeChange:Float->Void;

    /**
     * Function that gets called when the sound finishes.
     */
    public var onFinish:Void->Void;

    /**
     * Every sound that currently exists.
     */
    public static var sounds:Array<MintSound> = [];

    /**
     * The group that every sound plays through. Controls the master volume.
     */
    static var mixer:MASoundGroup;

    /**
     * The source that plays the sound.
     */
    var source:AudioSource = new AudioSource();

    /**
     * Every effect of the sound.
     */
    var effects:Array<AudioFilter> = [];

    /**
     * The volume the fade starts at.
     */
    var fadeFrom:Float = 0;

    /**
     * The volume the fade ends at.
     */
    var fadeTo:Float = 0;

    /**
     * How long the sound has been fading in seconds.
     */
    var fadeElapsed:Float = 0;

    /**
     * How long the fade takes in seconds.
     */
    var fadeTime:Float = 0;

    /**
     * The function that gets called when the fade finishes.
     */
    var onComplete:Void->Void;

    /**
     * Whether the sound has been played and isn't paused.
     */
    var active:Bool = false;

    /**
     * Whether the sound is currently fading or not.
     */
    var fading:Bool = false;

    /**
     * Whether the sound was finished in the last frame or not.
     */
    var ended:Bool = false;

    /**
     * Sets up the mixer if there isn't one yet and adds the sound to the list.
     */
    public function new()
    {
        if (mixer == null)
        {
            mixer = MASoundGroup.init(AudioManager.engine, MASoundConfig.init());
            mixer.set_volume(FlxG.sound.muted ? 0 : FlxG.sound.volume);

            FlxG.sound.onVolumeChange.add((value) -> mixer.set_volume(value));
        }

        sounds.push(this);
    }

    /**
     * Loads a sound.
     * @param path The path of the sound without the extension.
     * @param folder The folder the sound is in.
     * @return The sound itself.
     */
    public function loadSound(path:String, ?folder:String = "audios"):MintSound
    {
        loadBuffer('$folder/$path', Cache.getSound('$folder/$path'));

        return this;
    }

    /**
     * Loads a partial part of a sound.
     * @param path The path to the sound file
     * @param folder The folder the sound is in.
     * @param start The start time of the sound file in milliseconds
     * @param end The end time of the sound file in milliseconds
     * @param volume Volume to start at
     * @param looped Whether the sound file should loop
     * @param autoDestroy Whether the sound file should be destroyed after it finishes playing
     * @param autoPlay Whether the sound file should play immediately
     * @param onComplete Callback when the sound finishes playing
     * @return A MintSound object
     *
     * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/audio/FunkinSound.hx
     */
    public static function loadPartialSound(path:String, ?folder:String = "audios", start:Float = 0, ?end:Float, volume:Float = 1, looped:Bool = false, autoDestroy:Bool = false, autoPlay:Bool = false, ?onComplete:Void->Void):MintSound
    {
        var sound:MintSound = new MintSound();

        sound.loadBuffer('$folder/$path', Cache.getPartialSound('$folder/$path', start, end));

        sound.volume = volume;
        sound.looped = looped;

        sound.onFinish = () ->
        {
            if (autoDestroy)
                sound.destroy();

            if (onComplete != null)
                onComplete();
        };

        if (autoPlay)
            sound.play();

        return sound;
    }

    /**
     * Plays the sound.
     * @return The sound itself.
     */
    public function play():MintSound
    {
        playGroup([this]);

        return this;
    }

    /**
     * Pauses the sound.
     * @return The sound itself.
     */
    public function pause():MintSound
    {
        pauseGroup([this]);

        return this;
    }

    /**
     * Stops the sound and resets the time.
     * @return The sound itself.
     */
    public function stop():MintSound
    {
        pause();
        time = 0;

        return this;
    }

    /**
     * Fades the volume of the sound.
     * @param from The volume to start at.
     * @param to The volume to end at.
     * @param time How long the fade takes in seconds.
     * @param onComplete The function that gets called when the fade finishes.
     * @return The sound itself.
     */
    public function fade(from:Float, to:Float, time:Float, ?onComplete:Void->Void):MintSound
    {
        volume = from;

        fadeFrom = from;
        fadeTo = to;

        fadeElapsed = 0;
        fadeTime = time;

        this.onComplete = onComplete;
        fading = true;

        return this;
    }

    /**
     * Adds an effect to the sound.
     * @param effect The effect that gets added.
     * @return The sound itself.
     */
    public function addEffect(effect:AudioFilter):MintSound
    {
        effects.remove(effect);
        effects.unshift(effect);

        connectEffects();

        return this;
    }

    /**
     * Removes an effect from the sound and destroys it.
     * @param effect The effect that gets removed.
     * @return The sound itself.
     */
    public function removeEffect(effect:AudioFilter):MintSound
    {
        if (effects.remove(effect))
        {
            connectEffects();
            effect.dispose();
        }

        return this;
    }

    /**
     * Removes every effect from the sound and destroys them.
     * @return The sound itself.
     */
    public function removeEffects():MintSound
    {
        for (effect in effects.copy())
            removeEffect(effect);

        return this;
    }

    /**
     * Destroys the sound and its effects.
     */
    public function destroy():Void
    {
        unload();
        removeEffects();

        sounds.remove(this);
    }

    /**
     * Updates the fade and callbacks.
     * @param elapsed The time since the last frame in seconds.
     */
    public function update(elapsed:Float):Void
    {
        if (!active)
            return;

        var wasFading:Bool = fading;
        var wasEnded:Bool = ended;

        if (fading)
        {
            fadeElapsed += elapsed;

            var progress:Float = Math.min(fadeElapsed / fadeTime, 1);

            fading = progress < 1;
            volume = fading ? FlxMath.lerp(fadeFrom, fadeTo, progress) : fadeTo;
        }

        ended = finished;

        if (onUpdate != null)
            onUpdate(elapsed);

        if (wasFading && !fading && onComplete != null)
            onComplete();

        if (ended && !wasEnded && onFinish != null)
            onFinish();
    }

    /**
     * Plays a sound once and destroys it after it's done.
     * @param path The path of the sound without the extension.
     * @param volume The volume of the sound.
     * @param pitch The pitch of the sound.
     * @param onComplete The function that gets called when the sound finishes.
     * @param folder The folder the sound is in.
     * @return The sound itself.
     */
    public static function playOnce(path:String, volume:Float = 1, pitch:Float = 1, ?onComplete:Void->Void, ?folder:String = "audios"):MintSound
    {
        var sound:MintSound = new MintSound().loadSound(path, folder);

        sound.volume = volume;
        sound.pitch = pitch;

        sound.onFinish = () ->
        {
            sound.destroy();

            if (onComplete != null)
                onComplete();
        };

        return sound.play();
    }

    /**
     * Gets a persistent sound by its path.
     * @param path The path of the sound without the extension.
     * @param folder The folder the sound is in.
     * @return The sound itself.
     */
    public static function getPersist(path:String, ?folder:String = "audios"):MintSound
    {
        for (sound in sounds)
        {
            if (sound.persist && sound.path == '$folder/$path')
                return sound;
        }

        return null;
    }

    /**
     * Plays multiple sounds at the exact same time.
     * @param sounds The sounds that get played.
     */
    public static function playGroup(sounds:Array<MintSound>):Void
    {
        if (sounds.length == 0)
            return;

        mixer.detach_output_bus(0);

        for (sound in sounds)
        {
            sound.active = true;
            sound.source.play();
        }

        mixer.attach_output_bus(0, AudioManager.engine.get_endpoint(), 0);
    }

    /**
     * Pauses multiple sounds at the exact same time.
     * @param sounds The sounds that get paused.
     */
    public static function pauseGroup(sounds:Array<MintSound>):Void
    {
        if (sounds.length == 0)
            return;

        mixer.detach_output_bus(0);

        for(sound in sounds)
        {
            sound.active = false;
            sound.source.pause();
        }

        mixer.attach_output_bus(0, AudioManager.engine.get_endpoint(), 0);
    }

    /**
     * Unloads the current sound file and sets up a new one.
     * @param path The path of the new sound.
     * @param buffer The data of the new sound.
     */
    function loadBuffer(path:String, buffer:AudioBuffer):Void
    {
        unload();

        this.path = path;
        source = new AudioSource(buffer);

        connectEffects();

        source.gain = volume;
        source.pitch = pitch;
        source.loop = looped;

        length = source.length;
        active = false;
    }

    /**
     * Connects the sound to its effects and the mixer.
     */
    function connectEffects():Void
    {
        var output:MANode = mixer;

        for (effect in effects)
        {
            if (effect.inputNode == null)
                continue;

            effect.outputNode.attach_output_bus(0, output, 0);
            output = effect.inputNode;
        }

        @:privateAccess
        {
            source.__backend.handle.attach_output_bus(0, output, 0);
        }
    }

    /**
     * Unloads the current sound file.
     */
    function unload():Void
    {
        source.dispose();

        if (source.buffer != null && source.buffer.data == null)
            source.buffer.dispose();
    }
}
