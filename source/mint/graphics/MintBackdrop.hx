package mint.graphics;

import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFramesCollection;

import flixel.math.FlxPoint;
import flixel.math.FlxPoint.FlxCallbackPoint;
import flixel.math.FlxRect;

import flixel.system.FlxAssets.FlxShader;

import mint.structs.MintAxes;

/**
 * The shader that repeats the image of a backdrop.
 */
class RepeatShader extends FlxShader
{
    @:glFragmentSource("
        #pragma header

        void main()
        {
            gl_FragColor = flixel_texture2D(bitmap, fract(openfl_TextureCoordv));
        }
    ")
    public function new():Void
    {
        super();
    }
}

/**
 * A simple backdrop class.
 */
class MintBackdrop extends MintSprite
{
    /**
     * The axes the image repeats on.
     */
    public var repeatAxes(default, set):MintAxes = XY;

    function set_repeatAxes(value:MintAxes):MintAxes
    {
        repeatAxes = value;
        updateTiles();

        return value;
    }

    /**
     * The size of the area the image repeats in.
     */
    var area:FlxPoint;

    /**
     * How far the image has scrolled in total.
     */
    var scroll:FlxPoint = new FlxPoint();

    /**
     * Sets up the position and size of the backdrop.
     * @param x The X position of the backdrop.
     * @param y The Y position of the backdrop.
     * @param width The width of the backdrop.
     * @param height The height of the backdrop.
     */
    public function new(x:Float, y:Float, width:Float, height:Float)
    {
        super(x, y);

        pivot.set(0, 0);
        area = new FlxPoint(width, height);

        scale = new FlxCallbackPoint((_) -> updateTiles());
        scale.set(1, 1);
    }

    /**
     * Changes the image that gets repeated.
     * @param file The path of the new image.
     * @param frames The frames of the new image.
     */
    override function changeFrames(file:String, frames:FlxFramesCollection):Void
    {
        var tiled:FlxFramesCollection = new FlxFramesCollection(frames.parent);
        var tile:FlxFrame = new FlxFrame(frames.parent);

        tile.frame = new FlxRect();
        tiled.pushFrame(tile);

        super.changeFrames(file, tiled);
        updateTiles();
    }

    /**
     * Updates the size and scroll of the repeated image.
     */
    function updateTiles():Void
    {
        if (graphic == null)
            return;

        var zoom:FlxPoint = _point.set(Math.abs(scale.x), Math.abs(scale.y));

        var width:Float = area.x / zoom.x;
        var height:Float = area.y / zoom.y;

        var left:Float = -scroll.x / zoom.x % graphic.width;
        var top:Float = -scroll.y / zoom.y % graphic.height;

        if (!repeatAxes.x)
        {
            width = Math.min(width, graphic.width);
            left = 0;
        }

        if (!repeatAxes.y)
        {
            height = Math.min(height, graphic.height);
            top = 0;
        }

        frame.frame.set(left, top, width, height);
        frame.sourceSize.set(width, height);

        resetFrame();
        setSize(width * zoom.x, height * zoom.y);

        updateOrigin();
    }

    /**
     * Changes the size of the backdrop without changing the size of the image.
     * @param width The new width in pixels.
     * @param height The new height in pixels.
     */
    override function setGraphicSize(width:Float = 0, height:Float = 0):Void
    {
        if (width <= 0 && height <= 0)
            return;

        var ratio:Float = area.x / area.y;

        if (width <= 0)
            width = height * ratio;

        if (height <= 0)
            height = width / ratio;

        area.set(width, height);
        updateTiles();
    }

    /**
     * Scrolls the image instead of moving the backdrop.
     * @param elapsed The time since the last frame in seconds.
     */
    override function updateMotion(elapsed:Float):Void
    {
        var last:FlxPoint = getPosition();

        super.updateMotion(elapsed);

        scroll.add(x - last.x, y - last.y);
        updateTiles();

        setPosition(last.x, last.y);
        last.put();
    }

    /**
     * Draws the backdrop with the shader.
     */
    override function draw():Void
    {
        shader ??= new RepeatShader();
        shader.bitmap.wrap = REPEAT;

        super.draw();
    }
}
