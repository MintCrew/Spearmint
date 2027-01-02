package mint.scenes;

import flixel.FlxG;
import flixel.FlxState;

import flixel.system.scaleModes.RatioScaleMode;
import flixel.system.scaleModes.StageSizeScaleMode;

import backend.Constants;

import backend.macros.GitMacro;

import mint.Mint;

import mint.graphics.MintText;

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
     * The text that shows engine info when in developer mode.
     */
    var versionText:MintText;

    /**
     * Gets every asset that should be preloaded before the state gets created.
     * @return The paths of the files without the extension or folders.
     */
    public function preload():Array<String>
    {
        return [];
    }

    /**
     * Sets up the version text, if developer mode is on.
     */
    override function create():Void
    {
        super.create();

        if (!Constants.DEVELOPER_MODE)
            return;

        versionText = new MintText();
        versionText.size = 9;
        versionText.loadFont("vcr");

        versionText.text = 'v${Constants.ENGINE_VERSION} (API: v${Constants.API_VERSION}) ${GitMacro.getLatestCommit()}'.trim();
        versionText.borderSize = 1.5;
        versionText.alpha = 0.5;

        versionText.scrollFactor.set();
        versionText.zoomFactor = 0;
        versionText.angleFactor = 0;
    }

    /**
     * Updates the state and resets it when F5 gets pressed.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (FlxG.keys.justPressed.F5)
            Mint.resetState();
    }

    /**
     * Draws the state and the version text above everything else.
     */
    override function draw():Void
    {
        super.draw();

        if (versionText == null)
            return;

        versionText.x = FlxG.width - versionText.width - 10;
        versionText.y = FlxG.height - versionText.height - 5;

        versionText.camera = FlxG.cameras.list[FlxG.cameras.list.length - 1];
        versionText.draw();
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

        versionText?.destroy();
        super.destroy();
    }
}
