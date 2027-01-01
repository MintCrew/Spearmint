package mint.data;

/**
 * A class for loading text files.
 */
class MintTXT extends MintFile<String>
{
    /**
     * Loads a text file.
     * @param path The path of the file without the extension.
     * @param extension The extension of the file.
     */
    public function new(path:String, ?extension:String = "txt")
    {
        super('$path.$extension', "");
    }

    /**
     * Fixes the line endings properly.
     * @param text The text of the file.
     * @return The fixed text.
     */
    override function parse(text:String):String
    {
        return text.replace("\r", "");
    }
}
