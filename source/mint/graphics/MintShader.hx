package mint.graphics;

import flixel.system.FlxAssets.FlxShader;

import openfl.display.BitmapData;

import backend.caching.Cache;

/**
 * A simple shader class.
 */
class MintShader extends FlxShader
{
    /**
     * Loads a shader and resets all of its variables.
     * @param path The path of the shader without the extension.
     * @param folder The folder the shader is in.
     */
    public function new(path:String, ?folder:String = "shaders")
    {
        var shader:FlxShader = Cache.getShader('$folder/$path');

        if (shader != null)
        {
            glVertexSource = shader.glVertexSource;
            glFragmentSource = shader.glFragmentSource;
        }

        super();

        // reset every variable
        @:privateAccess
        {
            for (variable in __paramBool)
                variable.value = [for (i in 0...variable.__length) false];

            for (variable in __paramInt)
                variable.value = [for (i in 0...variable.__length) 0];

            for (variable in __paramFloat)
            {
                if (variable.__isUniform)
                    variable.value = [for (i in 0...variable.__length) 0];
            }
        }
    }

    /**
     * Changes a variable of the shader.
     * @param name The name of the variable.
     * @param value The new value.
     * @return The shader itself.
     */
    public function setVariable(name:String, value:Dynamic):MintShader
    {
        var variable:Dynamic = Reflect.field(data, name);

        if (variable == null)
            return this;

        if (value is BitmapData)
            variable.input = value;
        else if (value is Array)
            variable.value = value;
        else
            variable.value = [value];

        return this;
    }

    /**
     * Gets the value of a variable.
     * @param name The name of the variable.
     * @return The value of the variable.
     */
    public function getVariable(name:String):Dynamic
    {
        var variable:Dynamic = Reflect.field(data, name);

        if (variable == null)
            return null;

        var value:Dynamic = variable.value;

        if (value == null)
            return variable.input;

        return value.length == 1 ? value[0] : value;
    }
}
