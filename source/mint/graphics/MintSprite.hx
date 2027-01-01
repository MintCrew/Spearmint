package mint.graphics;

import animate.FlxAnimate;

import animate.internal.Timeline;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFramesCollection;

import flixel.math.FlxAngle;
import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;
import flixel.math.FlxPoint.FlxCallbackPoint;
import flixel.math.FlxRect;

import flixel.util.FlxColor;

import openfl.display.BitmapData;

import backend.caching.Cache;

import mint.cameras.MintCamera;

import mint.groups.MintTypedGroup;

import mint.motion.MintTween;

import mint.structs.MintAxes;
import mint.structs.MintBlend;

/**
 * An area something can be centered in.
 */
typedef MintArea =
{
    /**
     * The X position of the area.
     */
    var x:Float;

    /**
     * The Y position of the area.
     */
    var y:Float;

    /**
     * The width of the area.
     */
    var width:Float;

    /**
     * The height of the area.
     */
    var height:Float;
}

/**
 * The base class for a sprite.
 */
class MintSprite extends FlxAnimate
{
    /**
     * The name of the sprite.
     */
    public var name:String = "";

    /**
     * Any extra data you wanna store in the sprite.
     */
    public var tag:Dynamic;

    /**
     * The path of the image.
     */
    public var file(default, null):String = "";

    /**
     * The point the sprite scales and rotates around. 0.5 is the middle.
     */
    public var pivot(default, null):FlxPoint;

    /**
     * How much the sprite follows the zoom of the camera.
     */
    public var zoomFactor:Float = 1;

    /**
     * How much the sprite follows the angle of the camera.
     */
    public var angleFactor:Float = 1;

    /**
     * Function that gets called every frame.
     */
    public var onUpdate:Float->Void;

    /**
     * Function that gets called every frame while the mouse is over the sprite.
     */
    public var onMouseHover:Void->Void;

    /**
     * Function that gets called when the sprite gets clicked.
     */
    public var onMouseClick:Void->Void;

    /**
     * Function that gets called every frame while the sprite is being held.
     */
    public var onMouseHold:Void->Void;

    /**
     * Function that gets called when the mouse gets released over the sprite.
     */
    public var onMouseRelease:Void->Void;

    /**
     * The group the sprite is in if it is in any.
     */
    public var group(get, never):MintTypedGroup<MintSprite>;

    function get_group():MintTypedGroup<MintSprite>
    {
        return container is MintTypedGroup ? cast container : null;
    }

    /**
     * Whether the mouse is over the sprite or not.
     */
    public var isHovered(get, never):Bool;

    function get_isHovered():Bool
    {
        return overlapsMouse(new FlxMatrix(), _frame?.sourceSize.x ?? frameWidth, _frame?.sourceSize.y ?? frameHeight);
    }

    /**
     * Whether the sprite is being held or not.
     */
    public var isHeld(get, never):Bool;

    function get_isHeld():Bool
    {
        return isHovered && FlxG.mouse.pressed;
    }

    /**
     * Sets up the position.
     * @param x The X position of the sprite.
     * @param y The Y position of the sprite.
     */
    public function new(?x:Float = 0, ?y:Float = 0)
    {
        super(x, y);

        pivot = new FlxCallbackPoint((_) -> updateOrigin());
        pivot.set(0.5, 0.5);

        antialiasing = true;
    }

    /**
     * Loads an image.
     * @param path The path of the image without the extension.
     * @param folder The folder the image is in.
     * @return The sprite itself.
     */
    public function load(path:String, ?folder:String = "images"):MintSprite
    {
        changeFrames('$folder/$path', Cache.getGraphic('$folder/$path').imageFrame);
        return this;
    }

    /**
     * Loads a solid rectangle.
     * @param width The width of the rectangle.
     * @param height The height of the rectangle.
     * @param color The color of the rectangle.
     * @return The sprite itself.
     */
    public function makeSolid(width:Float, height:Float, color:FlxColor):MintSprite
    {
        stretchGraphic(Cache.createGraphic('solid-$color', () -> new BitmapData(1, 1, true, color)), width, height);
        return this;
    }

    /**
     * Stretches a graphic to a size without changing the scale.
     * @param graphic The graphic that gets stretched.
     * @param width The width in pixels.
     * @param height The height in pixels.
     */
    function stretchGraphic(graphic:FlxGraphic, width:Float, height:Float):Void
    {
        var frames:FlxFramesCollection = new FlxFramesCollection(graphic);
        var frame:FlxFrame = new FlxFrame(graphic);

        frame.frame = new FlxRect(0, 0, Math.ceil(width), Math.ceil(height));
        frame.sourceSize.set(frame.frame.width, frame.frame.height);

        frames.pushFrame(frame);
        changeFrames("", frames);
    }

    /**
     * Changes the scale of the sprite.
     * @param x The X scale.
     * @param y The Y scale. Uses the X scale if null.
     * @return The sprite itself.
     */
    public function scaleTo(x:Float, ?y:Float):MintSprite
    {
        scale.set(x, y ?? x);
        return this;
    }

    /**
     * Changes the size of the sprite.
     * @param width The new width in pixels.
     * @param height The new height in pixels. 
     * @return The sprite itself.
     */
    public function sizeTo(width:Float, height:Float = 0):MintSprite
    {
        setGraphicSize(width, height);
        return this;
    }

    /**
     * Changes the color of the sprite.
     * @param color The new color.
     * @return The sprite itself.
     */
    public function colorTo(color:FlxColor):MintSprite
    {
        this.color = color;
        return this;
    }

    /**
     * Changes the blend mode of the sprite.
     * @param blend The new blend mode.
     * @return The sprite itself.
     */
    public function blendTo(blend:MintBlend):MintSprite
    {
        this.blend = blend;
        return this;
    }

    /**
     * Flips the sprite.
     * @param x Whether the sprite should be flipped horizontally or not.
     * @param y Whether the sprite should be flipped vertically or not.
     * @return The sprite itself.
     */
    public function flipTo(x:Bool, y:Bool):MintSprite
    {
        flipX = x;
        flipY = y;

        return this;
    }

    /**
     * Centers the sprite on the screen or in an area.
     * @param axes The axes the sprite gets centered on.
     * @param area The area the sprite gets centered in. 
     * @return The sprite itself.
     */
    public function centerTo(axes:MintAxes = XY, ?area:MintArea):MintSprite
    {
        area ??= {x: 0, y: 0, width: FlxG.width, height: FlxG.height};

        if (axes.x)
            x = area.x + (area.width - width) / 2;

        if (axes.y)
            y = area.y + (area.height - height) / 2;

        return this;
    }

    /**
     * Changes the frames of the sprite and releases the previous image.
     * @param file The path of the new image.
     * @param frames The new frames.
     */
    function changeFrames(file:String, frames:FlxFramesCollection):Void
    {
        var previous:FlxGraphic = graphic;

        this.file = file;
        this.frames = frames;

        Cache.releaseGraphic(previous);
    }

    /**
     * Moves the origin to the pivot.
     */
    function updateOrigin():Void
    {
        origin.set(frameWidth * pivot.x, frameHeight * pivot.y);
    }

    /**
     * Keeps the pivot when the frames change.
     */
    override function resetHelpers():Void
    {
        super.resetHelpers();
        updateOrigin();
    }

    /**
     * Updates the hitbox to match the scale and pivot.
     */
    override function updateHitbox():Void
    {
        super.updateHitbox();
        updateOrigin();

        offset.set(origin.x * (1 - Math.abs(scale.x)), origin.y * (1 - Math.abs(scale.y)));
    }

    /**
     * Checks if the mouse is over the area of the sprite.
     * @param matrix The matrix of the area.
     * @param width The width of the area.
     * @param height The height of the area.
     * @return Whether the mouse is over it or not.
     */
    function overlapsMouse(matrix:FlxMatrix, width:Float, height:Float):Bool
    {
        var parent:FlxBasic = this;

        while (parent != null)
        {
            if (!parent.visible || !parent.exists)
                return false;

            parent = cast parent.container;
        }

        var point:FlxPoint = getMouse(matrix);

        return point.x >= 0 && point.y >= 0 && point.x < width && point.y < height;
    }

    /**
     * Gets the position of the mouse inside of an area of the sprite.
     * @param matrix The matrix of the area.
     * @return The position of the mouse.
     */
    function getMouse(matrix:FlxMatrix):FlxPoint
    {
        var camera:FlxCamera = getDefaultCamera();

        prepareDrawMatrix(matrix, camera);
        matrix.invert();

        return _point.set(camera.canvas.mouseX, camera.canvas.mouseY).transform(matrix);
    }

    /**
     * Calls the mouse callback functions.
     * @param hover The function that gets called while the mouse is hovering.
     * @param click The function that gets called when the mouse gets clicked.
     * @param hold The function that gets called while the mouse is being held.
     * @param release The function that gets called when the mouse gets released.
     */
    function fireMouse(hover:Void->Void, click:Void->Void, hold:Void->Void, release:Void->Void):Void
    {
        if (hover != null)
            hover();

        if (click != null && FlxG.mouse.justPressed)
            click();

        if (hold != null && FlxG.mouse.pressed)
            hold();

        if (release != null && FlxG.mouse.justReleased)
            release();
    }

    /**
     * Updates the sprite and its callbacks.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (onUpdate != null)
            onUpdate(elapsed);

        var clickable:Bool = onMouseHover != null ||
                             onMouseClick != null ||
                             onMouseHold != null ||
                             onMouseRelease != null;

        if (clickable && isHovered)
            fireMouse(onMouseHover, onMouseClick, onMouseHold, onMouseRelease);
    }

    /**
     * Prepares the matrix the sprite gets drawn with.
     * @param matrix The matrix that gets prepared.
     * @param camera The camera the sprite gets drawn on.
     */
    override function prepareDrawMatrix(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        prepareBaseMatrix(matrix, camera);
        followCamera(matrix, camera);
    }

    /**
     * Prepares the matrix of the sprite without its zoom and angle factor.
     * @param matrix The matrix that gets prepared.
     * @param camera The camera the sprite gets drawn on.
     */
    function prepareBaseMatrix(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        super.prepareDrawMatrix(matrix, camera);
        followGroup(matrix, camera);
    }

    /**
     * Makes the sprite follow the zoom and angle of the camera.
     * @param matrix The matrix of the sprite.
     * @param camera The camera the sprite gets drawn on.
     *
     * @see https://github.com/CodenameCrew/CodenameEngine/tree/main/source/funkin/backend/FunkinSprite.hx
     */
    function followCamera(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        var zoom:Float = zoomFactor;
        var angle:Float = angleFactor;

        var parent:MintSprite = group;

        while (parent != null)
        {
            zoom *= parent.zoomFactor;
            angle *= parent.angleFactor;

            parent = parent.group;
        }

        if (zoom == 1 && angle == 1)
            return;

        var scale:Float = Math.max((1 - zoom) / camera.zoom + zoom, 0);
        var rotation:Float = -camera.angle * (1 - angle) * FlxAngle.TO_RAD;

        var flippable:MintCamera = Std.downcast(camera, MintCamera);

        if (flippable?.flipX != flippable?.flipY)
            rotation = -rotation;

        matrix.translate(-camera.width / 2, -camera.height / 2);
        matrix.scale(scale, scale);
        matrix.rotate(rotation);
        matrix.translate(camera.width / 2, camera.height / 2);
    }

    /**
     * Makes the sprite follow the position, scale and angle of its group.
     * @param matrix The matrix of the sprite.
     * @param camera The camera the sprite gets drawn on.
     */
    function followGroup(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        if (group == null)
            return;

        matrix.translate(camera.scroll.x * scrollFactor.x, camera.scroll.y * scrollFactor.y);
        group.prepareBaseMatrix(matrix, camera);
        matrix.translate(camera.scroll.x * (1 - scrollFactor.x), camera.scroll.y * (1 - scrollFactor.y));
    }

    /**
     * Gets the space the sprite uses inside of its group.
     * @param rect The space the sprite uses without its position, scale and angle.
     * @return The space it uses with them.
     */
    function getLocalBounds(rect:FlxRect):FlxRect
    {
        _matrix.identity();

        super.prepareDrawMatrix(_matrix, FlxG.camera);
        _matrix.translate(FlxG.camera.scroll.x * scrollFactor.x, FlxG.camera.scroll.y * scrollFactor.y);

        return Timeline.applyMatrixToRect(rect, _matrix);
    }

    /**
     * Makes the sprite use the cameras of its group.
     * @return The cameras the sprite gets drawn on.
     */
    override function getCamerasLegacy():Array<FlxCamera>
    {
        return getCameras();
    }

    /**
     * Destroys the sprite and stops its tweens.
     */
    override function destroy():Void
    {
        var objects:Array<Dynamic> = [this, offset, origin, pivot, scale, skew, scrollFactor, velocity, acceleration, drag, maxVelocity];

        for (object in objects)
            MintTween.stop(object);

        Cache.releaseGraphic(graphic);
        super.destroy();
    }
}
