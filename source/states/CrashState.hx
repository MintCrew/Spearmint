package states;

import haxe.ui.containers.dialogs.Dialog;

import backend.Main;

import mint.Mint;

import mint.scenes.MintState;

import ui.framework.UIFramework;

/**
 * The state that shows when the game crashes.
 */
class CrashState extends MintState
{
    /**
     * The error message.
     */
    var message:String;

    /**
     * The call stack of the error.
     */
    var stack:String;

    /**
     * The dialog that shows the error.
     */
    var dialog:Dialog;

    /**
     * Sets up the error.
     * @param message The error message.
     * @param stack The call stack of the error.
     */
    public function new(message:String, stack:String)
    {
        super();

        this.message = message;
        this.stack = stack;
    }

    /**
     * Sets up the state and opens the dialog.
     */
    override function create():Void
    {
        super.create();

        resizable = true;
        bgColor = 0xFF2D2D2D;

        dialog = cast UIFramework.buildComponent("CrashDialog");

        dialog.findComponent("messageLabel").text = message;
        dialog.findComponent("stackLabel").text = stack;

        dialog.onDialogClosed = (event) ->
        {
            if (event.button == "Restart")
                Mint.switchState(Main.initialState);
            else
                Sys.exit(0);
        };

        dialog.showDialog(false);
    }

    /**
     * Always keeps the dialog in the center of the screen.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);
        dialog.screenCenter();
    }
}
