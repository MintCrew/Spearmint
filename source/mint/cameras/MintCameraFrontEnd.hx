package mint.cameras;

import flixel.FlxCamera;
import flixel.FlxG;

import flixel.system.frontEnds.CameraFrontEnd;

/**
 * A `CameraFrontEnd` override that replaces `FlxCamera` with `MintCamera`.
 *
 * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/graphics/FunkinCameraFrontEnd.hx
 */
class MintCameraFrontEnd extends CameraFrontEnd
{
    /**
     * Removes every camera and adds a new default one.
     * @param newCamera The new default camera.
     */
    override function reset(?newCamera:FlxCamera):Void
    {
        FlxG.camera = null;
        super.reset(newCamera ?? new MintCamera());
    }
}
