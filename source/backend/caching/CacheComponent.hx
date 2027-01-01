package backend.caching;

import backend.utils.ThreadUtil;

/**
 * The base of every cache component.
 */
class CacheComponent<T>
{
    /**
     * Every currently cached asset by its path.
     */
    var assets:Map<String, T> = [];

    /**
     * The last time each asset's file has been modified.
     */
    var times:Map<String, Float> = [];

    /**
     * How many objects are currently using each asset by its path.
     */
    var users:Map<String, Int> = [];

    public function new() {}

    /**
     * Loads multiple files at once. Files already cached get skipped.
     * @param paths The paths of the files without the extension.
     * @param extension The extension of the files.
     * @param read The function that reads each file. Runs on a separate thread.
     * @param store The function that stores each file after it has been read. Runs on the main thread.
     */
    function load<D>(paths:Array<String>, extension:String, read:String->D, store:(String, D)->Void):Void
    {
        var queue:Array<String> = [];

        for (path in paths)
        {
            if (!Cache.exists('$path.$extension'))
                continue;

            var time:Float = Cache.modified('$path.$extension');

            if (times.get(path) == time)
                continue;

            times.set(path, time);
            queue.push(path);
        }

        ThreadUtil.wait(queue, (path, done) ->
        {
            var data:D = null;

            ThreadUtil.run(() -> data = read('$path.$extension'), () ->
            {
                store(path, data);
                done();
            });
        });
    }

    /**
     * Checks if an asset isn't cached yet or if its file has been changed. Changed assets that the current state is already using don't get reloaded.
     * @param path The path of the asset.
     * @param time The last time the asset's file has been changed.
     * @return Whether the asset needs loading or not.
     */
    function needsLoading(path:String, time:Float):Bool
    {
        return !assets.exists(path) || (times.get(path) != time && !Cache.used.get(path));
    }

    /**
     * Gets a cached asset and adds a user to it.
     * @param path The path of the asset.
     * @return The asset itself.
     */
    function useAsset(path:String):T
    {
        users.set(path, (users.get(path) ?? 0) + 1);
        return assets.get(path);
    }

    /**
     * Releases an asset from the cache. It gets cleared as soon as nothing uses it anymore.
     * @param asset The asset that was being used.
     */
    public function release(asset:T):Void
    {
        for (path => other in assets)
        {
            if (other == asset)
            {
                removeUser(path);
                return;
            }
        }
    }

    /**
     * Destroys an asset. Components should override this function.
     * @param asset The asset that gets destroyed.
     */
    function dispose(asset:T):Void {}

    /**
     * Destroys an asset and removes it from the cache.
     * @param path The path of the asset.
     */
    function remove(path:String):Void
    {
        dispose(assets.get(path));

        assets.remove(path);
        times.remove(path);
        users.remove(path);
    }

    /**
     * Removes a user from an asset. The asset gets removed as soon as it has no more users, unless it's an initial asset.
     * @param path The path of the asset.
     */
    function removeUser(path:String):Void
    {
        var isInitial:Bool = Cache.initialAssets.exists((asset) -> path.startsWith(asset));

        users.set(path, users.get(path) - 1);

        if(users.get(path) == 0 && Cache.used.exists(path) && !isInitial)
            remove(path);
    }

    /**
     * Makes every cached asset check its file again for any updates.
     */
    public function refresh():Void
    {
        times.clear();
    }

    /**
     * Clears every asset the current state isn't using anymore.
     */
    public function clearUnused():Void
    {
        for (path in assets.copy().keys())
        {
            if (!Cache.used.exists(path))
                remove(path);
        }
    }

    /**
     * Forcefully clears every cached asset, even the ones that are still being used.
     */
    public function clear():Void
    {
        for (path in assets.copy().keys())
            remove(path);

        times.clear();
    }
}
