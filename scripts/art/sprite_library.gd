class_name SpriteLibrary
extends RefCounted
## Every sprite set in the game, baked with its palette (P2.27). The preview scene draws them
## all and a test validates them all, so a new sprite file only needs a line here.


static func all() -> Dictionary:
	return {
		&"hero": SpriteSet.new(HeroSprite.STATES, Act1Palette.COLORS),
		&"straw_post": SpriteSet.new(StrawPostSprite.STATES, Act1Palette.COLORS),
	}
