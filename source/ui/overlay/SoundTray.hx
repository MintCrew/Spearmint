package ui.overlay;

import flixel.FlxG;

import flixel.math.FlxMath;

import flixel.system.FlxAssets.FlxSoundAsset;
import flixel.system.ui.FlxSoundTray;

import openfl.display.Bitmap;

import backend.Configs;

import backend.caching.Cache;

import backend.utils.MathUtil;

import mint.audio.MintSound;

/**
 * The base sound tray.
 *
 * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/ui/options/FunkinSoundTray.hx
 */
class SoundTray extends FlxSoundTray
{
    /**
     * How many bars the volume goes up or down by.
     */
    public static var volumeIncrement:Int = 1;

    /**
     * Sets up the images, the sounds and the saved volume.
     */
    public function new()
    {
        super();
        removeChildren();

        addImage("box", 0, 0);
        addImage("bars/bar10", 30, 17).alpha = 0.4;

        _bars = [for (i in 1...11) addImage('bars/bar$i', 30, 17)];

        loadImages();
        FlxG.signals.preStateCreate.add((_) -> loadImages());

        volumeUpSound = "sounds/tray/up";
        volumeDownSound = "sounds/tray/down";

        y = -height - 10;
        alpha = 0;

        FlxG.sound.muted = Configs.get("muted");
        FlxG.sound.volume = Configs.get("volume");
    }

    /**
     * Changes the volume and shows the sound tray.
     * @param amount The amount the volume changes by. Gets multiplied by the volume increment.
     */
    public static function changeVolume(amount:Float):Void
    {
        FlxG.sound.muted = false;
        FlxG.sound.volume = FlxMath.roundDecimal(FlxG.sound.volume + amount * volumeIncrement, 1);

        FlxG.sound.showSoundTray(amount > 0);
    }

    /**
     * Adds an image to the sound tray.
     * @param name The name of the image.
     * @param x The X position of the image.
     * @param y The Y position of the image.
     * @return The image itself.
     */
    function addImage(name:String, x:Float, y:Float):Bitmap
    {
        var image:Bitmap = new Bitmap();

        image.name = name;
        image.x = x;
        image.y = y;

        addChild(image);

        return image;
    }

    /**
     * Loads every image of the sound tray.
     */
    function loadImages():Void
    {
        for (i in 0...numChildren)
        {
            var image:Bitmap = cast getChildAt(i);
            image.bitmapData = Cache.getGraphic('images/tray/${image.name}').bitmap;
            image.smoothing = true;
        }
    }

    /**
     * Shows the sound tray and saves the volume.
     * @param volume The volume that the bars should show.
     * @param sound The sound that gets played.
     * @param duration How long the sound tray stays on the screen in seconds.
     * @param label Not used.
     */
    override function showAnim(volume:Float, ?sound:FlxSoundAsset, duration:Float = 1, label:String = ""):Void
    {
        if (sound != null)
            MintSound.playOnce(volume == 1 ? "sounds/tray/max" : sound);

        for (i in 0..._bars.length)
            _bars[i].visible = i < Math.round(volume * 10);

        _timer = duration;
        active = true;

        Configs.set("volume", FlxG.sound.volume);
        Configs.set("muted", FlxG.sound.muted);

        Configs.save();
    }

    /**
     * Handles the sound tray's lerps.
     * @param ms The time since the last frame in milliseconds.
     */
    override function update(ms:Float):Void
    {
        var elapsed:Float = ms / 1000;

        _timer -= elapsed;
        screenCenter();

        var shown:Bool = _timer > 0;

        y = MathUtil.smoothLerpPrecision(y, shown ? 20 : -height - 10, elapsed, 0.35);
        alpha = MathUtil.smoothLerpPrecision(alpha, shown ? 1 : 0, elapsed, 0.35);

        visible = alpha > 0.01;
        active = shown || visible;
    }

    /**
     * Scales the sound tray with the window and centers it horizontally.
     */
    override function screenCenter():Void
    {
        scaleX = 0.6 * FlxG.scaleMode.scale.y;
        scaleY = scaleX;

        x = Math.round((FlxG.stage.stageWidth - width) / 2 - FlxG.game.x);
    }
}
