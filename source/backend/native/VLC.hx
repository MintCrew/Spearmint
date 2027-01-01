package backend.native;

import cpp.vm.Gc;

import hxvlc.flixel.FlxInternalVideo;

/**
 * A class for stopping and closing videos properly.
 */
class VLC
{
    /**
     * Stops a video.
     * @param video The video that gets stopped.
     */
    public static function stop(video:FlxInternalVideo):Void
    {
        Gc.enterGCFreeZone();
        video.stop();

        untyped __cpp__("hx::TryExitGCFreeZone()");
    }

    /**
     * Closes and destroys a video.
     * @param video The video that gets closed.
     */
    public static function close(video:FlxInternalVideo):Void
    {
        Gc.enterGCFreeZone();

        @:privateAccess
        {
            video.__backend.mediaPlayer.destroy();
        }

        Gc.exitGCFreeZone();
        video.dispose();
    }
}
