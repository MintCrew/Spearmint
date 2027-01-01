package mint.structs;

/**
 * Every alignment that can be used.
 */
enum abstract MintAlignment(String) from String to String
{
    var LEFT = "LEFT";
    var CENTER = "CENTER";
    var RIGHT = "RIGHT";
}
