package backend.scripting;

import mint.scenes.MintState;

/**
 * The base class for a module.
 *
 * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/modding/module/Module.hx
 */
class Module
{
    /**
     * The name of the module. Uses the class name by default.
     */
    public var name:String;

    /**
     * Whether the module is active or not. Inactive modules don't get called at all.
     */
    public var active:Bool = true;

    /**
     * The order the modules get called in. Lower numbers have higher priority.
     */
    public var priority(default, set):Int = 1000;

    function set_priority(value:Int):Int
    {
        priority = value;
        ModuleManager.sortModules();

        return priority;
    }

    /**
     * Sets up the name of the module.
     * @param name The name other scripts can access the module with.
     */
    public function new(?name:String)
    {
        this.name = name;
    }

    /**
     * Function that gets called once when the module initially gets loaded.
     */
    public function onCreate():Void {}

    /**
     * Gets every asset that should be preloaded before a state gets created.
     * @param state The state that's about to be created.
     * @return The paths of the files or folders, without extensions.
     */
    public function onStatePreload(state:MintState):Array<String>
    {
        return [];
    }

    /**
     * Function that gets called after a state has been created.
     * @param state The state that was created.
     */
    public function onStateCreate(state:MintState):Void {}

    /**
     * Function that gets called every frame.
     * @param elapsed The time since the last frame in seconds.
     */
    public function onUpdate(elapsed:Float):Void {}

    /**
     * Function that gets called when the modules get reloaded or when the game closes.
     */
    public function onDestroy():Void {}
}
