package mint.graphics;

import flixel.FlxG;

import flixel.graphics.frames.FlxFrame;

import flixel.math.FlxMath;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;

import flixel.text.FlxInputText;
import flixel.text.FlxInputTextManager;

import lime.system.Clipboard;

import openfl.events.KeyboardEvent;

import openfl.ui.Keyboard;

import backend.caching.Cache;

import mint.graphics.MintText.MintLetter;

/**
 * The blink data of a caret.
 */
typedef CaretBlink =
{
    /**
     * Whether the caret should blink or not.
     */
    var enabled:Bool;

    /**
     * The time between every blink in seconds.
     */
    var speed:Float;
}

/**
 * The caret of an input text.
 */
class MintCaret extends MintLetter
{
    /**
     * The character of the caret.
     */
    public var text:String = "|";

    /**
     * The blink data of the caret.
     */
    public var blink:CaretBlink = {enabled: true, speed: 0.5};
}

/**
 * An input text class.
 */
@:access(flixel.graphics.frames.FlxBitmapFont)
class MintInputText extends MintText implements IFlxInputText
{
    /**
     * Whether the text is focused or not.
     */
    public var focused(get, set):Bool;

    function get_focused():Bool
    {
        return FlxInputText.globalManager.focus == this;
    }

    function set_focused(value:Bool):Bool
    {
        if (focused != value)
            FlxInputText.globalManager.setFocus(value ? this : null);

        return value;
    }

    /**
     * The index of the letter the caret is in front of.
     */
    public var index(default, set):Int = 0;

    function set_index(value:Int):Int
    {
        index = Std.int(FlxMath.bound(value, 0, text.length));
        blinkTime = 0;

        return index;
    }

    /**
     * Whether the text can be edited or not.
     */
    public var editable:Bool = true;

    /**
     * The caret of the text.
     */
    public var caret(default, null):MintCaret;

    /**
     * How long the caret has been blinking in seconds.
     */
    var blinkTime:Float = 0;

    /**
     * Whether the text was updated this frame or not.
     */
    var updated:Bool = false;

    /**
     * Whether ENTER or ESCAPE is being pressed or not.
     */
    var leaving:Bool = false;

    /**
     * Sets up the position of the input text.
     * @param x The X position of the text.
     * @param y The Y position of the text.
     * @param fieldWidth The maximum width of a line.
     */
    public function new(x:Float = 0, y:Float = 0, fieldWidth:Float = 0)
    {
        super(x, y, fieldWidth);
        caret = new MintCaret(this);
    }

    /**
     * Loads a font.
     * @param name The name of the font file without the extension, or the name of the bitmap font's folder.
     * @return The text itself.
     */
    override function loadFont(name:String):MintInputText
    {
        super.loadFont(name);
        return this;
    }

    /**
     * Gets called when the text gets focused and stops the game from reading any keys.
     */
    public function startFocus():Void
    {
        index = text.length;

        updated = true;
        leaving = false;

        FlxG.keys.reset();
        FlxG.keys.enabled = false;

        FlxInputText.globalManager.registerInputText(this);

        FlxG.stage.addEventListener(KeyboardEvent.KEY_DOWN, onKey);
        FlxG.stage.addEventListener(KeyboardEvent.KEY_UP, onKey);
        FlxG.signals.postUpdate.add(checkFocus);
    }

    /**
     * Gets called when the text gets unfocused and allows the game read keys again.
     */
    public function endFocus():Void
    {
        FlxG.keys.enabled = true;

        FlxInputText.globalManager.unregisterInputText(this);

        FlxG.stage.removeEventListener(KeyboardEvent.KEY_DOWN, onKey);
        FlxG.stage.removeEventListener(KeyboardEvent.KEY_UP, onKey);
        FlxG.signals.postUpdate.remove(checkFocus);
    }

    /**
     * Handles typing, pasting, deleting and moving the caret.
     * @param action The action that gets handled.
     */
    public function dispatchTypingAction(action:TypingAction):Void
    {
        var point:FlxPoint = placeCaret();

        switch (action)
        {
            case ADD_TEXT(value):
                replaceText(index, index, value);

            case COMMAND(PASTE):
                replaceText(index, index, Clipboard.text ?? "");

            case COMMAND(DELETE_LEFT) if (index > 0):
                replaceText(index - 1, index, "");

            case COMMAND(DELETE_RIGHT) if (index < text.length):
                replaceText(index, index + 1, "");

            case MOVE_CURSOR(LEFT | WORD_LEFT, _):
                index--;

            case MOVE_CURSOR(RIGHT | WORD_RIGHT, _):
                index++;

            case MOVE_CURSOR(UP, _):
                index = findIndex(point.x, point.y - lineHeight / 2);

            case MOVE_CURSOR(DOWN, _):
                index = findIndex(point.x, point.y + lineHeight * 1.5);

            case MOVE_CURSOR(LINE_LEFT, _):
                index = findIndex(Math.NEGATIVE_INFINITY, point.y + lineHeight / 2);

            case MOVE_CURSOR(LINE_RIGHT, _):
                index = findIndex(Math.POSITIVE_INFINITY, point.y + lineHeight / 2);

            case MOVE_CURSOR(TOP, _):
                index = 0;

            case MOVE_CURSOR(BOTTOM, _):
                index = text.length;

            default:
        }
    }

    /**
     * Replaces a part of the text.
     * @param from The index the part starts at.
     * @param to The index the part ends at.
     * @param value The new text of the part.
     */
    function replaceText(from:Int, to:Int, value:String):Void
    {
        if (!editable || font == null)
            return;

        value = value.replace("\r", "").replace("\n", " ");

        Cache.fillFont(font, value);

        var typed:String = "";

        for (char in value.split(""))
        {
            if (font.charAdvance.exists(char.charCodeAt(0)))
                typed += char;
        }

        text = text.substr(0, from) + typed + text.substr(to);
        index = from + typed.length;
    }

    /**
     * Finds the closest index to a position.
     * @param x The X position inside of the text.
     * @param y The Y position inside of the text.
     * @return The closest index.
     */
    function findIndex(x:Float, y:Float):Int
    {
        var line:Int = Std.int(FlxMath.bound(y / lineHeight, 0, lineWidths.length - 1));

        for (i => letter in letters)
        {
            if (letter.line > line)
                return text.isSpace(i - 1) ? i - 1 : i;

            if (letter.line == line && x < letter.position.x + font.getCharAdvance(letter.code) * ratio / 2)
                return i;
        }

        return text.length;
    }

    /**
     * Places the caret at the current index.
     * @return The position of the caret.
     */
    function placeCaret():FlxPoint
    {
        if (index < letters.length)
            return caret.position.copyFrom(letters[index].position);

        var line:Int = lineWidths.length - 1;
        var x:Float = lineWidths[line];

        if (alignment == CENTER)
            x = (frameWidth + x) / 2;
        else if (alignment == RIGHT)
            x = frameWidth;

        return caret.position.set(x, line * lineHeight);
    }

    /**
     * Unfocuses the text if it doesn't get updated anymore.
     */
    function checkFocus():Void
    {
        if (!updated)
            focused = false;

        updated = false;
    }

    /**
     * Unfocuses the text when ENTER or ESCAPE gets released.
     * @param event The keyboard event.
     */
    function onKey(event:KeyboardEvent):Void
    {
        if (event.keyCode != Keyboard.ENTER && event.keyCode != Keyboard.ESCAPE)
            return;

        if (event.type == KeyboardEvent.KEY_DOWN)
            leaving = true;
        else if (leaving)
            focused = false;
    }

    /**
     * Checks if the mouse is over the text even if it's empty.
     * @return Whether the mouse is over the text or not.
     */
    override function get_isHovered():Bool
    {
        return overlapsMouse(new FlxMatrix(), frameWidth, Math.max(frameHeight, lineHeight));
    }

    /**
     * Places every letter and keeps the caret in the text.
     */
    override function placeLetters():Void
    {
        super.placeLetters();
        index = FlxMath.minInt(index, text.length);
    }

    /**
     * Prepares the matrix a letter gets drawn with and removes the extra space before the caret.
     * @param letter The letter that gets drawn.
     * @param frame The frame of the letter.
     */
    override function prepareLetter(letter:MintLetter, frame:FlxFrame):Void
    {
        super.prepareLetter(letter, frame);

        if (letter == caret)
            MintText.matrix.translate(-frame.offset.x * ratio, 0);
    }

    /**
     * Updates the text and focuses it when it gets clicked.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        blinkTime += elapsed;
        updated = true;

        if (!FlxG.mouse.justPressed)
            return;

        focused = isHovered;

        if (focused)
        {
            var point:FlxPoint = getMouse(new FlxMatrix());
            index = findIndex(point.x, point.y);
        }
    }

    /**
     * Draws the text and its caret.
     */
    override function draw():Void
    {
        var blinkedOff:Bool = caret.blink.enabled && blinkTime % (caret.blink.speed * 2) >= caret.blink.speed;
        var caretShown:Bool = focused && font != null && !blinkedOff;

        if (caretShown)
        {
            Cache.fillFont(font, caret.text);
            placeCaret();

            caret.code = caret.text.fastCodeAt(0);
            letters.push(caret);
        }

        super.draw();

        if (caretShown)
            letters.pop();
    }

    /**
     * Unfocuses and destroys the text.
     */
    override function destroy():Void
    {
        focused = false;
        super.destroy();
    }
}
