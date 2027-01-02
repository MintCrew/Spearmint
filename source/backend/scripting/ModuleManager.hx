package backend.scripting;

import flixel.FlxG;

import insanity.backend.Interp;

import lime.app.Application;

import backend.caching.Cache;

import states.CrashState;

/**
 * The backend class for managing every module.
 *
 * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/modding/module/ModuleHandler.hx
 */
class ModuleManager
{
    /**
     * Whether the modules should be reloaded on the next state switch or not.
     */
    public static var shouldReload:Bool = true;

    /**
     * Every loaded module sorted by their priority.
     */
    static var modules:Array<Module> = [];

    /**
     * Sets up every module callback.
     */
    public static function init():Void
    {
        FlxG.signals.preStateSwitch.add(() ->
        {
            if (!shouldReload)
                return;

            shouldReload = false;
            callModules((module) -> module.onDestroy());

            ScriptManager.load();
            modules = [];

            for (script in ScriptManager.getClasses("modules"))
            {
                if (script.instanceClass != Module)
                    continue;

                try
                {
                    var module:Module = script.typeCreateInstance([]);

                    module.name ??= script.name;
                    modules.push(module);
                }
                catch (exception)
                {
                    @:privateAccess
                    {
                        ScriptManager.printError(exception.message, Interp.accessingInterp.posInfos());
                    }
                }
            }

            sortModules();
            callModules((module) -> module.onCreate());
        });

        FlxG.signals.preStateCreate.add((state) -> callModulesInState((module) -> Cache.preload(module.onStatePreload(cast state) ?? [])));
        FlxG.signals.postStateSwitch.add(() -> callModulesInState((module) -> module.onStateCreate(cast FlxG.state)));
        FlxG.signals.postUpdate.add(() -> callModulesInState((module) -> module.onUpdate(FlxG.elapsed)));

        Application.current.onExit.add((code) -> callModules((module) -> module.onDestroy()));
    }

    /**
     * Sorts every module by their priority.
     */
    public static function sortModules():Void
    {
        modules.sort((first, second) -> first.priority - second.priority);
    }

    /**
     * Gets a module by its name.
     * @param name The name of the module.
     * @return The module itself.
     */
    public static function getModule(name:String):Module
    {
        return modules.find((module) -> module.name == name);
    }

    /**
     * Calls a function on every active module.
     * @param call The function that gets called with each module.
     */
    static function callModules(call:Module->Void):Void
    {
        for (module in modules.copy())
        {
            if (module.active)
                call(module);
        }
    }

    /**
     * Calls a function on every active module, except when the game crashed.
     * @param call The function that gets called with each module.
     */
    static function callModulesInState(call:Module->Void):Void
    {
        if (!(FlxG.state is CrashState))
            callModules(call);
    }
}
