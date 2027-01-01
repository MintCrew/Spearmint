package mint.motion;

import flixel.FlxG;

import flixel.tweens.FlxTween;

/**
 * A group that plays multiple tweens at the same time or one after another.
 */
@:access(flixel.tweens)
class MintTweenGroup extends FlxTween
{
    /**
     * Every tween that hasn't finished yet.
     */
    var tweens:Array<FlxTween> = [];

    /**
     * Whether the tweens play one after another or not.
     */
    var chained:Bool = false;

    /**
     * Sets up the tweens and plays them.
     * @param tweens The tweens that get played.
     * @param chained Whether the tweens should play one after another or not.
     * @param onComplete The function that gets called when every tween finishes.
     */
    public function new(tweens:Array<FlxTween>, chained:Bool, ?onComplete:Void->Void)
    {
        super(onComplete == null ? null : {onComplete: (_) -> onComplete()});

        this.tweens = tweens;
        this.chained = chained;

        duration = Math.POSITIVE_INFINITY;

        manager.add(this);
        start();

        FlxG.signals.postUpdate.add(checkTweens);
    }

    /**
     * Pauses or resumes the tweens.
     * @param value Whether the tweens should be playing or not.
     * @return Whether the tweens are playing or not.
     */
    override function set_active(value:Bool):Bool
    {
        for (tween in tweens)
            tween.active = value && (!chained || tween == tweens[0]);

        return super.set_active(value);
    }

    /**
     * Checks which tweens have finished and plays the next one if they're chained.
     */
    function checkTweens():Void
    {
        if (manager == null)
            return;

        var ended:Array<FlxTween> = tweens.filter((tween) -> !manager._tweens.contains(tween));

        if (ended.length == 0 && tweens.length > 0)
            return;

        tweens = tweens.filter((tween) -> !ended.contains(tween));

        if (chained && ended.exists((tween) -> tween.executions == 0))
            cancelChain();
        else if (tweens.length == 0)
            finish();
        else if (chained)
            tweens[0].active = active;
    }

    /**
     * Stops every tween in the group.
     */
    override function cancel():Void
    {
        for (tween in tweens)
            tween.cancelChain();

        super.cancel();
    }

    /**
     * Destroys the group and stops checking its tweens.
     */
    override function destroy():Void
    {
        FlxG.signals.postUpdate.remove(checkTweens);
        super.destroy();
    }
}
