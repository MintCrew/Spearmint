package ui.framework;

import flixel.FlxG;

import flixel.text.FlxInputText;
import flixel.text.FlxText;

import haxe.ui.RuntimeComponentBuilder;
import haxe.ui.Toolkit;

import haxe.ui.actions.ActionManager;

import haxe.ui.backend.flixel.CursorHelper;

import haxe.ui.components.Button;

import haxe.ui.containers.windows.WindowManager;

import haxe.ui.core.Component;
import haxe.ui.core.Screen;

import haxe.ui.dragdrop.DragManager;

import haxe.ui.events.ValidationEvent;

import haxe.ui.focus.FocusManager;

import haxe.ui.styles.animation.util.Actuator;

import haxe.ui.validation.ValidationManager;

import mint.data.MintXML;

/**
 * The backend class for setting up HaxeUI.
 */
class UIFramework
{
    /**
     * Initializes HaxeUI, sets the theme and applies some fixes.
     */
    public static function init():Void
    {
        @:privateAccess
        {
            WindowManager._instance = new UIWindowManager();
        }

        Toolkit.init();

        Toolkit.theme = "spearmint";
        Toolkit.autoScale = false;

        CursorHelper.useCustomCursors = false;
        FocusManager.instance.autoFocus = false;

        ValidationManager.instance.registerEvent(ValidationEvent.STOP, (event) ->
        {
            for (component in Screen.instance.rootComponents)
                component.walkComponents(clearTextCache);
        });

        FlxG.signals.preStateSwitch.add(() ->
        {
            WindowManager.instance.reset();

            // cleaaaannup
            @:privateAccess
            {
                DragManager.instance._dragComponents.clear();
                DragManager.instance._mouseTargetToDragTarget.clear();

                ButtonGroups.instance._groups.clear();
                ActionManager.instance._events = null;

                Actuator.frameCallbacks.resize(0);
            }
        });

        FlxG.signals.preUpdate.add(() ->
        {
            var typing:Bool = FlxInputText.globalManager.focus != null;

            if(typing && FlxG.keys.enabled)
                FlxG.keys.reset();

            FlxG.keys.enabled = !typing;
        });
    }

    /**
     * Builds a component from a given XML file.
     * Call this in your code to load additional components at runtime.
     * @param name The name of the file inside "data/ui".
     * @return The component itself.
     *
     * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/ui/haxeui/HaxeUISubState.hx
     */
    public static function buildComponent(name:String):Component
    {
        return RuntimeComponentBuilder.fromString(new MintXML('data/ui/$name').data.toString());
    }

    /**
     * Clears every word that a component's text keeps in the memory.
     * @param component The component with the text.
     * @return Always true so the rest of the components get cleared too.
     */
    static function clearTextCache(component:Component):Bool
    {
        if (component.hasTextDisplay())
        {
            var text:FlxText = component.getTextDisplay().tf;

            @:privateAccess
            {
                text.textField.__textEngine.__shapeCache.__shortWordMap.clear();
                text.textField.__textEngine.__shapeCache.__longWordMap.clear();
            }
        }

        return true;
    }
}
