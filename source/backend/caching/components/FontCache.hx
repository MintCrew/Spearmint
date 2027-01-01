package backend.caching.components;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxBitmapFont;
import flixel.graphics.frames.bmfont.BMFont;

import flixel.math.FlxPoint;
import flixel.math.FlxRect;

import haxe.io.Path;

import haxe.iterators.StringIteratorUnicode;

import lime.graphics.Image;
import lime.math.Vector2;
import lime.text.Font;

import sys.io.File;

import backend.caching.Cache;
import backend.caching.CacheComponent;

/**
 * The cache component for font files (.ttf, .otf) and bitmap fonts.
 */
@:access(flixel.graphics.frames.FlxBitmapFont)
class FontCache extends CacheComponent<FlxBitmapFont>
{
    /**
     * Every currently loaded font file by its path and size.
     */
    var files:Map<String, Font> = [];

    /**
     * Gets a font and loads it if it isn't already cached.
     * @param path The path of the font file without the extension or the path of the bitmap fonts folder.
     * @param size The size of the font. Bitmap fonts don't read this argument.
     * @return The font itself.
     */
    public function get(path:String, size:Int):FlxBitmapFont
    {
        var file:String = Cache.findFile(['$path/font.fnt', '$path.otf', '$path.ttf']) ?? '$path.ttf';

        var folder:Bool = file == '$path/font.fnt';
        var key:String = folder ? path : '$path-$size';

        if (!Cache.check(file))
            return null;

        var time:Float = Cache.modified(file);

        if (folder)
        {
            for (name in Cache.readDirectory(path))
                time += Cache.modified('$path/$name');
        }

        if (needsLoading(key, time))
        {
            if (assets.exists(key))
                remove(key);

            if (folder)
            {
                var data:BMFont = BMFont.parse(Cache.getText(file));

                if (data.pages.length > 1)
                    trace('[$file] Only one font page is supported!', "warning");

                var page:String = '$path/${Path.withoutExtension(data.pages[0].file)}';
                var font:FlxBitmapFont = data.initBitmapFont(new FlxBitmapFont(Cache.getGraphic(page).imageFrame.frame));

                font.fontName = page;

                // abs cause some fonts get exported with negative size
                font.size = Std.int(Math.abs(font.size));

                font.lineHeight = data.common.lineHeight;
                font.charAdvance.set(" ".code, font.spaceWidth == 0 ? Std.int(font.size / 2) : font.spaceWidth);

                assets.set(key, font);
            }
            else
            {
                var codes:Array<Int> = [for (char in FlxBitmapFont.DEFAULT_CHARS.split("")) char.charCodeAt(0)];
                files.set(key, Font.fromBytes(File.getBytes(Cache.resolve(file))));
                assets.set(key, renderPage(key, size, codes));
            }

            times.set(key, time);
        }

        Cache.used.set(key, true);
        Cache.used.set(assets.get(key).fontName, true);

        return useAsset(key);
    }

    /**
     * Adds every letter of a text the font doesn't have yet. Ignores actual bitmap fonts.
     * @param font The font that needs the letters.
     * @param text The text with the letters.
     */
    public function fill(font:FlxBitmapFont, text:String):Void
    {
        var file:Font = files.get(font.fontName);

        if (file == null)
            return;

        var missing:Array<Int> = [];

        // StringIteratorUnicode makes emojis not crash
        for (code in new StringIteratorUnicode(text))
        {
            if (code == "\n".code || font.charAdvance.exists(code) || missing.contains(code))
                continue;

            if (file.getGlyph(String.fromCharCode(code)) != 0)
                missing.push(code);
        }

        if (missing.length == 0)
            return;

        var knownLetters:Array<Int> = [for (code in font.charAdvance.keys()) code];
        renderPage(font.fontName, font.size, knownLetters.concat(missing), font);
    }

    /**
     * Renders every given letter of a font file on an image.
     * @param key The path of the font file with its size.
     * @param size The size of the font.
     * @param codes The char codes of the letters.
     * @param font The font that the letters should be put in. Makes a new one if null.
     * @return The font itself.
     */
    function renderPage(key:String, size:Int, codes:Array<Int>, ?font:FlxBitmapFont):FlxBitmapFont
    {
        var file:Font = files.get(key);
        var known:Int = font == null ? 0 : font.charAdvance.count();

        file.setSize(size);

        var glyphs:Array<Int> = [for (code in codes) file.getGlyph(String.fromCharCode(code))];
        var images:Array<Image> = [for (glyph in glyphs) file.renderGlyph(glyph)];

        var width:Int = 1;
        var height:Int = 1;

        for (image in images)
        {
            if (image == null)
                continue;

            width = Std.int(Math.max(width, image.width + 1));
            height = Std.int(Math.max(height, image.height + 1));
        }

        var columns:Int = Math.ceil(Math.sqrt(codes.length));
        var rows:Int = Math.ceil(codes.length / columns);

        var page:Image = new Image(null, 0, 0, columns * width, rows * height, 0xFFFFFF00);
        var cells:Array<Vector2> = [for (i in 0...codes.length) new Vector2(i % columns * width, Std.int(i / columns) * height)];

        for (i => image in images)
        {
            if (image != null)
                page.copyChannel(image, image.rect, cells[i], ALPHA, ALPHA);
        }

        page.premultiplied = true;

        var graphic:FlxGraphic = Cache.addGraphic(key, page);

        if (font == null)
            font = new FlxBitmapFont(graphic.imageFrame.frame);

        font.frame = graphic.imageFrame.frame;
        font.frames.resize(0);

        font.fontName = key;
        font.size = size;

        var ratio:Float = size / file.unitsPerEM;
        var top:Int = Math.round(file.ascender * ratio);

        font.lineHeight = Math.round(file.height * ratio);

        for (i => code in codes)
        {
            var image:Image = images[i];
            var advance:Int = Math.round(file.getGlyphMetrics(glyphs[i]).advance.x / 64);

            font.charAdvance.set(code, advance);

            if (image == null)
                continue;

            var area:FlxRect = FlxRect.get(cells[i].x, cells[i].y, image.width, image.height);
            var offset:FlxPoint = FlxPoint.get(image.x, top - image.y);

            font.setCharFrame(code, area, advance, offset);
        }

        for (i => left in glyphs)
        {
            for (j => right in glyphs)
            {
                if (i < known && j < known)
                    continue;

                var kerning:Int = Math.round(file.getGlyphKerning(left, right).x / 64);

                if (kerning != 0)
                    font.addKerningPair(codes[i], codes[j], kerning);
            }
        }

        return font;
    }

    /**
     * Destroys a font and releases the graphic its using.
     * @param font The font that gets destroyed.
     */
    override function dispose(font:FlxBitmapFont):Void
    {
        var graphic:FlxGraphic = font.parent;

        files.remove(font.fontName);

        graphic.getFramesCollections(FONT).resize(0);
        font.destroy();

        Cache.releaseGraphic(graphic);
    }
}
