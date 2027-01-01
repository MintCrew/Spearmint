package ui.framework;

import flixel.FlxG;

import flixel.math.FlxMath;

import haxe.ui.containers.windows.Window;
import haxe.ui.containers.windows.WindowManager;
import haxe.ui.containers.windows.WindowTitle;

import haxe.ui.events.MouseEvent;

/**
 * The backend class for managing every UI window.
 */
class UIWindowManager extends WindowManager
{
    /**
     * Keeps every window on the screen.
     */
    public function new()
    {
        super();
        FlxG.signals.preUpdate.add(keepOnScreen);
    }

    /**
     * Adds a window that can only be moved, minimized and closed.
     * @param window The window that gets added.
     */
    override function addWindow(window:Window):Void
    {
        window.collapsable = false;
        window.maximizable = false;

        window.unregisterEvents(MouseEvent.MOUSE_MOVE);
        super.addWindow(window);
    }

    /**
     * Toggles everything in a window except its title bar.
     * @param window The window that gets minimized.
     */
    override function minimizeWindow(window:Window):Void
    {
        window.minimized = !window.minimized;
        window.width = window.width;

        for (part in window.findComponent("windowWrapper").childComponents)
        {
            if (part is WindowTitle)
                continue;

            part.hidden = window.minimized;

            if (!window.autoHeight)
                window.height += window.minimized ? -part.height : part.height;
        }
    }

    /**
     * Disabled for now.
     */
    override function maximizeWindow(window:Window, activate:Bool = true):Void {}

    /**
     * Stops windows from fully going off the screen.
     */
    function keepOnScreen():Void
    {
        for (window in windows)
        {
            window.left = FlxMath.bound(window.left, 100 - window.width, FlxG.width - 50);
            window.top = FlxMath.bound(window.top, 0, FlxG.height - 50);
        }
    }
}
