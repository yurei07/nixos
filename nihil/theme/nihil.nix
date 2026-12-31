# nihil.nix by poligle

let
	palette =
	{
		void    = "000000";   # frame, bar, drawers (OLED black)
		surface = "0E0E0E";   # cards inside drawers           1.09:1
		raised  = "1A1A1A";   # hover, slider tracks            1.21:1
		line    = "2A2A2A";   # 1 px lines                      1.46:1
		off     = "333333";   # LEDs that are switched off      1.66:1
		faint   = "5E5E5E";   # text of what can't be used      3.24:1
		muted   = "858585";   # metadata, inactive icons        5.69:1
		dim     = "A3A3A3";   # secondary text                  8.33:1
		code    = "E6E6E6";   # code in notes and Nilo's chat  16.83:1
		ink     = "F2F2F2";   # primary text, lit LEDs         18.76:1
		signal  = "D71921";   # interrupts only (never small text, 4.05:1)
	};
in
{
	name = "NIHIL";
	motto = "ex nihilo";

	inherit palette;
	scrim = 0.6;   # black over what's behind something modal

	base16 =
	{
		scheme = "NIHIL";
		author = "poligle";

		base00 = palette.void;
		base01 = palette.surface;
		base02 = palette.raised;
		base03 = palette.faint;
		base04 = palette.muted;
		base05 = palette.code;
		base06 = palette.ink;
		base07 = "FFFFFF";
		base08 = palette.signal;
		base09 = "CFCFCF";
		base0A = "FFFFFF";
		base0B = "9E9E9E";
		base0C = "8A8A8A";
		base0D = palette.ink;
		base0E = "B5B5B5";
		base0F = "6E6E6E";
	};

	fonts =
	{
		dot   = "Doto";                     # dot matrix: clocks, big numbers, one-word titles
		sans  = "Space Grotesk";            # interface text
		mono  = "Space Mono";               # labels and metadata
		code  = "JetBrainsMono Nerd Font";  # terminal and editors
		icons = "JetBrainsMono Nerd Font";  # Material Design glyphs (nf-md)
	};

	# Text sizes, in pixels.
	type =
	{
		label   = 11;   # labels and metadata, in Space Mono
		caption = 12;   # what goes under or beside the rest
		small   = 13;   # text where room is short: fields, menus, what went wrong
		body    = 14;
		large   = 16;   # titles of cards and rows, text to be read at length
		heading = 22;   # a page's title
		display = 28;   # a greeting
	};

	# Doto's sizes that repeat; a clock is as big as its place.
	dots =
	{
		small = 20;   # the bar's clock, a level, a name over a page
		title = 34;   # a title of one word
		large = 56;   # a figure or a word that fills a page
	};

	radius =
	{
		small   = 6;    # tooltips and thumbnails
		control = 8;    # fields, keys and the rows of a menu
		row     = 10;   # rows of a list
		card    = 14;   # cards inside drawers and pages
	};

	space =
	{
		rowPadding   = 16;   # from a row's sides to what's in it
		fieldPadding = 12;   # from a field's or a menu's sides to its text
		gridGap      = 6;    # between the keys, chips and tiles of a grid
	};

	frame =
	{
		thickness        = 8;
		bar              = 44;
		radius           = 20;   # inner corners of the frame
		fillet           = 14;   # concave joint between frame and drawers
		drawerRadius     = 22;   # convex corners of the drawers
		drawerPadding    = 24;   # from a drawer's sides to what's in it
		drawerPaddingTop = 22;   # and from its top
	};

	windows =
	{
		rounding = 12;
		gapsIn   = 4;
		gapsOut  = 8;
		border   = 1;
	};

	motion =
	{
		fast   = 140;
		normal = 240;
		drawer = 320;
		slow   = 480;
		pulse  = 600;   # each way, a light that says something is under way
	};
}
