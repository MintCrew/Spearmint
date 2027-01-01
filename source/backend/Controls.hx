package backend;

import flixel.FlxG;

/**
 * An input. Yeah.
 */
class Input
{
    /**
     * Checks if in the input has just been pressed.
     */
    public var pressed(get, never):Bool;

    function get_pressed():Bool
    {
        return FlxG.keys.anyJustPressed(Configs.get(name));
    }

    /**
     * Checks if the input is currently being held.
     */
    public var held(get, never):Bool;

    function get_held():Bool
    {
        return FlxG.keys.anyPressed(Configs.get(name));
    }

    /**
     * Checks if the input has just been released.
     */
    public var released(get, never):Bool;

    function get_released():Bool
    {
        return FlxG.keys.anyJustReleased(Configs.get(name));
    }

    /**
     * The name of the input.
     */
    var name:String;

    /**
     * Sets up an input's name.
     * @param name The name of the input.
     */
    public function new(name:String)
    {
        this.name = name;
    }
}

/**
 * Simple controller for UI and sound tray inputs.
 */
class Controls
{
    /**
     * The LEFT input for UI navigation.
     */
    public static var uiLeft:Input = new Input("uiLeft");

    /**
     * The DOWN input for UI navigation.
     */
    public static var uiDown:Input = new Input("uiDown");

    /**
     * The UP input for UI navigation.
     */
    public static var uiUp:Input = new Input("uiUp");

    /**
     * The RIGHT input for UI navigation.
     */
    public static var uiRight:Input = new Input("uiRight");

    /**
     * The ACCEPT input for UI navigation.
     */
    public static var accept:Input = new Input("accept");

    /**
     * The BACK input for UI navigation.
     */
    public static var back:Input = new Input("back");

    /**
     * The input used for increasing the game's global volume.
     */
    public static var volumeUp:Input = new Input("volumeUp");

    /**
     * The input used for decreasing the game's global volume.
     */
    public static var volumeDown:Input = new Input("volumeDown");

    /**
     * The input used for toggle muting the game's global volume.
     */
    public static var volumeMute:Input = new Input("volumeMute");
}
