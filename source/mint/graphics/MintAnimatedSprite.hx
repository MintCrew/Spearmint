package mint.graphics;

import animate.FlxAnimateController.FlxAnimateAnimation;
import animate.FlxAnimateFrames;
import animate.internal.Timeline;

import flixel.FlxCamera;

import flixel.animation.FlxAnimation;

import flixel.graphics.frames.FlxFrame;
import flixel.graphics.frames.FlxFramesCollection;
import flixel.graphics.frames.FlxTileFrames;

import flixel.math.FlxMatrix;
import flixel.math.FlxPoint;
import flixel.math.FlxRect;

import haxe.io.Path;

import backend.caching.Cache;

/**
 * The data of any type of animation.
 */
typedef AnimationData =
{
    /**
     * The name of the animation.
     */
    var name:String;

    /**
     * The prefix of the animation's frames.
     */
    var ?prefix:String;

    /**
     * The specific frames of the animation.
     */
    var ?indices:Array<Int>;

    /**
     * The offsets of the animation.
     */
    var ?offsets:Array<Int>;

    /**
     * The framerate of the animation.
     */
    var ?fps:Int;

    /**
     * Whether the animation should loop or not.
     */
    var ?looped:Bool;
}

/**
 * A sprite class with animations.
 */
class MintAnimatedSprite extends MintSprite
{
    /**
     * The frames of the main sheet.
     */
    var sheet:FlxFramesCollection;

    /**
     * The frames of every added source sheet.
     */
    var sources:Map<String, FlxFramesCollection> = [];

    /**
     * The name of the source every animation is from.
     */
    var owners:Map<String, String> = [];

    /**
     * The offsets of every animation.
     */
    var offsets:Map<String, FlxPoint> = [];

    /**
     * The bounds of the first added animation.
     */
    var box:FlxRect;

    /**
     * Whether the current animation stops any other animation from playing before it's finished.
     */
    var stapled:Bool = false;

    /**
     * Loads an image, a spritesheet or an atlas.
     * @param path The path of the file without the extension, or the path of the atlas' folder.
     * @param folder The folder the file is in.
     * @return The sprite itself.
     */
    override function load(path:String, ?folder:String = "images"):MintAnimatedSprite
    {
        changeFrames('$folder/$path', read('$folder/$path'));
        return this;
    }

    /**
     * Adds another source of an image, spritesheet or atlas to use animations from.
     * @param name The name of the source.
     * @param path The path of the file without the extension, or the path of the atlas' folder.
     * @param folder The folder the file is in.
     * @return The sprite itself.
     */
    public function addSource(name:String, path:String, ?folder:String = "images"):MintAnimatedSprite
    {
        if (sheet == null)
            trace('[$name] Load the main sheet first!', "warning");
        else if (sources.exists(name))
            trace('[$name] Source is already loaded!', "warning");
        else
            sources.set(name, read('$folder/$path'));

        return this;
    }

    /**
     * Removes a source and all of its animations.
     * @param name The name of the source.
     * @return The sprite itself.
     */
    public function removeSource(name:String):MintAnimatedSprite
    {
        var source:FlxFramesCollection = findSource(name);

        if (name == null || source == null)
            return this;

        for (key => owner in owners.copy())
        {
            if (owner == name)
                removeAnimation(key);
        }

        if (frames == source)
        {
            animation.curAnim = null;
            showSource(sheet);

            if (isAnimate)
            {
                timeline = library.timeline;
                anim.updateTimelineBounds();
            }
            else
                frame = sheet.frames[0];
        }

        sources.remove(name);
        Cache.releaseGraphic(source.parent);

        return this;
    }

    /**
     * Sets the frame size of a grid spritesheet.
     * @param width The width of a frame.
     * @param height The height of a frame.
     * @param source The name of a specific source.
     * @return The sprite itself.
     */
    public function setFrame(width:Float, height:Float, ?source:String):MintAnimatedSprite
    {
        var from:FlxFramesCollection = findSource(source);

        if (from == null)
            return this;

        var cells:FlxTileFrames = FlxTileFrames.fromGraphic(from.parent,  FlxPoint.get(width, height));

        if (source == null)
            frames = cells;
        else
            sources.set(source, cells);

        return this;
    }

    /**
     * Adds an animation and its offsets and automatically detects its type.
     * @param data The data of the animation.
     * @param source The name of a specific source.
     * @return The sprite itself.
     */
    public function addAnimation(data:AnimationData, ?source:String):MintAnimatedSprite
    {
        var from:FlxFramesCollection = findSource(source);

        if (from == null)
            return this;

        var shown:FlxFramesCollection = frames;
        var old:FlxAnimation = animation.getByName(data.name);

        var fps:Int = data.fps ?? 24;
        var looped:Bool = data.looped ?? false;

        showSource(from);

        if (isAnimate)
            addAtlasFrames(data, fps, looped);
        else
            addSheetFrames(data, fps, looped);

        var added:FlxAnimation = animation.getByName(data.name);

        if (added == old)
            trace('[${data.name}] No frames found in [${source ?? file}]!', "warning");
        else
        {
            owners.set(data.name, source);

            if (box == null)
            {
                var firstFrame:Int = added.frames[0];

                if (isAnimate)
                    box = cast(added, FlxAnimateAnimation).timeline.getBounds(firstFrame);
                else
                {
                    var frameSize:FlxPoint = from.frames[firstFrame].sourceSize;
                    box = FlxRect.get(0, 0, frameSize.x, frameSize.y);
                }

                resetFrame();
                resetSizeFromFrame();
                
                updateOrigin();
            }
        }

        showSource(shown);

        if (data.offsets != null)
            addOffset(data.name, data.offsets[0], data.offsets[1]);

        return this;
    }

    /**
     * Removes an animation and its offsets.
     * @param name The name of the animation.
     * @return The sprite itself.
     */
    public function removeAnimation(name:String):MintAnimatedSprite
    {
        if (animation.name == name)
            animation.curAnim = null;

        animation.remove(name);
        owners.remove(name);

        return removeOffset(name);
    }

    /**
     * Removes every animation and their offsets.
     * @return The sprite itself.
     */
    public function removeAnimations():MintAnimatedSprite
    {
        animation.curAnim = null;
        animation.destroyAnimations();

        owners.clear();
        box = null;

        return removeOffsets();
    }

    /**
     * Adds offsets to an animation.
     * @param name The name of the animation.
     * @param x The X offset.
     * @param y The Y offset.
     * @return The sprite itself.
     */
    public function addOffset(name:String, x:Float, y:Float):MintAnimatedSprite
    {
        offsets.set(name, FlxPoint.get(x, y));
        return this;
    }

    /**
     * Removes the offsets of an animation.
     * @param name The name of the animation.
     * @return The sprite itself.
     */
    public function removeOffset(name:String):MintAnimatedSprite
    {
        offsets.remove(name);
        return this;
    }

    /**
     * Removes the offsets of every animation.
     * @return The sprite itself.
     */
    public function removeOffsets():MintAnimatedSprite
    {
        offsets.clear();
        return this;
    }

    /**
     * Plays an animation.
     * @param name The name of the animation.
     * @param forced Whether the animation should restart if it's already playing or not.
     * @param stapled Whether other animations should be ignored until it's done or not.
     * @param reversed Whether the animation should play backwards or not.
     * @return The sprite itself.
     */
    public function playAnimation(name:String, forced:Bool = false, stapled:Bool = false, reversed:Bool = false):MintAnimatedSprite
    {
        if (!animation.exists(name))
        {
            trace('[$name] Animation is not found in [$file]!', "warning");
            return this;
        }

        if (this.stapled && !animation.finished)
            return this;

        this.stapled = stapled;

        showSource(findSource(owners.get(name)));
        animation.play(name, forced, reversed);

        return this;
    }

    /**
     * Finds a source by its name.
     * @param name The name of the source. Uses the main sheet if null.
     * @return The frames of the source.
     */
    function findSource(name:String):FlxFramesCollection
    {
        var source:FlxFramesCollection = name == null ? sheet : sources.get(name);

        if (source == null)
            trace('[${name ?? "main"}] Source is not found!', "warning");

        return source;
    }

    /**
     * Automatically detects the sheet type.
     * @param file The path of the file without the extension, or the path of the atlas' folder.
     * @return The frames of the file.
     */
    function read(file:String):FlxFramesCollection
    {
        var data:String = Cache.findFile(['$file/Animation.json', '$file.xml', '$file.json']);

        if (data == null)
            return Cache.getGraphic(file).imageFrame;

        if (data == '$file/Animation.json')
            return Cache.getAtlas(file);

        return Cache.getSheet(file, Path.extension(data));
    }

    /**
     * Removes every source and their animations.
     */
    function removeSources():Void
    {
        for (name in sources.copy().keys())
            removeSource(name);
    }

    /**
     * Switches the frames of the sprite to a source.
     * @param source The frames of the source.
     */
    function showSource(source:FlxFramesCollection):Void
    {
        @:bypassAccessor
        {
            frames = source;
        }

        isAnimate = source is FlxAnimateFrames;
        library = isAnimate ? cast source : null;
    }

    /**
     * Adds an animation from an image or a spritesheet.
     * @param data The data of the animation.
     * @param fps The framerate of the animation.
     * @param looped Whether the animation should loop or not.
     */
    function addSheetFrames(data:AnimationData, fps:Int, looped:Bool):Void
    {
        if (data.prefix == null)
            animation.add(data.name, data.indices, fps, looped);
        else if (data.indices != null)
            animation.addByIndices(data.name, data.prefix, data.indices, "", fps, looped);
        else
        {
            var numRegex:EReg = ~/^[0-9]+$/;
            var foundFrames:Array<FlxFrame> = frames.getAllByPrefix(data.prefix);

            foundFrames = foundFrames.filter((frame) -> numRegex.match(frame.name.substr(data.prefix.length)));
            FlxFrame.sort(foundFrames, data.prefix.length, 0, false);

            if (foundFrames.length > 0)
                animation.addByNames(data.name, [for (frame in foundFrames) frame.name], fps, looped);
            else
                animation.addByPrefix(data.name, data.prefix, fps, looped);
        }
    }

    /**
     * Adds an animation from an atlas.
     * @param data The data of the animation.
     * @param fps The framerate of the animation.
     * @param looped Whether the animation should loop or not.
     */
    function addAtlasFrames(data:AnimationData, fps:Int, looped:Bool):Void
    {
        if (data.prefix == null)
            anim.addByTimelineIndices(data.name, library.timeline, data.indices, fps, looped);
        else if (library.existsSymbol(data.prefix))
        {
            if (data.indices == null)
                anim.addBySymbol(data.name, data.prefix, fps, looped);
            else
                anim.addBySymbolIndices(data.name, data.prefix, data.indices, fps, looped);
        }
        else if (data.indices == null)
            anim.addByFrameLabel(data.name, data.prefix, fps, looped);
        else
            anim.addByFrameLabelIndices(data.name, data.prefix, data.indices, fps, looped);
    }

    /**
     * Changes the frames of the sprite and removes every source.
     * @param file The path of the new file.
     * @param frames The new frames.
     */
    override function changeFrames(file:String, frames:FlxFramesCollection):Void
    {
        removeSources();
        super.changeFrames(file, frames);
    }

    /**
     * Changes the main sheet and resets the animation data.
     * @param value The new frames.
     * @return The new frames.
     */
    override function set_frames(value:FlxFramesCollection):FlxFramesCollection
    {
        sheet = value;
        box = null;

        owners.clear();
        offsets.clear();

        return super.set_frames(value);
    }

    /**
     * Changes the current frame and keeps the size of the sprite the same.
     * @param value The new frame.
     * @return The new frame.
     */
    override function set_frame(value:FlxFrame):FlxFrame
    {
        super.set_frame(value);

        if (box != null)
        {
            frameWidth = Std.int(box.width);
            frameHeight = Std.int(box.height);
        }

        return value;
    }

    /**
     * Gets the space the sprite takes up.
     * @param rect The rectangle that gets changed. 
     * @param camera The camera the sprite gets drawn on.
     * @return The space the sprite takes up.
     */
    override function getScreenBounds(?rect:FlxRect, ?camera:FlxCamera):FlxRect
    {
        rect = (rect ?? FlxRect.get()).set(0, 0, _frame.sourceSize.x, _frame.sourceSize.y);

        _matrix.identity();
        prepareDrawMatrix(_matrix, camera ?? getDefaultCamera());

        return Timeline.applyMatrixToRect(rect, _matrix);
    }

    /**
     * Prepares the matrix the sprite gets drawn with and fixes the issue where offsets break when a sprite is flipped.
     * @param matrix The matrix that gets prepared.
     * @param camera The camera the sprite gets drawn on.
     */
    override function prepareDrawMatrix(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        if (box != null)
        {
            var position:FlxPoint = _point.set();

            if (isAnimate)
                position.set(_frame.frame.x - box.x, _frame.frame.y - box.y);

            if (flipX)
                position.x = box.width - position.x - _frame.sourceSize.x;

            if (flipY)
                position.y = box.height - position.y - _frame.sourceSize.y;

            matrix.translate(position.x, position.y);
        }

        super.prepareDrawMatrix(matrix, camera);
    }

    /**
     * Applies the offsets of the current animation and makes the sprite follow its group.
     * @param matrix The matrix of the sprite.
     * @param camera The camera the sprite gets drawn on.
     */
    override function followGroup(matrix:FlxMatrix, camera:FlxCamera):Void
    {
        if (animation.name != null && offsets.exists(animation.name))
        {
            var shift:FlxPoint = offsets.get(animation.name);
            matrix.translate(flipX ? shift.x : -shift.x, flipY ? shift.y : -shift.y);
        }

        super.followGroup(matrix, camera);
    }

    /**
     * Checks if an atlas should be drawn as one image.
     * @return Whether it should.
     */
    override function checkRenderTexture():Bool
    {
        return super.checkRenderTexture() || (isAnimate && useRenderTexture && colorTransform.alphaMultiplier != 1);
    }

    /**
     * Destroys the sprite and removes every source.
     */
    override function destroy():Void
    {
        removeSources();
        super.destroy();
    }
}
