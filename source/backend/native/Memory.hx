package backend.native;

#if windows
@:cppFileCode("#include <windows.h>")
#elseif mac
@:cppFileCode("#include <malloc/malloc.h>")
#else
@:cppFileCode("#include <malloc.h>")
#end

/**
 * A class for native memory functions.
 */
class Memory
{
    /**
     * Clears unused memory.
     */
    public static function trim():Void
    {
        #if windows
        untyped __cpp__("SetProcessWorkingSetSize(GetCurrentProcess(), (SIZE_T)-1, (SIZE_T)-1)");
        #elseif mac
        untyped __cpp__("malloc_zone_pressure_relief(NULL, 0)");
        #else
        untyped __cpp__("malloc_trim(0)");
        #end
    }
}
