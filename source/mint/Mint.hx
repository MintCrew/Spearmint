package mint;

import flixel.FlxG;

import flixel.util.typeLimit.NextState;

import backend.scripting.ModuleManager;

import mint.scenes.MintSubState;

/**
 * A global class with a bunch of helper functions.
 */
class Mint
{
    /**
     * Switches to a new state and reloads every module.
     * @param state The function that creates the state.
     */
    public static function switchState(state:NextState):Void
    {
        ModuleManager.shouldReload = true;
        FlxG.switchState(state);
    }

    /**
     * Resets the current state and reloads every module.
     */
    public static function resetState():Void
    {
        ModuleManager.shouldReload = true;
        FlxG.resetState();
    }

    /**
     * Opens a substate in the current state.
     * @param subState The substate that gets opened.
     */
    public static function openSubState(subState:MintSubState):Void
    {
        FlxG.state.openSubState(subState);
    }
}
