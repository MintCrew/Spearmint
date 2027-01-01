package backend.caching.components;

import flixel.FlxG;

import flixel.system.FlxAssets.FlxShader;

import openfl.display3D.Context3D;
import openfl.display3D._internal.ShaderCache as ShaderCompiler;

import backend.caching.Cache;
import backend.caching.CacheComponent;

/**
 * The cache component for shaders.
 */
class ShaderCache extends CacheComponent<FlxShader>
{
    /**
     * Gets a shader and compiles it if it isn't already cached.
     * @param path The path of the shader without the extension.
     * @return The shader itself.
     */
    public function get(path:String):FlxShader
    {
        var file:String = '$path.frag';

        if (!Cache.check(file))
            return null;

        var time:Float = Cache.modified(file);

        if (needsLoading(path, time))
        {
            times.set(path, time);
            storeShader(path, compile(file));
        }

        Cache.used.set(path, true);

        return assets.get(path);
    }

    /**
     * Preloads multiple shaders at once.
     * @param paths The paths of the shaders without the extension.
     */
    public function preload(paths:Array<String>):Void
    {
        var compiled:Map<String, FlxShader> = [];

        load(paths, "frag", compile, compiled.set);

        for (path => shader in compiled)
            storeShader(path, shader);
    }

    /**
     * Compiles a shader file.
     * @param file The path of the shader.
     * @return The compiled shader.
     * 
     * @see https://github.com/FunkinCrew/Funkin/tree/preview/public-playtest/source/funkin/graphics/ShaderPrecompiler.hx
     */
    function compile(file:String):FlxShader
    {
        var context:Context3D = FlxG.stage.context3D;
        var shader:FlxShader = new FlxShader();

        shader.glFragmentSource = Cache.getText(file).replace("#pragma header", shader.glFragmentHeaderRaw);

        try
        {
            @:privateAccess
            {
                shader.__context = context;
                shader.__processOnly = true;
                shader.__initGL();

                var error:String = ShaderCompiler.precompile(context.bgfx, shader.__processedVertexSource, shader.__processedFragmentSource);

                if (error != null)
                    throw error;
            }
        }
        catch (e:Dynamic)
        {
            trace('[$file] Shader could not be compiled! ($e)', "error");
            return null;
        }

        return shader;
    }

    /**
     * Stores a compiled shader in the cache.
     * @param path The path the shader gets cached in.
     * @param shader The compiled shader.
     */
    function storeShader(path:String, shader:FlxShader):Void
    {
        dispose(assets.get(path));
        assets.set(path, shader);

        if (shader == null)
            return;

        // fixes stutters
        @:privateAccess
        {
            shader.__processOnly = false;
            shader.__initGL();
        }
    }

    /**
     * Destroys a shader and its program.
     * @param shader The shader that gets destroyed.
     */
    override function dispose(shader:FlxShader):Void
    {
        if (shader == null)
            return;

        for (asset in assets)
        {
            if (asset != shader && asset?.glFragmentSource == shader.glFragmentSource)
                return;
        }

        @:privateAccess
        {
            shader.__context.__programs.remove(shader.__processedVertexSource + shader.__processedFragmentSource);
            shader.program.dispose();
        }
    }
}
