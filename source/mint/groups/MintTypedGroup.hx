package mint.groups;

import animate.internal.AnimateDrawCommand;
import animate.internal.Timeline;

import flixel.FlxCamera;

import flixel.group.IFlxGroupable;

import flixel.math.FlxMatrix;
import flixel.math.FlxRect;

import flixel.util.FlxSort;

import openfl.display.BlendMode;

import openfl.geom.ColorTransform;

import mint.graphics.MintSprite;

import mint.structs.MintAxes;

/**
 * An improved typed group class.
 */
class MintTypedGroup<T:MintSprite> extends MintSprite implements IFlxGroupable<T>
{
    /**
     * Every object in the group.
     */
    public var members(default, null):Array<T> = [];

    /**
     * The area the sprites uses.
     */
    var box:FlxRect = new FlxRect();

    /**
     * Whether the width and height include the scale or not.
     */
    var fitted:Bool = false;

    /**
     * The color of the group mixed with the color of a sprite.
     */
    var tint:ColorTransform = new ColorTransform();

    /**
     * Sets up the position of the group.
     * @param x The X position of the group.
     * @param y The Y position of the group.
     */
    public function new(x:Float = 0, y:Float = 0)
    {
        super(x, y);
    }

    /**
     * Adds a sprite to the group.
     * @param member The sprite that gets added.
     * @return The sprite itself.
     */
    public function add(member:T):T
    {
        return insert(members.length, member);
    }

    /**
     * Adds a sprite to a specific position in the list.
     * @param position The position in the list.
     * @param member The sprite that gets added.
     * @return The sprite itself.
     */
    public function insert(position:Int, member:T):T
    {
        member.container?.remove(member, true);
        member.container = cast this;

        members.insert(position, member);

        return member;
    }

    /**
     * Removes a sprite from the group without destroying it.
     * @param member The sprite that gets removed.
     * @param splice Does nothing, Flixel just needs it.
     * @return The sprite itself.
     */
    public function remove(member:T, splice:Bool = true):T
    {
        if (members.remove(member))
            member.container = null;

        return member;
    }

    /**
     * Removes every sprite from the group without destroying them.
     */
    public function clear():Void
    {
        for (member in members.copy())
            remove(member);
    }

    /**
     * Sorts the sprites by their Z index.
     */
    public function refresh():Void
    {
        members.sort((a, b) -> FlxSort.byZIndex(FlxSort.ASCENDING, a, b));
    }

    /**
     * Measures the area the sprites use.
     */
    function measureMembers():Void
    {
        box.set();

        for (member in members)
        {
            if (!member.exists || !member.visible)
                continue;

            var bounds:FlxRect = member.getLocalBounds(_rect.set(0, 0, member.frameWidth, member.frameHeight));

            if (box.isEmpty)
                box.copyFrom(bounds);
            else if (!bounds.isEmpty)
                box.union(bounds);
        }

        frameWidth = Math.ceil(box.width);
        frameHeight = Math.ceil(box.height);

        updateOrigin();
    }

    /**
     * Moves the origin to the pivot.
     */
    override function updateOrigin():Void
    {
        origin.set(box.x + box.width * pivot.x, box.y + box.height * pivot.y);
    }

    /**
     * Gets the space the group uses inside of another group.
     * @param rect The rectangle the space gets stored in.
     * @return The space the group uses.
     */
    override function getLocalBounds(rect:FlxRect):FlxRect
    {
        measureMembers();
        return super.getLocalBounds(rect.copyFrom(box));
    }

    /**
     * Updates the group and its sprites.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        for (member in members.copy())
        {
            if (member.exists && member.active && member.group == cast this)
                member.update(elapsed);
        }
    }

    /**
     * Draws every sprite with the color of the group.
     */
    override function draw():Void
    {
        if (alpha == 0)
            return;

        measureMembers();

        for (member in members)
        {
            if (!member.exists || !member.visible)
                continue;

            var colTrans:ColorTransform = member.colorTransform;

            AnimateDrawCommand.copyTransform(tint, colorTransform);
            tint.concat(colTrans);

            member.colorTransform = tint;
            member.draw();
            member.colorTransform = colTrans;
        }
    }

    /**
     * Prepares the matrix of the group without its zoom and angle factor.
     * @param matrix The matrix that gets prepared.
     * @param camera The camera the group gets drawn on.
     */
    override function prepareBaseMatrix(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        matrix.scale(flipX ? -1 : 1, flipY ? -1 : 1);
        matrix.translate(flipX ? box.x * 2 + box.width : 0, flipY ? box.y * 2 + box.height : 0);

        super.prepareBaseMatrix(matrix, camera);
    }

    /**
     * Gets the area the group uses on the screen.
     * @param rect The rectangle the area gets stored in.
     * @param camera The camera the group gets drawn on.
     * @return The area on the screen.
     */
    override function getScreenBounds(?rect:FlxRect, ?camera:FlxCamera):FlxRect
    {
        measureMembers();

        _matrix.identity();
        prepareDrawMatrix(_matrix, camera ?? getDefaultCamera());

        rect = (rect ?? FlxRect.get()).copyFrom(box);

        return Timeline.applyMatrixToRect(rect, _matrix);
    }

    /**
     * Changes the size of the group.
     * @param width The new width in pixels.
     * @param height The new height in pixels.
     */
    override function setGraphicSize(width:Float = 0, height:Float = 0):Void
    {
        measureMembers();
        super.setGraphicSize(width, height);
    }

    /**
     * Centers the group on the screen or in an area.
     * @param axes The axes the group gets centered on.
     * @param area The area the group gets centered in.
     * @return The group itself.
     */
    override function centerTo(axes:MintAxes = XY, ?area:MintArea):MintSprite
    {
        super.centerTo(axes, area);

        if (axes.x)
            x -= box.x;

        if (axes.y)
            y -= box.y;

        return this;
    }

    /**
     * Makes the width and height include the scale.
     */
    override function updateHitbox():Void
    {
        measureMembers();
        
        fitted = true;
        offset.set(box.width * pivot.x * (1 - Math.abs(scale.x)), box.height * pivot.y * (1 - Math.abs(scale.y)));
    }

    /**
     * Checks if the mouse is over the group.
     * @return Whether the mouse is over the group or not.
     */
    override function get_isHovered():Bool
    {
        measureMembers();
        return overlapsMouse(new FlxMatrix(1, 0, 0, 1, box.x, box.y), box.width, box.height);
    }

    /**
     * Gets the width of the group.
     * @return The width of the group.
     */
    override function get_width():Float
    {
        measureMembers();
        return fitted ? box.width * Math.abs(scale.x) : box.width;
    }

    /**
     * Gets the height of the group.
     * @return The height of the group.
     */
    override function get_height():Float
    {
        measureMembers();
        return fitted ? box.height * Math.abs(scale.y) : box.height;
    }

    /**
     * Changes the blend mode of every sprite in the group.
     * @param value The new blend mode.
     * @return The new blend mode.
     */
    override function set_blend(value:BlendMode):BlendMode
    {
        for (member in members)
            member.blend = value;

        return super.set_blend(value);
    }

    /**
     * Destroys the group and every sprite in it.
     */
    override function destroy():Void
    {
        for (member in members.copy())
            member.destroy();

        super.destroy();
    }
}
