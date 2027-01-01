package mint.audio;

import flixel.math.FlxMath;

import flixel.util.FlxSignal.FlxTypedSignal;
import flixel.util.FlxSort;

/**
 * A simple Conductor change.
 */
typedef ConductorChange =
{
    /**
     * The time of the change in milliseconds.
     */
    var time:Float;

    /**
     * The new BPM.
     */
    var ?bpm:Float;

    /**
     * The time the ramp of the change starts at in milliseconds.
     */
    var ?rampTime:Float;

    /**
     * The new numerator value in the time signature.
     */
    var ?numerator:Int;

    /**
     * The new denominator value in the time signature.
     */
    var ?denominator:Int;
}

/**
 * The part of a song between two time changes.
 */
typedef ConductorSection =
{
    /**
     * The time the section starts at in milliseconds.
     */
    var time:Float;

    /**
     * The step the section starts at.
     */
    var step:Float;

    /**
     * The BPM of the section.
     */
    var bpm:Float;

    /**
     * The numerator of the time signature.
     */
    var numerator:Int;

    /**
     * The denominator of the time signature.
     */
    var denominator:Int;

    /**
     * The beat the time signature starts at.
     */
    var startBeat:Int;

    /**
     * The measure the time signature starts at.
     */
    var startMeasure:Int;
}

/**
 * A simple conductor class.
 */
class MintConductor
{
    /**
     * The current BPM.
     */
    public var bpm(get, never):Float;

    function get_bpm():Float
    {
        return changeAt(time).bpm;
    }

    /**
     * The numerator of the current time signature.
     */
    public var numerator(get, never):Int;

    function get_numerator():Int
    {
        return changeAt(time).numerator;
    }

    /**
     * The denominator of the current time signature.
     */
    public var denominator(get, never):Int;

    function get_denominator():Int
    {
        return changeAt(time).denominator;
    }

    /**
     * The current length of a step in milliseconds.
     */
    public var stepLengthMs(get, never):Float;

    function get_stepLengthMs():Float
    {
        return stepLengthOf(bpm, denominator);
    }

    /**
     * The current length of a beat in milliseconds.
     */
    public var beatLengthMs(get, never):Float;

    function get_beatLengthMs():Float
    {
        return stepLengthMs * 4;
    }

    /**
     * The current length of a measure in milliseconds.
     */
    public var measureLengthMs(get, never):Float;

    function get_measureLengthMs():Float
    {
        return beatLengthMs * numerator;
    }

    /**
     * The current time in milliseconds.
     */
    public var time(default, set):Float = 0;

    function set_time(value:Float):Float
    {
        time = value;
        synced = false;

        if (sound != null)
            sound.time = value;

        return time;
    }

    /**
     * The sound that the conductor is synced to.
     */
    public var sound:MintSound;

    /**
     * Whether the conductor is paused or not.
     */
    public var paused:Bool = false;

    /**
     * Whether the sound sync should be smoothed out or not. Makes incoming notes really choppy if disabled.
     */
    public var smooth:Bool = true;

    /**
     * The current step.
     */
    public var step(default, null):Int = -1;

    /**
     * The current beat.
     */
    public var beat(default, null):Int = -1;

    /**
     * The current measure.
     */
    public var measure(default, null):Int = -1;

    /**
     * The signal that gets dispatched on every step.
     */
    public var onStepHit:FlxTypedSignal<Int->Void> = new FlxTypedSignal<Int->Void>();

    /**
     * The signal that gets dispatched on every beat.
     */
    public var onBeatHit:FlxTypedSignal<Int->Void> = new FlxTypedSignal<Int->Void>();

    /**
     * The signal that gets dispatched on every measure.
     */
    public var onMeasureHit:FlxTypedSignal<Int->Void> = new FlxTypedSignal<Int->Void>();

    /**
     * Every BPM and time signature change sorted by their time.
     */
    var changes:Array<ConductorChange> = [];

    /**
     * Every section of the song sorted by their time.
     */
    var sections:Array<ConductorSection> = [];

    /**
     * Whether the step, beat and measure is synced the current time or not.
     */
    var synced:Bool = false;

    /**
     * The pitch of the sound in the last frame.
     */
    var lastPitch:Float = 1;

    /**
     * Sets up the starting BPM and the sound the conductor should sync to.
     * @param bpm The starting BPM.
     * @param sound The sound that the conductor should follow.
     */
    public function new(bpm:Float, ?sound:MintSound)
    {
        sections.push({time: 0, step: 0, bpm: bpm, numerator: 4, denominator: 4, startBeat: 0, startMeasure: 0});
        this.sound = sound;
    }

    /**
     * Adds a BPM change.
     * @param value The new BPM.
     * @param time The time of the change in milliseconds. Uses the current time if null.
     * @param ramp How many steps it takes to reach the new BPM.
     * @return The conductor itself.
     *
     * @see https://github.com/CodenameCrew/CodenameEngine/tree/main/source/funkin/backend/system/Conductor.hx
     */
    public function changeBPM(value:Float, ?time:Float, ramp:Int = 0):MintConductor
    {
        var startTime:Float = Math.max(time ?? this.time, 0);
        var stepTime:Float = startTime;

        var section:ConductorSection = changeAt(startTime);
        changes = changes.filter((change) -> change.time <= startTime || change.rampTime == null || change.rampTime > startTime);

        for (i in 0...ramp)
        {
            var stepBPM:Float = FlxMath.lerp(section.bpm, value, (i + 0.5) / ramp);

            changes.push({time: stepTime, bpm: stepBPM, rampTime: startTime});
            stepTime += stepLengthOf(stepBPM, section.denominator);
        }

        changes.push({time: stepTime, bpm: value, rampTime: startTime});
        updateSections();

        return this;
    }

    /**
     * Adds a time signature change.
     * @param numerator The new numerator.
     * @param denominator The new denominator.
     * @param time The time of the change in milliseconds. Uses the current time if null.
     * @return The conductor itself.
     */
    public function changeMeter(numerator:Int, denominator:Int, ?time:Float):MintConductor
    {
        changes.push({time: Math.max(time ?? this.time, 0), numerator: numerator, denominator: denominator});
        updateSections();

        return this;
    }

    /**
     * Gets the time of a step.
     * @param step The step.
     * @return The time in milliseconds.
     */
    public function timeAt(step:Float):Float
    {
        var index:Int = sections.length - 1;

        while (sections[index].step > Math.max(step, 0))
            index--;

        var section:ConductorSection = sections[index];
        return section.time + (step - section.step) * stepLengthOf(section.bpm, section.denominator);
    }

    /**
     * Gets the step at a specific time.
     * @param time The time in milliseconds.
     * @return The step including its decimals.
     */
    public function stepAt(time:Float):Float
    {
        var section:ConductorSection = changeAt(time);
        return FlxMath.roundDecimal(section.step + (time - section.time) / stepLengthOf(section.bpm, section.denominator), 6);
    }

    /**
     * Gets the measure at a specific beat.
     * @param beat The beat.
     * @return The measure including its decimals.
     */
    public function measureAt(beat:Float):Float
    {
        var index:Int = sections.length - 1;

        while (sections[index].startBeat > Math.max(beat, 0))
            index--;

        var section:ConductorSection = sections[index];
        return section.startMeasure + (beat - section.startBeat) / section.numerator;
    }

    /**
     * Gets the section at a specific time.
     * @param time The time in milliseconds.
     * @return The section itself.
     */
    public function changeAt(time:Float):ConductorSection
    {
        var index:Int = sections.length - 1;

        while (sections[index].time > Math.max(time, 0))
            index--;

        return sections[index];
    }

    /**
     * Updates the time and dispatches signals. Needs to be called every frame.
     * @param elapsed The time since the last frame in seconds.
     *
     * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/play/PlayState.hx
     */
    public function update(elapsed:Float):Void
    {
        if (paused)
            return;

        var newTime:Float = time + elapsed * 1000 * (sound?.pitch ?? 1);

        if (sound != null)
        {
            var drift:Float = sound.time + 5 * sound.pitch - newTime;

            // experimental smooth resyncing
            if (sound.pitch != lastPitch)
                newTime = Math.max(sound.time, time);
            else if (smooth && sound.playing && Math.abs(drift) < 100)
                newTime += drift * elapsed * 5;
            else
                newTime = sound.time;

            lastPitch = sound.pitch;
        }

        @:bypassAccessor
        {
            time = newTime;
        }

        var newStep:Int = Math.floor(stepAt(time));

        if (!synced || newStep < step)
        {
            step = newStep - 1;
            beat = Math.floor(step / 4);
            measure = Math.floor(measureAt(beat));

            synced = true;
        }

        while (step < newStep)
        {
            step++;
            onStepHit.dispatch(step);

            var newBeat:Int = Math.floor(step / 4);

            if (newBeat != beat)
            {
                beat = newBeat;
                onBeatHit.dispatch(beat);
            }

            var newMeasure:Int = Math.floor(measureAt(beat));

            if (newMeasure != measure)
            {
                measure = newMeasure;
                onMeasureHit.dispatch(measure);
            }
        }
    }

    /**
     * Gets the length of a step.
     * @param bpm The BPM.
     * @param denominator The denominator of the time signature.
     * @return The length in milliseconds.
     */
    function stepLengthOf(bpm:Float, denominator:Int):Float
    {
        return 60000 / (bpm * denominator);
    }

    /**
     * Sorts every change and updates the sections.
     *
     * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/Conductor.hx
     */
    function updateSections():Void
    {
        changes.sort((a, b) -> FlxSort.byValues(FlxSort.ASCENDING, a.time, b.time));
        sections.resize(1);

        for (change in changes)
        {
            var last:ConductorSection = sections[sections.length - 1];

            var step:Float = stepAt(change.time);
            var startBeat:Int = change.numerator == null ? last.startBeat : Math.round(step / 4);

            sections.push(
            {
                time: change.time,
                step: step,
                bpm: change.bpm ?? last.bpm,

                numerator: change.numerator ?? last.numerator,
                denominator: change.denominator ?? last.denominator,

                startBeat: startBeat,
                startMeasure: last.startMeasure + Math.ceil((startBeat - last.startBeat) / last.numerator)
            });
        }
    }
}
