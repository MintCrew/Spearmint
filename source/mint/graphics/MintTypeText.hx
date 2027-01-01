package mint.graphics;

import flixel.math.FlxMath;

import mint.audio.MintSound;

import mint.graphics.MintText.MintLetter;

import mint.motion.MintTween;

/**
 * A type text class.
 */
class MintTypeText extends MintText
{
    /**
     * The progress of the type animation from 0 to 1.
     */
    public var progress(default, set):Float = 0;

    function set_progress(value:Float):Float
    {
        var before:Int = countShown();

        progress = FlxMath.bound(value, 0, 1);

        var now:Int = countShown();

        for(i in now...before)
            letters[i].alpha = 0;

        for (i in before...now)
        {
            letters[i].alpha = 1;

            if (onLetterPop != null)
                onLetterPop(letters[i]);
        }

        if (now > before && sound != null)
        {
            sound.time = 0;
            sound.play();
        }

        return progress;
    }

    /**
     * The sound that plays when a letter gets typed.
     */
    public var sound:MintSound;

    /**
     * Function that gets called when a letter gets typed.
     */
    public var onLetterPop:MintLetter->Void;

    /**
     * Function that gets called when the text changes.
     */
    public var onReset:Void->Void;

    /**
     * The tween that types the text.
     */
    var tween:MintTween;

    /**
     * Loads a font.
     * @param name The name of the font file without the extension, or the name of the bitmap font's folder.
     * @return The text itself.
     */
    override function loadFont(name:String):MintTypeText
    {
        super.loadFont(name);
        return this;
    }

    /**
     * Changes the text.
     * @param text The new text.
     * @return The text itself.
     */
    public function set(text:String):MintTypeText
    {
        this.text = text;
        return this;
    }

    /**
     * Starts typing the text.
     * @param interval The time between every letter in seconds.
     * @return The text itself.
     */
    public function start(interval:Float):MintTypeText
    {
        stop();
        tween = MintTween.run(this, {progress: 1}, (1 - progress) * letters.length * interval);
        return this;
    }

    /**
     * Skips the typing and shows the whole text.
     */
    public function skip():Void
    {
        stop();
        progress = 1;
    }

    /**
     * Stops the typing.
     */
    public function stop():Void
    {
        tween?.cancel();
    }

    /**
     * Pauses the typing.
     */
    public function pause():Void
    {
        if (tween != null)
            tween.active = false;
    }

    /**
     * Resumes the typing.
     */
    public function resume():Void
    {
        if (tween != null)
            tween.active = true;
    }

    /**
     * Counts how many letters are typed.
     * @return The number of typed letters.
     */
    function countShown():Int
    {
        return Std.int(progress * letters.length);
    }

    /**
     * Changes the text and resets the typing.
     * @param value The new text.
     * @return The new text.
     */
    override function set_text(value:String):String
    {
        stop();
        progress = 0;

        super.set_text(value);

        if (onReset != null)
            onReset();

        return text;
    }

    /**
     * Places every letter and hides the ones that aren't typed yet.
     */
    override function placeLetters():Void
    {
        super.placeLetters();

        for (i in countShown()...letters.length)
            letters[i].alpha = 0;
    }
}
