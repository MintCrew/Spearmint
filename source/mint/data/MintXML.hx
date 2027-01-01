package mint.data;

import haxe.xml.Parser.XmlParserException;

/**
 * A class for loading XML files.
 */
class MintXML extends MintFile<Xml>
{
    /**
     * Loads an XML file.
     * @param path The path of the file without the extension.
     * @param extension The extension of the file.
     */
    public function new(path:String, ?extension:String = "xml")
    {
        super('$path.$extension', Xml.createElement(""));
    }

    /**
     * Parses the text of the file into an XML.
     * @param text The text of the file.
     * @return The first element of the XML.
     */
    override function parse(text:String):Xml
    {
        try
        {
            var root:Xml = Xml.parse(text).firstElement();

            if (root == null)
                throw "Empty";

            return root;
        }
        catch (e:XmlParserException)
        {
            throw '${e.message}, line ${e.lineNumber}';
        }
    }
}
