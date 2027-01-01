package mint.scenes;

import flixel.FlxG;
import flixel.FlxSubState;

import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

import mint.audio.MintSound;

/**
 * The base class for a substate.
 */
class MintSubState extends FlxSubState
{
    /**
     * Whether the state behind the substate should be paused or not.
     */
    public var freezeParent:Bool = true;

    /**
     * Whether the state behind the substate should be drawn or not.
     */
    public var drawParent:Bool = true;

    /**
     * The manager of every paused tween.
     */
    public var pausedTweens(default, null):FlxTweenManager;

    /**
     * The manager of every paused timer.
     */
    public var pausedTimers(default, null):FlxTimerManager;

    /**
     * Every sound that gets paused.
     */
    public var pausedSounds(default, null):Array<MintSound> = [];

    /**
     * Sets up the substate and pauses the state behind it.
     */
    override function create():Void
    {
        super.create();
        
        _parentState.persistentUpdate = !freezeParent;
        _parentState.persistentDraw = drawParent;

        if (!freezeParent)
            return;

        pausedTweens = FlxTween.globalManager;
        pausedTimers = FlxTimer.globalManager;
        pausedSounds = MintSound.sounds.filter((sound) -> sound.playing);

        pausedTweens.active = false;
        pausedTimers.active = false;

        FlxTween.globalManager = FlxG.plugins.addPlugin(new FlxTweenManager());
        FlxTimer.globalManager = FlxG.plugins.addPlugin(new FlxTimerManager());

        MintSound.pauseGroup(pausedSounds);
    }

    /**
     * Destroys the substate and resumes everything that was paused.
     */
    override function destroy():Void
    {
        super.destroy();

        if (pausedTweens == null)
            return;

        FlxG.plugins.remove(FlxTween.globalManager).destroy();
        FlxG.plugins.remove(FlxTimer.globalManager).destroy();

        FlxTween.globalManager = pausedTweens;
        FlxTimer.globalManager = pausedTimers;

        pausedTweens.active = true;
        pausedTimers.active = true;

        MintSound.playGroup(pausedSounds.filter((sound) -> MintSound.sounds.contains(sound)));
    }
}
