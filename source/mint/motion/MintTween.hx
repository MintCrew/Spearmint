package mint.motion;

import flixel.FlxG;

import flixel.math.FlxMath;

import flixel.tweens.FlxTween;
import flixel.tweens.misc.VarTween;

import flixel.util.FlxColor;

/**
 * A tween class that fixes some issues FlxTween had.
 */
@:access(flixel.tweens)
class MintTween extends VarTween
{
    /**
     * How many tweens have been created.
     */
    static var count:Int = 0;

    /**
     * The order the tween was created in.
     */
    var order:Int = count++;

    /**
     * Whether the values get added to the current ones or not.
     */
    var by:Bool = false;

    /**
     * Tweens the properties of an object to new values.
     * @param object The object that gets tweened.
     * @param values The properties and their new values.
     * @param duration How long the tween takes in seconds.
     * @param options The options of the tween.
     * @return The tween itself.
     */
    public static function run(object:Dynamic, values:Dynamic, duration:Float = 1, ?options:TweenOptions):MintTween
    {
        var tween:MintTween = new MintTween(options);

        tween.tween(object, values, Math.max(duration, FlxMath.EPSILON));

        return tween.manager.add(tween);
    }

    /**
     * Tweens the properties of an object by an amount.
     * @param object The object that gets tweened.
     * @param values The properties and the amounts that get added to them.
     * @param duration How long the tween takes in seconds.
     * @param options The options of the tween.
     * @return The tween itself.
     */
    public static function runBy(object:Dynamic, values:Dynamic, duration:Float = 1, ?options:TweenOptions):MintTween
    {
        var tween:MintTween = run(object, values, duration, options);

        tween.by = true;

        return tween;
    }

    /**
     * Plays multiple tweens one after another.
     * @param tweens The tweens that get played.
     * @param onComplete The function that gets called when every tween finishes.
     * @return The group of the tweens.
     */
    public static function runChain(tweens:Array<FlxTween>, ?onComplete:Void->Void):MintTweenGroup
    {
        return new MintTweenGroup(tweens, true, onComplete);
    }

    /**
     * Plays multiple tweens at the same time.
     * @param tweens The tweens that get played.
     * @param onComplete The function that gets called when every tween finishes.
     * @return The group of the tweens.
     */
    public static function runGroup(tweens:Array<FlxTween>, ?onComplete:Void->Void):MintTweenGroup
    {
        return new MintTweenGroup(tweens, false, onComplete);
    }

    /**
     * Stops every tween of an object.
     * @param object The object that gets tweened.
     */
    public static function stop(object:Dynamic):Void
    {
        if (object != null)
            FlxTween.globalManager.forEachTweensOf(object, (tween) -> tween.cancelChain());
    }

    /**
     * Updates all tweens.
     * @param elapsed The time since the last frame in seconds.
     */
    override function update(elapsed:Float):Void
    {
        super.update(elapsed);

        if (active && finished && Math.isNaN(_propertyInfos[0].startValue))
            super.update(0);

        if (!active || _secondsSinceStart < _delayToUse)
            return;

        for (property in _propertyInfos)
        {
            // intergrade color tweens
            if (!property.field.toLowerCase().endsWith("color") || Math.isNaN(property.startValue))
                continue;

            var from:FlxColor = Std.int(property.startValue);
            var to:FlxColor = Std.int(property.startValue + property.range);

            Reflect.setProperty(property.object, property.field, FlxColor.interpolate(from, to, scale));
        }
    }

    /**
     * Sets the values the tween starts at and stops older tweens of the same properties.
     */
    override function setStartValues():Void
    {
        for (property in _propertyInfos)
        {
            for (tween in manager._tweens)
            {
                if (tween == this || !tween._running || !tween.isTweenOf(property.object, property.field))
                    continue;

                var twn:MintTween = Std.downcast(tween, MintTween);
                var newerTween:Bool = twn != null && twn.order > order && twn.time <= FlxG.elapsed;

                releaseProperty(newerTween ? this : tween, property.object, property.field);
            }
        }

        super.setStartValues();

        if (!by)
            return;

        for (property in _propertyInfos)
            property.range += property.startValue;
    }

    /**
     * Makes a tween stop changing a property.
     * @param tween The tween that changes the property.
     * @param object The object the property is from.
     * @param field The name of the property.
     */
    function releaseProperty(tween:FlxTween, object:Dynamic, field:String):Void
    {
        var other:VarTween = Std.downcast(tween, VarTween);

        if (other != null)
        {
            other._propertyInfos = other._propertyInfos.filter((property) -> property.object != object || property.field != field);

            if (other._propertyInfos.length > 0)
                return;
        }

        tween.active = false;
        FlxG.signals.postUpdate.addOnce(tween.cancelChain);
    }

    /**
     * Restarts the tween without losing the time left.
     */
    override function restart():Void
    {
        var timeLeft:Float = _secondsSinceStart - _delayToUse;

        super.restart();

        if (active)
            _secondsSinceStart = timeLeft;
    }
}
