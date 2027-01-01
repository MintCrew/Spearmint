package mint.cameras;

import flixel.FlxCamera;

import flixel.graphics.FlxGraphic;
import flixel.graphics.tile.FlxDrawQuadsItem;

import flixel.math.FlxMatrix;

import flixel.system.FlxAssets.FlxShader;

import openfl.display.BlendMode;

import openfl.display3D.Context3DBlendTarget;

/**
 * A camera class that implements flipping.
 */
class MintCamera extends FlxCamera
{
    /**
     * Whether the camera is flipped horizontally or not.
     */
    public var flipX(default, set):Bool = false;

    function set_flipX(value:Bool):Bool
    {
        flipX = value;
        updateInternalSpritePositions();

        return flipX;
    }

    /**
     * Whether the camera is flipped vertically or not.
     */
    public var flipY(default, set):Bool = false;

    function set_flipY(value:Bool):Bool
    {
        flipY = value;
        updateInternalSpritePositions();

        return flipY;
    }

    /**
     * Rotates everything the camera draws instead of the camera itself.
     * @param value The new angle.
     * @return The new angle.
     */
    override function set_angle(value:Float):Float
    {
        angle = scrollAngle = value;
        return angle;
    }

    /**
     * Flips the scale of the camera.
     */
    function flipScale():Void
    {
        if (flipX)
            scaleX = -scaleX;

        if (flipY)
            scaleY = -scaleY;
    }

    /**
     * Updates the canvas of the camera and flips it.
     */
    override function updateInternalSpritePositions():Void
    {
        super.updateInternalSpritePositions();

        if (canvas != null)
            __apply__rotated__matrix();
    }

    /**
     * Gets the matrix the camera gets drawn with and flips it.
     * @return The flipped matrix.
     */
    override function __get__rotated__matrix():FlxMatrix
    {
        flipScale();
        var matrix:FlxMatrix = super.__get__rotated__matrix();
        flipScale();

        return matrix;
    }

    /**
     * Allocates the render textures and shader used by the shader blend fallback.
     *
     * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/graphics/FunkinCamera.hx
     */
    override function startQuadBatch(graphic:FlxGraphic, colored:Bool, hasColorOffsets:Bool = false, ?blend:BlendMode, smooth:Bool = false, ?shader:FlxShader, ?blendTarget:Context3DBlendTarget):FlxDrawQuadsItem
    {
        var hasFilters:Bool = filtersEnabled && filters != null;
        var hasBlend:Bool = blend != null && blend != NORMAL;

        if (hasFilters && hasBlend)
            blendTarget = BlendMergedTarget(viewportRect);

        return super.startQuadBatch(graphic, colored, hasColorOffsets, blend, smooth, shader, blendTarget);
    }
}
