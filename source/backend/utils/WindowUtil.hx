package backend.utils;

import lime.app.Application;

import lime.graphics.Image;

import backend.caching.Cache;

/**
 * A utility class for window functions.
 */
class WindowUtil
{
    /**
     * Changes the title of the window.
     * @param title The new title.
     */
    public static function changeTitle(title:String):Void
    {
        Application.current.window.title = title;
    }

    /**
     * Changes the icon of the window.
     * @param path The path of the image.
     * @param folder The folder the image is in.
     */
    public static function changeIcon(path:String, ?folder:String = "images"):Void
    {
        if (Cache.check('$folder/$path.png'))
            Application.current.window.setIcon(Image.fromFile(Cache.resolve('$folder/$path.png')));
    }
}
