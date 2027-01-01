package states;

import flixel.FlxG;

import mint.graphics.MintSprite;

import mint.scenes.MintState;

/**
 * time to play
 */
class PlayState extends MintState
{
    override function create():Void
    {
        super.create();

        add(new MintSprite().makeSolid(FlxG.width, FlxG.height, 0xFF474747));
    }
}
