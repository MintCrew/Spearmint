package ui.overlay;

import cpp.vm.Gc;

import flixel.FlxG;

import flixel.math.FlxMath;
import flixel.util.FlxStringUtil;

import haxe.Timer;

import openfl.events.Event;

import openfl.text.TextField;
import openfl.text.TextFormat;

/**
 * Displays debug information.
 * This is definitely getting remade in due time!
 */
class DebugDisplay extends TextField
{
    /**
     * The time of every frame from the last second.
     */
    var frames:Array<Float> = [];

    /**
     * Sets up the text's position and font.
     */
    public function new()
    {
        super();

        x = 10;
        y = 10;

        defaultTextFormat = new TextFormat("_sans", 12, 0xFFFFFF);
        autoSize = LEFT;

        selectable = false;
        mouseEnabled = false;

        addEventListener(Event.ENTER_FRAME, update);
    }

    /**
     * Updates the debug information every frame.
     * @param event The enter frame event.
     */
    function update(event:Event):Void
    {
        var time:Float = Timer.stamp();
        frames.push(time);

        while (frames[0] < time - 1)
            frames.shift();

        var fps:Int = FlxMath.minInt(frames.length, FlxG.drawFramerate);
        var memory:String = FlxStringUtil.formatBytes(Gc.memInfo64(Gc.MEM_INFO_USAGE));

        text = 'FPS: $fps • GC: $memory';

        // fixes a memory leak with openfl textfields
        @:privateAccess
        {
            __textEngine.__shapeCache.__shortWordMap.clear();
        }
    }
}
