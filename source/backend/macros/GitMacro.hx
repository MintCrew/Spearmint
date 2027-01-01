package backend.macros;

import haxe.macro.Context;
import haxe.macro.Expr;

import sys.io.Process;

/**
 * A macro class for getting data from the git repository.
 *
 * @see https://github.com/FunkinCrew/Funkin/tree/main/source/funkin/util/macro/GitCommit.hx
 */
class GitMacro
{
    /**
     * Gets the latest commit when the engine gets built.
     * @return The branch, the commit and whether there are any uncommitted changes or not.
     */
    public static macro function getLatestCommit():ExprOf<String>
    {
        if (Context.defined("display"))
            return macro "";

        var commit:String = runGit("rev-parse --short=7 HEAD");

        if (commit == "")
            return macro "";

        if (runGit("status --porcelain --untracked-files=no") != "")
            commit += " : MODIFIED";

        return macro $v{'(${runGit("rev-parse --abbrev-ref HEAD")} : $commit)'};
    }

    #if macro
    /**
     * Runs a git command.
     * @param command The command without the "git".
     * @return The output of the command.
     */
    static function runGit(command:String):String
    {
        return new Process('git $command').stdout.readAll().toString().trim();
    }
    #end
}
