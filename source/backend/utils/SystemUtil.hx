package backend.utils;

/**
 * A utility class for system functions.
 */
@:cppFileCode("#include <thread>")
class SystemUtil
{
    /**
     * Gets the CPU cores.
     * @return The number of cores.
     */
    public static function getCores():Int
    {
        return untyped __cpp__("std::thread::hardware_concurrency()");
    }

    /**
     * Gets the operating system the game is running on.
     * @return The name of the operating system. "Windows", "Mac" or "Linux".
     */
    public static function getOS():String
    {
        return Sys.systemName();
    }
}
