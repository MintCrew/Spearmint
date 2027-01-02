package backend.scripting;

import flixel.FlxBasic;
import flixel.FlxG;

import haxe.Log;
import haxe.PosInfos;

import haxe.io.Path;

import insanity.Config;
import insanity.Environment;
import insanity.Module as ScriptFile;

import insanity.backend.Exception.InterpException;
import insanity.backend.Exception.ParserException;
import insanity.backend.Expr.ModuleDecl;
import insanity.backend.Interp;

import insanity.backend.types.Scripted.IInsanityType;
import insanity.backend.types.Scripted.InsanityDummyClass;
import insanity.backend.types.Scripted.InsanityScriptedClass;

import insanity.tools.Printer;

import backend.caching.Cache;

/**
 * The backend class for loading scripts.
 */
class ScriptManager
{
    /**
     * Every loaded script file by its path and the last time its been modified.
     */
    static var scripts:Map<String, ScriptFile> = [];

    /**
     * Every script class that can be used.
     */
    static var classes:Array<InsanityScriptedClass> = [];

    /**
     * Every error that has been printed.
     */
    static var errors:Array<String> = [];

    /**
     * Functions that every script can use.
     */
    static var globalFunctions:Map<String, Dynamic> =
    [
        "getModule" => ModuleManager.getModule,

        "add" => (object:FlxBasic) -> FlxG.state.add(object),
        "insert" => (index:Int, object:FlxBasic) -> FlxG.state.insert(index, object),
        "remove" => (object:FlxBasic, ?splice:Bool = false) -> FlxG.state.remove(object, splice)
    ];

    /**
     * Blocks every class scripts shouldn't use.
     *
     * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/modding/PolymodHandler.hx
     */
    public static function init():Void
    {
        var types:Array<String> =
        [
            "cpp.Lib", "flixel.util.FlxSave", "haxe.Unserializer", "lime.system.CFFI", "lime.system.System", "lime.utils.AssetLibrary", "lime.utils.Assets",
            "openfl.Lib", "openfl.desktop.NativeProcess", "openfl.filesystem.File", "openfl.system.ApplicationDomain", "openfl.utils.Assets"
        ];

        for (name in ["sys", "lime.net", "openfl.net"])
            Config.blacklist[ByPackage(true)].set(name, true);

        for (name in types)
            Config.blacklist[ByType].set(name, true);

        // https://shorturl.at/6KZ3X
        Config.typeProxy.set("Sys", InsanityDummyClass);
        
        Config.argumentOverflow = true;
    }

    /**
     * Loads every script file. Files that haven't been modified get skipped.
     */
    public static function load():Void
    {
        var oldScripts:Map<String, ScriptFile> = scripts;
        var needsRestart:Bool = errors.length > 0;

        var loadedScripts:Int = 0;
        var reloadedScripts:Int = 0;
        var recycledScripts:Int = 0;

        scripts = [];
        errors = [];

        for (name in Cache.readDirectoryRecursive("scripts"))
        {
            if (Path.extension(name) != "hx")
                continue;

            var scriptPath:String = 'scripts/$name';
            var scriptKey:String = '${Cache.resolve(scriptPath)} ${Cache.modified(scriptPath)}';

            if (oldScripts.exists(scriptKey))
            {
                scripts.set(scriptKey, oldScripts.get(scriptKey));
                recycledScripts++;

                continue;
            }

            var script:ScriptFile = new ScriptFile("", Path.withoutDirectory(Path.withoutExtension(name)), [], scriptPath);
            script.pack = Path.directory(scriptPath).split("/");

            if (!["classes", "modules"].contains(script.pack[1]))
                continue;

            script.onParsingError = (exception) ->
            {
                if (exception is ParserException)
                {
                    var error:ParserException = cast exception;
                    printError(Printer.errorToString(error.e), cast {fileName: scriptPath, lineNumber: error.line});
                }
                else
                    printError(exception.message, cast {fileName: scriptPath, lineNumber: 1});
            };

            script.onProgramError = (exception) -> printError(exception.message, script.interp.posInfos());

            script.onTypeError = (exception, type) ->
            {
                var declaration:ModuleDecl = script.decls.find((declaration) -> declaration.d.getParameters()[0].name == type.name);
                printError(exception.message, cast {fileName: scriptPath, lineNumber: declaration?.pos.line ?? 1});
            };

            script.parse(Cache.getText(scriptPath));

            if (script.decls.length == 0)
                continue;

            if (oldScripts.find((oldScript) -> oldScript.origin == scriptPath) == null)
                loadedScripts++;
            else
                reloadedScripts++;

            scripts.set(scriptKey, script);
            needsRestart = true;
        }

        trace('$loadedScripts scripts loaded, $reloadedScripts scripts reloaded, $recycledScripts scripts recycled', "scripting", false);

        if(!needsRestart && scripts.count() == oldScripts.count())
            return;

        classes = [];

        for (script in scripts)
        {
            script.started = false;
            script.types.clear();

            for (declaration in script.decls)
            {
                var type:IInsanityType = script.loadType(declaration);

                if (type != null)
                    script.types.set(type.path, type);
            }

            for (type in script.types)
            {
                if (type is InsanityScriptedClass)
                    classes.push(cast type);
            }
        }

        for (type in classes)
        {
            type.onExpressionError = (exception, field, ?expression) ->
            {
                type.failed = true;
                printError(exception.message, type.interp.posInfos());
            };

            type.onInstanceError = (exception, name, ?instance) ->
            {
                @:privateAccess
                {
                    var interp:Interp = Interp.accessingInterp;

                    if (exception is InterpException && cast(exception, InterpException).customStack == instance.__interp.stack)
                        interp = instance.__interp;

                    var infos:PosInfos = interp.posInfos();

                    printError(exception.message, infos.lineNumber == 0 ? cast {fileName: type.module.origin, lineNumber: 1} : infos);
                }

                if (instance is Module)
                    cast(instance, Module).active = false;
            };
        }

        new Environment(scripts.array()).start();
        classes = classes.filter((type) -> type.module.started && !type.failed);

        for (type in classes)
        {
            for (name => globalFunction in globalFunctions)
            {
                if (!Type.getInstanceFields(type.instanceClass).contains(name))
                    type.interp.variables.set(name, globalFunction);
            }

            type.safe = true;
        }

        classes.sort((first, second) -> Reflect.compare(first.name, second.name));
    }

    /**
     * Gets every script class inside a folder.
     * @param folder The name of the folder.
     * @return The classes in alphabetical order.
     */
    public static function getClasses(folder:String):Array<InsanityScriptedClass>
    {
        return classes.filter((type) -> type.pack[1] == folder);
    }

    /**
     * Prints a script error. The same error only gets printed once.
     * @param message The error message.
     * @param infos The file and line the error happened in.
     * @return The error message including the file and line.
     */
    public static function printError(message:String, infos:PosInfos):String
    {
        // actually tell them that something is null cmon
        if (message.startsWith("Invalid access to field "))
            message = 'Cannot use "${message.split(" ").pop()}" on a null object';

        var errorTxt:String = '${infos.fileName}:${infos.lineNumber} $message';

        // prevents errors getting spammed in update loops for example
        if (!errors.contains(errorTxt))
        {
            errors.push(errorTxt);

            infos.customParams = ["error"];
            Log.trace(message, infos);
        }

        return errorTxt;
    }
}
