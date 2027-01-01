package mint.data;

import haxe.format.JsonParser;

import sys.io.File;

import backend.caching.Cache;

/**
 * A class for loading and saving JSON files.
 */
@:access(haxe.format.JsonParser)
class MintJSON extends MintFile<Dynamic>
{
    /**
     * The default values of the file.
     */
    var defaults:Dynamic;

    /**
     * Loads a JSON file.
     * @param path The path of the file without the extension.
     * @param defaults The default values of the file.
     * @param extension The extension of the file.
     */
    public function new(path:String, ?defaults:Dynamic, ?extension:String = "json")
    {
        this.defaults = defaults ?? {};
        super('$path.$extension', this.defaults);
    }

    /**
     * Parses the text of the file into an object.
     * @param text The text of the file.
     * @return The data of the file.
     */
    override function parse(text:String):Dynamic
    {
        var parser:JsonParser = new JsonParser(text);

        try
        {
            var json:Dynamic = parser.doParse() ?? {};

            addDefaults(json, defaults);
            return json;
        }
        catch (e:Dynamic)
        {
            throw '$e, line ${text.substr(0, parser.pos).split("\n").length}';
        }
    }

    /**
     * Adds the default values of an object that misses them.
     * @param object The object that contains the values.
     * @param defaults The default values.
     */
    function addDefaults(object:Dynamic, defaults:Dynamic):Void
    {
        for (field in Reflect.fields(defaults))
        {
            var value:Dynamic = Reflect.field(object, field);
            var defaultValue:Dynamic = Reflect.field(defaults, field);

            if (value == null)
                Reflect.setField(object, field, defaultValue);
            else if (Type.typeof(value) == TObject)
                addDefaults(value, defaultValue);
        }
    }

    /**
     * Saves text into a JSON file.
     * @param path The path of the file without the extension.
     * @param text The text that gets saved.
     */
    public static function save(path:String, text:String):Void
    {
        File.saveContent(Cache.savePath('$path.json'), text);
    }
}
