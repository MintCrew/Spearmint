package mint.data;

import sys.thread.Mutex;

import backend.caching.Cache;
import backend.utils.ThreadUtil;

/**
 * The base class for every data file.
 */
class MintFile<T>
{
    /**
     * The data of the file.
     */
    public var data(get, null):T;

    function get_data():T
    {
        load();
        return data;
    }

    /**
     * The path of the file.
     */
    public var path(default, null):String;

    /**
     * Makes sure only one thread can load the file.
     */
    var mutex:Mutex = new Mutex();

    /**
     * Whether the file has been fully loaded or not.
     */
    var loaded:Bool = false;

    /**
     * Starts loading the file in the background.
     * @param path The path of the file with its extension.
     * @param data The data that gets used if the file can't be loaded.
     */
    function new(path:String, data:T)
    {
        this.path = Cache.resolve(path);
        this.data = data;

        loaded = !Cache.check(path);

        if (!loaded)
            ThreadUtil.run(load);
    }

    /**
     * Loads the file if it isn't already loaded.
     */
    function load():Void
    {
        mutex.acquire();

        if (!loaded)
        {
            try
            {
                data = parse(Cache.getText(path));
            }
            catch (e:Dynamic)
            {
                trace('[$path] File could not be read! ($e)', "error");
            }

            loaded = true;
        }

        mutex.release();
    }

    /**
     * Turns the text of the file into data. Gets overridden by other file types.
     * @param text The text of the file.
     * @return The data of the file.
     */
    function parse(text:String):T
    {
        return null;
    }
}
