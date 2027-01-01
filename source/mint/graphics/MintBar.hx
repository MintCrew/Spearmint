package mint.graphics;

import flixel.math.FlxMath;
import flixel.math.FlxPoint;

import flixel.util.FlxColor;

import mint.groups.MintGroup;

/**
 * Every direction a bar can fill in.
 */
enum abstract MintBarDirection(String) from String to String
{
    var LEFT_TO_RIGHT = "LEFT_TO_RIGHT";
    var RIGHT_TO_LEFT = "RIGHT_TO_LEFT";
}

/**
 * A simplified bar class.
 */
class MintBar extends MintGroup
{
    /**
     * The background of the bar.
     */
    public var background(default, null):MintSprite;

    /**
     * The fill of the bar.
     */
    public var fill(default, null):MintSprite;

    /**
     * The minimum value of the bar.
     */
    public var min:Float = 0;

    /**
     * The maximum value of the bar.
     */
    public var max:Float = 2;

    /**
     * The current value of the bar.
     */
    public var value(default, set):Float = 1;

    function set_value(value:Float):Float
    {
        this.value = FlxMath.bound(value, min, max);
        return this.value;
    }

    /**
     * The direction the bar fills in.
     */
    public var direction:MintBarDirection = LEFT_TO_RIGHT;

    /**
     * The size of the bar.
     */
    var size:FlxPoint = new FlxPoint();

    /**
     * The color of the background.
     */
    var backgroundColor:FlxColor = FlxColor.RED;

    /**
     * The color of the fill.
     */
    var fillColor:FlxColor = FlxColor.LIME;

    /**
     * Sets up the position and size of the bar.
     * @param x The X position of the bar.
     * @param y The Y position of the bar.
     * @param width The width of the bar.
     * @param height The height of the bar.
     */
    public function new(x:Float, y:Float, width:Float, height:Float)
    {
        super(x, y);

        background = add(new MintSprite(0, 0));
        fill = add(new MintSprite(0, 0));

        fill.pivot.set(0, 0);
        setSize(width, height);
    }

    /**
     * Changes the color of the background.
     * @param color The new color.
     * @return The bar itself.
     */
    public function colorBackground(color:FlxColor):MintBar
    {
        backgroundColor = color;
        buildBar();

        return this;
    }

    /**
     * Changes the color of the fill.
     * @param color The new color.
     * @return The bar itself.
     */
    public function colorFill(color:FlxColor):MintBar
    {
        fillColor = color;
        buildBar();

        return this;
    }

    /**
     * Loads the background and fill with the current size and colors.
     */
    function buildBar():Void
    {
        if (fill == null)
            return;

        background.makeSolid(size.x, size.y, backgroundColor);
        fill.makeSolid(size.x, size.y, fillColor);
    }

    /**
     * Gets the width of the bar.
     * @return The width of the bar.
     */
    override function get_width():Float
    {
        return fitted ? size.x * Math.abs(scale.x) : size.x;
    }

    /**
     * Gets the height of the bar.
     * @return The height of the bar.
     */
    override function get_height():Float
    {
        return fitted ? size.y * Math.abs(scale.y) : size.y;
    }

    /**
     * Changes the width of the bar.
     * @param value The new width.
     * @return The new width.
     */
    override function set_width(value:Float):Float
    {
        size.x = fitted ? value / Math.abs(scale.x) : value;
        buildBar();

        return value;
    }

    /**
     * Changes the height of the bar.
     * @param value The new height.
     * @return The new height.
     */
    override function set_height(value:Float):Float
    {
        size.y = fitted ? value / Math.abs(scale.y) : value;
        buildBar();

        return value;
    }

    /**
     * Updates the fill and draws the bar.
     */
    override function draw():Void
    {
        var progress:Float = (value - min) / (max - min);

        fill.scale.x = progress;
        fill.x = direction == RIGHT_TO_LEFT ? background.frameWidth * (1 - progress) : 0;

        super.draw();
    }
}
