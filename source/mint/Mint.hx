package mint;

import flixel.FlxG;

import flixel.util.typeLimit.NextState;

import mint.scenes.MintSubState;

/**
 * A global class with a bunch of helper functions.
 */
class Mint
{
    /**
     * Switches to a new state.
     * @param state The function that creates the state.
     */
    public static function switchState(state:NextState):Void
    {
        FlxG.switchState(state);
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
