package backend.native;

#if windows
@:cppFileCode("
    #include <stdlib.h>
    #include <windows.h>
")
#end

/**
 * A class for utilizing the native Windows console.
 *
 * @see https://github.com/CodenameCrew/CodenameEngine/tree/main/source/funkin/backend/utils/native/Windows.hx
 */
class Console
{
    /**
     * Whether the console is currently open or not.
     */
    static var opened:Bool = false;

    /**
     * Opens or closes the console window.
     */
    public static function toggleConsole():Void
    {
        #if windows
        if (opened)
        {
            untyped __cpp__("FreeConsole()");
            opened = false;
            return;
        }

        opened = untyped __cpp__("AllocConsole()");

        if (!opened)
            return;

        untyped __cpp__("
            freopen(\"CONIN$\", \"r\", stdin);
            freopen(\"CONOUT$\", \"w\", stdout);
            freopen(\"CONOUT$\", \"w\", stderr);

            SetConsoleOutputCP(CP_UTF8);
            SetConsoleCP(CP_UTF8);

            SetConsoleTitleA(\"Console\");
            SetConsoleCtrlHandler(NULL, TRUE);

            system(\"CLS\")
        ");

        enableColors();
        #end
    }

    /**
     * Enables ANSI colors in the console.
     */
    public static function enableColors():Void
    {
        #if windows
        untyped __cpp__("
            HANDLE output = GetStdHandle(STD_OUTPUT_HANDLE);
            DWORD mode = 0;

            if (GetConsoleMode(output, &mode))
                SetConsoleMode(output, mode | ENABLE_VIRTUAL_TERMINAL_PROCESSING)
        ");
        #end
    }
}
