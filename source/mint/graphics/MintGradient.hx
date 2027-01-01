package mint.graphics;

import flixel.graphics.FlxGraphic;

import flixel.math.FlxAngle;
import flixel.math.FlxPoint;

import flixel.system.FlxAssets.FlxShader;

import flixel.util.FlxColor;

import openfl.display.BitmapData;

import backend.caching.Cache;

/**
 * The shader that draws a gradient.
 */
class GradientShader extends FlxShader
{
    @:glFragmentSource("
        #pragma header

        uniform vec2 size;
        uniform float angle;
        uniform float colorAmount;

        vec4 getColor(float index)
        {
            return flixel_texture2D(bitmap, vec2((index + 0.5) / colorAmount, 0.5));
        }

        void main()
        {
            vec2 distance = openfl_TextureCoordv * openfl_TextureSize - size / 2.0;
            vec2 colorDir = vec2(cos(angle), sin(angle));

            float gradLength = dot(size, abs(colorDir));
            float gradPosition = dot(distance, colorDir) / gradLength + 0.5;

            float colorIndex = clamp(gradPosition, 0.0, 1.0) * (colorAmount - 1.0);

            vec4 firstColor = getColor(floor(colorIndex));
            vec4 secondColor = getColor(floor(colorIndex) + 1.0);
            gl_FragColor = mix(firstColor, secondColor, fract(colorIndex));
        }
    ")

    public function new():Void
    {
        super();
    }
}

/**
 * A modular gradient class.
 */
class MintGradient extends MintSprite
{
    /**
     * The colors of the gradient in order.
     */
    public var colors:Array<FlxColor>;

    /**
     * The size of the gradient.
     */
    var size:FlxPoint = new FlxPoint();

    /**
     * Whether the width and height include the scale too or not.
     */
    var fitted:Bool = false;

    /**
     * The colors of the gradient in the last frame.
     */
    var lastColors:String = "";

    /**
     * The shader of the gradient.
     */
    var gradientShader:GradientShader = new GradientShader();

    /**
     * Sets up the gradient.
     * @param x The X position of the gradient.
     * @param y The Y position of the gradient.
     * @param width The width of the gradient.
     * @param height The height of the gradient.
     * @param colors The colors of the gradient in order.
     * @param angle The angle of the gradient. 90 goes from top to bottom.
     */
    public function new(x:Float, y:Float, width:Float, height:Float, colors:Array<FlxColor>, angle:Float = 90)
    {
        super(x, y);

        this.colors = colors;
        this.angle = angle;

        shader = gradientShader;
        setSize(width, height);
    }

    /**
     * Updates the colors and size of the gradient.
     */
    function updateGradient():Void
    {
        if (colors == null)
            return;

        var graphic:FlxGraphic = Cache.createGraphic('gradient-$colors', () ->
        {
            var image:BitmapData = new BitmapData(colors.length, 1);

            for (i in 0...colors.length)
                image.setPixel32(i, 0, colors[i]);

            return image;
        });

        lastColors = '$colors';
        stretchGraphic(graphic, size.x, size.y);
    }

    /**
     * Keeps the size when the frames change.
     */
    override function resetHelpers():Void
    {
        updateOrigin();
    }

    /**
     * Updates the hitbox to match the scale and pivot.
     */
    override function updateHitbox():Void
    {
        fitted = true;
        offset.set(origin.x * (1 - Math.abs(scale.x)), origin.y * (1 - Math.abs(scale.y)));
    }

    /**
     * Gets the width of the gradient.
     * @return The width of the gradient.
     */
    override function get_width():Float
    {
        return fitted ? size.x * Math.abs(scale.x) : size.x;
    }

    /**
     * Gets the height of the gradient.
     * @return The height of the gradient.
     */
    override function get_height():Float
    {
        return fitted ? size.y * Math.abs(scale.y) : size.y;
    }

    /**
     * Changes the width of the gradient.
     * @param value The new width.
     * @return The new width.
     */
    override function set_width(value:Float):Float
    {
        size.x = fitted ? value / Math.abs(scale.x) : value;
        updateGradient();

        return value;
    }

    /**
     * Changes the height of the gradient.
     * @param value The new height.
     * @return The new height.
     */
    override function set_height(value:Float):Float
    {
        size.y = fitted ? value / Math.abs(scale.y) : value;
        updateGradient();

        return value;
    }

    /**
     * Rotates the colors instead of the gradient itself.
     * @param value The new angle.
     * @return The new angle.
     */
    override function set_angle(value:Float):Float
    {
        angle = value;
        _angleChanged = false;

        return value;
    }

    /**
     * Updates the shader and draws the gradient.
     */
    override function draw():Void
    {
        if (lastColors != '$colors')
            updateGradient();

        gradientShader.size.value = [frameWidth, frameHeight];
        gradientShader.angle.value = [angle * FlxAngle.TO_RAD];
        gradientShader.colorAmount.value = [colors.length];

        super.draw();
    }
}
