package backend.macros;

import haxe.macro.Context;
import haxe.macro.Expr;

/**
 * A macro class for fixing classes that scripts extend.
 */
class ScriptMacro
{
    /**
     * Fix wrong file paths in crash callstacks.
     * @return The fields of the class.
     */
    public static macro function fixPositions():Array<Field>
    {
        var fields:Array<Field> = Context.getBuildFields();

        for (field in fields)
        {
            switch (field.kind)
            {
                case FFun(method) if (method.expr != null):
                    method.expr.pos = field.pos;

                default:
            }
        }

        return fields;
    }
}
