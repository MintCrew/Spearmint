package backend.utils;

import haxe.MainLoop;

import sys.thread.EventLoop;
import sys.thread.FixedThreadPool;
import sys.thread.Thread;

/**
 * A utility class for asynchronous functions.
 */
class ThreadUtil
{
    /**
     * The pool of separate threads. One for each core.
     */
    static var pool:FixedThreadPool = new FixedThreadPool(SystemUtil.getCores());

    /**
     * Runs a function on a separate thread.
     * @param work The function that runs on the separate thread.
     * @param done The function that runs on the main thread once the work function is finished.
     */
    public static function run(work:Void->Void, ?done:Void->Void):Void
    {
        pool.run(() ->
        {
            work();

            if (done != null)
                MainLoop.runInMainThread(done);

            work = null;
            done = null;
        });
    }

    /**
     * Runs a function for multiple items at once and waits until all of them are finished.
     * @param items The items the function runs for.
     * @param work The function that runs for each item. It has to call its second argument once the item is finished.
     */
    public static function wait<T>(items:Array<T>, work:(T, Void->Void)->Void):Void
    {
        var events:EventLoop = Thread.current().events;
        var left:Int = items.length;

        for (item in items)
            work(item, () -> left--);

        while (left > 0)
        {
            events.wait(0.01);
            events.progress();
        }
    }
}
