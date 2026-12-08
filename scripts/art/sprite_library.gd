class_name SpriteLibrary
extends RefCounted
## Every sprite set in the game, baked with its palette (P2.27). The preview scene draws them
## all and a test validates them all, so a new sprite file only needs a line here. Sets are
## baked once and cached; get_set returns null for an id with no art yet.

static var _cache: Dictionary = {}


static func all() -> Dictionary:
	if _cache.is_empty():
		_cache = {
			&"hero": SpriteSet.new(HeroSprite.STATES, Act1Palette.COLORS),
			&"ronin": SpriteSet.new(RoninSprite.STATES, Act1Palette.COLORS),
			&"masked_duelist": SpriteSet.new(MaskedDuelistSprite.STATES, Act1Palette.COLORS),
			&"ashigaru_archer": SpriteSet.new(AshigaruArcherSprite.STATES, Act1Palette.COLORS),
			&"straw_post": SpriteSet.new(StrawPostSprite.STATES, Act1Palette.COLORS),
		}
	return _cache


static func get_set(id: StringName) -> SpriteSet:
	return all().get(id) as SpriteSet
