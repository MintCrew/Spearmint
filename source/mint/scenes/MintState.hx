package mint.scenes;

import flixel.FlxG;
import flixel.FlxState;

import flixel.system.scaleModes.RatioScaleMode;
import flixel.system.scaleModes.StageSizeScaleMode;

/**
 * The base class for a state.
 */
class MintState extends FlxState
{
    /**
     * Toggles the letterbox.
     */
    public var resizable(default, set):Bool = false;

    function set_resizable(value:Bool):Bool
    {
        resizable = value;

        FlxG.scaleMode = resizable ? new StageSizeScaleMode() : new RatioScaleMode();
        FlxG.camera.setSize(FlxG.width, FlxG.height);

        return resizable;
    }

    /**
     * Gets every asset that should be preloaded before the state gets created.
     * @return The paths of the files without the extension or folders.
     */
    public function preload():Array<String>
    {
        return [];
    }

    /**
     * Updates the state and resets it when F5 gets pressed.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (FlxG.keys.justPressed.F5)
            FlxG.resetState();
    }

    /**
     * Resizes the camera to match the window if the state is resizable.
     * @param width The new width of the window.
     * @param height The new height of the window.
     */
    override function onResize(width:Int, height:Int):Void
    {
        super.onResize(width, height);

        if (resizable)
            FlxG.camera.setSize(FlxG.width, FlxG.height);
    }

    /**
     * Destroys the state.
     */
    override function destroy():Void
    {
        resizable = false;
        super.destroy();
    }
}
