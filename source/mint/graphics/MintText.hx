package mint.graphics;

import animate.internal.AnimateDrawCommand;
import animate.internal.RenderTexture;

import flixel.FlxCamera;
import flixel.FlxG;

import flixel.graphics.frames.FlxBitmapFont;
import flixel.graphics.frames.FlxFrame;

import flixel.graphics.tile.FlxDrawQuadsItem;

import flixel.math.FlxAngle;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;

import flixel.util.FlxColor;
import flixel.util.FlxDestroyUtil;

import openfl.geom.ColorTransform;

import backend.caching.Cache;

import mint.structs.MintAlignment;

/**
 * A single letter of a text.
 */
@:allow(mint.graphics.MintText)
@:access(mint.graphics.MintSprite)
class MintLetter
{
    /**
     * The offset of the letter.
     */
    public var offset(default, null):FlxPoint = FlxPoint.get();

    /**
     * The scale of the letter.
     */
    public var scale(default, null):FlxPoint = FlxPoint.get(1, 1);

    /**
     * The angle of the letter.
     */
    public var angle:Float = 0;

    /**
     * The alpha of the letter.
     */
    public var alpha:Float = 1;

    /**
     * The color of the letter.
     */
    public var color:FlxColor = FlxColor.WHITE;

    /**
     * The character code of the letter.
     */
    public var code(default, null):Int = 0;

    /**
     * The position of the letter inside of the text. Can't be changed.
     */
    public var position(default, null):FlxPoint = FlxPoint.get();

    /**
     * Function that gets called every frame while the mouse is over the letter.
     */
    public var onMouseHover:Void->Void;

    /**
     * Function that gets called when the letter gets clicked.
     */
    public var onMouseClick:Void->Void;

    /**
     * Function that gets called every frame while the letter is being held.
     */
    public var onMouseHold:Void->Void;

    /**
     * Function that gets called when the mouse gets released over the letter.
     */
    public var onMouseRelease:Void->Void;

    /**
     * Whether the mouse is over the letter or not.
     */
    public var isHovered(get, never):Bool;

    function get_isHovered():Bool
    {
        var frame:FlxFrame = parent.font?.getCharFrame(code);

        if (frame == null)
            return false;

        parent.prepareLetter(this, frame);
        return parent.overlapsMouse(MintText.matrix, frame.frame.width, frame.frame.height);
    }

    /**
     * Whether the letter is being held or not.
     */
    public var isHeld(get, never):Bool;

    function get_isHeld():Bool
    {
        return isHovered && FlxG.mouse.pressed;
    }

    /**
     * The text the letter is in.
     */
    var parent:MintText;

    /**
     * The line the letter is on.
     */
    var line:Int = 0;

    /**
     * Sets up the text the letter is in.
     * @param parent The text the letter is in.
     */
    function new(parent:MintText)
    {
        this.parent = parent;
    }
}

/**
 * An optimized text class.
 */
@:allow(mint.graphics.MintLetter)
@:access(flixel.graphics.frames.FlxBitmapFont)
class MintText extends MintSprite
{
    /**
     * The text itself.
     */
    public var text(default, set):String = "";

    function set_text(value:String):String
    {
        if (text == value)
            return text;

        text = value;
        placeLetters();

        return text;
    }

    /**
     * The size of the text.
     */
    public var size(default, set):Int = 16;

    function set_size(value:Int):Int
    {
        if (size == value)
            return size;

        size = value;

        if (font != null)
            changeFont();

        placeLetters();

        return size;
    }

    /**
     * The alignment of the text.
     */
    public var alignment(default, set):MintAlignment = LEFT;

    function set_alignment(value:MintAlignment):MintAlignment
    {
        alignment = value;
        placeLetters();

        return alignment;
    }

    /**
     * The maximum width of a line. 0 disables the limit.
     */
    public var fieldWidth(default, set):Float = 0;

    function set_fieldWidth(value:Float):Float
    {
        fieldWidth = value;
        placeLetters();

        return fieldWidth;
    }

    /**
     * The extra space between the lines.
     */
    public var lineSpacing(default, set):Float = 0;

    function set_lineSpacing(value:Float):Float
    {
        lineSpacing = value;
        placeLetters();

        return lineSpacing;
    }

    /**
     * The size of the border.
     */
    public var borderSize:Float = 0;

    /**
     * The color of the border.
     */
    public var borderColor:FlxColor = FlxColor.BLACK;

    /**
     * Every letter in the text.
     */
    public var letters(default, null):Array<MintLetter> = [];

    /**
     * The font of the text.
     */
    public var font(default, null):FlxBitmapFont;

    /**
     * The matrix every letter gets drawn with.
     */
    static var matrix:FlxMatrix = new FlxMatrix();

    /**
     * The color transform every letter gets drawn with.
     */
    static var tint:ColorTransform = new ColorTransform();

    /**
     * The scale the font needs to match the size.
     */
    var ratio(get, never):Float;

    function get_ratio():Float
    {
        return size / font.size;
    }

    /**
     * The width of every line.
     */
    var lineWidths:Array<Float> = [];

    /**
     * The height of a line.
     */
    var lineHeight:Float = 0;

    /**
     * Whether the hitbox matches the scale or not.
     */
    var fitted:Bool = false;

    /**
     * The texture the text draws on when its fading.
     */
    var fadeTexture:RenderTexture;

    /**
     * Sets up the position and field width.
     * @param x The X position of the text.
     * @param y The Y position of the text.
     * @param fieldWidth The maximum width of a line.
     */
    public function new(x:Float = 0, y:Float = 0, fieldWidth:Float = 0)
    {
        super(x, y);
        this.fieldWidth = fieldWidth;
    }

    /**
     * Loads a font.
     * @param name The name of the font file without the extension, or the name of the bitmap font's folder.
     * @return The text itself.
     */
    public function loadFont(name:String):MintText
    {
        file = 'fonts/$name';
        changeFont();

        if (font != null)
        {
            @:bypassAccessor
            {
                size = font.size;
            }
        }
        placeLetters();
        return this;
    }

    /**
     * Changes the font and releases the previous one.
     */
    function changeFont():Void
    {
        var previous:FlxBitmapFont = font;

        font = Cache.getFont(file, size);
        Cache.releaseFont(previous);
    }

    /**
     * Changes the color of the text.
     * @param color The new color.
     * @return The text itself.
     */
    override public function colorTo(color:FlxColor):MintText
    {
        super.colorTo(color);
        return this;
    }

    /**
     * Places every letter and splits the text into lines.
     */
    function placeLetters():Void
    {
        letters.resize(font == null ? 0 : text.length);
        lineWidths.resize(0);

        if (font == null)
            return;

        Cache.fillFont(font, text);
        lineHeight = font.lineHeight * ratio + lineSpacing;

        var position:FlxPoint = _point.set();

        var lineStart:Int = 0;
        var lastSpace:Int = -1;

        for (i in 0...letters.length)
        {
            var letter:MintLetter = letters[i] ?? new MintLetter(this);
            var code:Int = text.fastCodeAt(i);

            if (code != "\n".code && !font.charAdvance.exists(code))
                code = "?".code;

            var width:Float = font.getCharAdvance(code) * ratio;

            if (i > lineStart)
                position.x += font.getKerning(letters[i - 1].code, code) * ratio;

            var tooWide:Bool = fieldWidth > 0 && code != " ".code && position.x + width > fieldWidth;

            if (tooWide && lastSpace >= lineStart)
            {
                lineWidths.push(letters[lastSpace].position.x);
                position.y += lineHeight;

                lineStart = lastSpace + 1;

                var wordX:Float = lineStart == i ? position.x : letters[lineStart].position.x;

                for (j in lineStart...i)
                {
                    letters[j].position.set(letters[j].position.x - wordX, position.y);
                    letters[j].line = lineWidths.length;
                }

                position.x -= wordX;
            }
            else if (tooWide && i > lineStart)
            {
                lineWidths.push(position.x);
                position.set(0, position.y + lineHeight);

                lineStart = i;
            }

            letters[i] = letter;

            letter.code = code;
            letter.position.set(position.x, position.y);
            letter.line = lineWidths.length;

            if (code == " ".code)
                lastSpace = i;

            if (code == "\n".code)
            {
                lineWidths.push(position.x);
                position.set(0, position.y + lineHeight);

                lineStart = i + 1;
            }
            else
                position.x += width;
        }

        lineWidths.push(position.x);

        var textWidth:Float = fieldWidth > 0 ? fieldWidth : lineWidths.fold(Math.max, 0);

        for (letter in letters)
        {
            var space:Float = textWidth - lineWidths[letter.line];

            if (alignment == CENTER)
                letter.position.x += space / 2;
            else if (alignment == RIGHT)
                letter.position.x += space;
        }

        frameWidth = Math.ceil(textWidth);
        frameHeight = letters.length == 0 ? 0 : Math.ceil(position.y + lineHeight - lineSpacing);

        if (fitted)
            updateHitbox();
        else
        {
            resetSizeFromFrame();
            updateOrigin();
        }
    }

    /**
     * Prepares the matrix a letter gets drawn with.
     * @param letter The letter that gets drawn.
     * @param frame The frame of the letter.
     */
    function prepareLetter(letter:MintLetter, frame:FlxFrame):Void
    {
        matrix.identity();
        
        matrix.translate(-frame.frame.width / 2, -frame.frame.height / 2);
        matrix.scale(letter.scale.x * ratio, letter.scale.y * ratio);

        if (letter.angle != 0)
            matrix.rotate(letter.angle * FlxAngle.TO_RAD);

        matrix.translate((frame.offset.x + frame.frame.width / 2) * ratio, (frame.offset.y + frame.frame.height / 2) * ratio);
        matrix.translate(letter.position.x + letter.offset.x, letter.position.y + letter.offset.y);
    }

    /**
     * Draws every letter.
     * @param batch The batch the letters get added to.
     * @param move How much the letters should be moved.
     * @param border Whether the letters are for drawing the border or not.
     */
    function drawLetters(batch:FlxDrawQuadsItem, move:FlxPoint, border:Bool):Void
    {
        var shade:ColorTransform = group?.colorTransform;

        for (letter in letters)
        {
            var frame:FlxFrame = font.getCharFrame(letter.code);
            var color:FlxColor = border ? borderColor : FlxColor.multiply(this.color, letter.color);

            if (frame == null)
                continue;

            prepareLetter(letter, frame);

            matrix.translate(move.x, move.y);
            matrix.concat(_matrix);

            AnimateDrawCommand.copyTransform(tint, colorTransform);

            tint.redMultiplier = color.redFloat * (shade?.redMultiplier ?? 1);
            tint.greenMultiplier = color.greenFloat * (shade?.greenMultiplier ?? 1);
            tint.blueMultiplier = color.blueFloat * (shade?.blueMultiplier ?? 1);
            tint.alphaMultiplier *= letter.alpha;

            batch.addQuad(frame, matrix, tint);
        }
    }

    /**
     * Draws the border and the letters on top of them.
     * @param batch The batch the letters get added to.
     */
    function drawText(batch:FlxDrawQuadsItem):Void
    {
        if (borderSize > 0)
        {
            for(i in -1...2)
            {
                for (j in -1...2)
                {
                    if (i != 0 || j != 0)
                        drawLetters(batch, _point.set(i * borderSize, j * borderSize), true);
                }
            }
        }

        drawLetters(batch, _point.set(), false);
    }

    /**
     * Draws the text on a texture so its border and letters properly fade on lower alphas.
     * @param padding The padding around the text.
     */
    function drawFadeTexture(padding:Int):Void
    {
        var width:Int = frameWidth + padding * 2;
        var height:Int = frameHeight + padding * 2;

        if (fadeTexture == null || fadeTexture.graphic.width < width || fadeTexture.graphic.height < height)
        {
            fadeTexture?.destroy();
            fadeTexture = new RenderTexture(width, height);
        }

        _matrix.identity();
        _matrix.translate(padding, padding);

        var oldAlpha:Float = colorTransform.alphaMultiplier;
        colorTransform.alphaMultiplier = 1;

        fadeTexture.init(fadeTexture.graphic.width, fadeTexture.graphic.height);
        fadeTexture.drawToCamera((camera, _) -> drawText(camera.startQuadBatch(font.parent, true, false, null, antialiasing)));
        fadeTexture.render();

        colorTransform.alphaMultiplier = oldAlpha;
    }

    /**
     * Updates the text and the callbacks of its letters.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        for (letter in letters)
        {
            var clickable:Bool = letter.onMouseHover != null ||
                                 letter.onMouseClick != null ||
                                 letter.onMouseHold != null ||
                                 letter.onMouseRelease != null;

            if (clickable && letter.isHovered)
                fireMouse(letter.onMouseHover, letter.onMouseClick, letter.onMouseHold, letter.onMouseRelease);
        }
    }

    /**
     * Draws the text and its border.
     */
    override function draw():Void
    {
        if (font == null || alpha == 0)
            return;

        var isFading:Bool = borderSize > 0 && colorTransform.alphaMultiplier < 1;
        var padding:Int = size + Math.ceil(borderSize);

        if (isFading)
            drawFadeTexture(padding);

        for (camera in getCamerasLegacy())
        {
            if (!camera.visible || !camera.exists)
                continue;

            _matrix.identity();

            if (isFading)
                _matrix.translate(-padding, -padding);

            prepareDrawMatrix(_matrix, camera);

            if (isFading)
                fadeTexture.draw(null, camera, _matrix, new ColorTransform(1, 1, 1, colorTransform.alphaMultiplier), blend, antialiasing, shader, blendTarget);
            else
                drawText(camera.startQuadBatch(font.parent, true, false, blend, antialiasing, shader, blendTarget));
        }
    }

    /**
     * Prepares the matrix the text gets drawn with and flips it.
     * @param matrix The matrix that gets prepared.
     * @param camera The camera the text gets drawn on.
     */
    override function prepareDrawMatrix(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        matrix.scale(flipX ? -1 : 1, flipY ? -1 : 1);
        matrix.translate(flipX ? frameWidth : 0, flipY ? frameHeight : 0);

        super.prepareDrawMatrix(matrix, camera);
    }

    /**
     * Updates the hitbox to match its scale.
     */
    override function updateHitbox():Void
    {
        fitted = scale != null && (scale.x != 1 || scale.y != 1);
        super.updateHitbox();
    }

    /**
     * Destroys the text and releases its font.
     */
    override function destroy():Void
    {
        Cache.releaseFont(font);
        font = null;

        fadeTexture = FlxDestroyUtil.destroy(fadeTexture);
        super.destroy();
    }
}
