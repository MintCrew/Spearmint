package backend;

import cpp.vm.Gc;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxSprite;
import flixel.FlxState;

import flixel.math.FlxPoint;
import flixel.math.FlxRect;

import flixel.util.FlxDestroyUtil;

import haxe.CallStack;
import haxe.Timer;

import insanity.backend.Interp;

import lime.app.Application;

import lime.math.Rectangle;

import lime.media.AudioManager;

import lime.system.System;

import lime.ui.KeyCode;
import lime.ui.Window;

import openfl.Lib;

import openfl.display.Sprite;

import openfl.display3D.textures.TextureBase;

import openfl.events.UncaughtErrorEvent;

import backend.caching.Cache;

import backend.modding.ModManager;

import backend.native.Console;
import backend.native.Memory;

import backend.scripting.ModuleManager;
import backend.scripting.ScriptManager;

import backend.utils.WindowUtil;

import mint.audio.MintSound;

import mint.cameras.MintCameraFrontEnd;

import mint.scenes.MintState;

import states.CrashState;
import states.PlayState;

import ui.framework.UIFramework;

import ui.overlay.DebugDisplay;
import ui.overlay.SoundTray;

/**
 * The Main class. All of the initial logic goes here.
 */
class Main extends Sprite
{
    /**
     * The first state that gets loaded when the application gets opened.
     */
    public static var initialState:Void->FlxState = PlayState.new;

    /**
     * The amount of memory that was used after the last cleanup.
     */
    var usedMemory:Float = 0;

    /**
     * Loads all configs and sets the renderer.
     */
    static function __init__():Void
    {
        Configs.load();
        Sys.putEnv("SDL_LIME_BGFX_RENDERER", Configs.get("renderer"));
    }

    /**
     * Initializes backend classes, sets up the window, crash handler, caching, sound tray and loads the initial state.
     */
    public function new():Void
    {
        super();

        Sys.setCwd(System.applicationDirectory);

        FlxSprite.defaultAntialiasing = true;

        Tracing.init();
        UIFramework.init();
        ModManager.init();
        ScriptManager.init();
        ModuleManager.init();

        var switching:Bool = false;

        Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, (event) ->
        {
            event.preventDefault();

            if (FlxG.state is CrashState && FlxG.state.exists)
                return;

            var message:String = Std.string(event.error);
            var stack:String = CallStack.toString(CallStack.exceptionStack(true)).trim();

            if (stack.contains("insanity.backend.Interp"))
            {
                @:privateAccess
                {
                    message = ScriptManager.printError(message, Interp.accessingInterp.posInfos());
                }
            }
            else
                trace('$message\n$stack', "error");

            for (sound in MintSound.sounds.copy())
                sound.destroy();

            @:privateAccess
            {
                FlxG.game._nextState = () -> new CrashState(message, stack);

                if (switching)
                {
                    var members:Array<FlxBasic> = FlxG.state.members;

                    FlxG.game._state = new FlxState();
                    FlxDestroyUtil.destroyArray(members);
                }
            }
        });

        FlxG.signals.preStateSwitch.add(() ->
        {
            switching = true;
            Cache.used.clear();

            for (sound in MintSound.sounds.copy())
            {
                if (!sound.persist)
                    sound.destroy();
            }
        });

        FlxG.signals.preStateCreate.add((state) ->
        {
            Cache.preload(Cache.initialAssets);

            if (state is MintState)
                Cache.preload(cast(state, MintState).preload());
        });

        FlxG.signals.postStateSwitch.add(() ->
        {
            switching = false;
            Cache.clearUnused();

            @:privateAccess
            {
                FlxCamera._storageTilesHead = null;

                FlxRect._pool.clear();
                FlxBasePoint.pool.clear();
            }

            Application.current.window.onRender.add((context) -> clearMemory(), true);
        });

        FlxG.signals.focusLost.add(() ->
        {
            if (FlxG.autoPause)
                AudioManager.suspend();
        });

        FlxG.signals.focusGained.add(AudioManager.resume);

        FlxG.signals.preUpdate.add(() ->
        {
            for (sound in MintSound.sounds.copy())
            {
                if (MintSound.sounds.contains(sound))
                    sound.update(FlxG.elapsed);
            }

            if (Controls.volumeMute.pressed)
                FlxG.sound.toggleMuted();
            else if (Controls.volumeUp.pressed)
                SoundTray.changeVolume(0.1);
            else if (Controls.volumeDown.pressed)
                SoundTray.changeVolume(-0.1);

            if (FlxG.keys.justPressed.F2)
                Console.toggleConsole();
        });

        FlxG.signals.postUpdate.add(() ->
        {
            if (Gc.memInfo64(Gc.MEM_INFO_USAGE) > usedMemory + 10 * Math.pow(1024, 2))
                clearGC();
        });

        var ratio:Array<Int> = [16, 9];
        var window:Window = Application.current.window;
        var screen:Rectangle = window.display.bounds;

        var scale:Float = Math.min(Math.min(screen.width, 1280) / ratio[0], Math.min(screen.height - 80, 720) / ratio[1]);

        window.resize(Math.round(ratio[0] * scale), Math.round(ratio[1] * scale));
        window.move(Math.round(screen.x + (screen.width - window.width) / 2), Math.round(screen.y + (screen.height - window.height) / 2));

        var gameScale:Float = Math.min(1280 / ratio[0], 720 / ratio[1]);
        var gameWidth:Int = Math.round(ratio[0] * gameScale);
        var gameHeight:Int = Math.round(ratio[1] * gameScale);


        var framerate:Int = Configs.get("framerate") ?? 60;
        var game:FlxGame = new FlxGame(gameWidth, gameHeight, initialState, framerate, framerate, true);

        @:privateAccess
        {
            FlxG.cameras = new MintCameraFrontEnd();
            game._customSoundTray = SoundTray;
        }

        addChild(game);
        addChild(new DebugDisplay());

        var focused:Bool = true;
        var resizeTimer:Timer = null;

        window.onFocusIn.add(() -> focused = true);
        window.onFocusOut.add(() -> focused = false);

        FlxG.signals.gameResized.add((width, height) ->
        {
            if (switching)
                return;

            @:privateAccess
            {
                game.onFocusLost(null);
                game.draw();
            }

            FlxG.stage.frameRate = 0;

            resizeTimer?.stop();
            resizeTimer = Timer.delay(() ->
            {
                @:privateAccess
                {
                    if (focused)
                        game.onFocus(null);
                    else
                        game.onFocusLost(null);
                }

                clearMemory();
            }, 250);
        });

        #if linux
        WindowUtil.changeIcon("icon");
        #end

        // fixes the crash notif after you close the window on mac idk why
        #if mac
        Application.current.onExit.add((code) -> Sys.exit(code), false, -1);

        window.onKeyDown.add((key, modifier) ->
        {
            if (key == KeyCode.Q && modifier.metaKey)
                window.close();
        });
        #end

        FlxG.autoPause = true;
        FlxG.fixedTimestep = false;

        FlxG.mouse.useSystemCursor = true;
        FlxG.inputs.resetOnStateSwitch = false;

        FlxG.sound.volumeUpKeys = [];
        FlxG.sound.volumeDownKeys = [];
        FlxG.sound.muteKeys = [];
    }

    /**
     * Clears all of the unused memory.
     */
    function clearMemory():Void
    {
        @:privateAccess
        {
            TextureBase.__bgfxBlankTexture = null;
        }

        clearGC();
        Memory.trim();
    }

    /**
     * Runs the garbage collector.
     */
    function clearGC():Void
    {
        Gc.run(true);
        usedMemory = Gc.memInfo64(Gc.MEM_INFO_USAGE);
    }
}
