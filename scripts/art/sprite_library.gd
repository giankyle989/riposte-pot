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
			&"oni_brute": SpriteSet.new(OniBruteSprite.STATES, Act1Palette.COLORS),
			&"twin_kunoichi": SpriteSet.new(TwinKunoichiSprite.STATES, Act1Palette.COLORS),
			&"twin_kunoichi_2":
			SpriteSet.new(TwinKunoichiSprite.STATES, Act1Palette.swap(TwinKunoichiSprite.SWAP)),
			&"akaoni_warlord": SpriteSet.new(AkaoniWarlordSprite.STATES, Act1Palette.COLORS),
			&"torii": SpriteSet.new(ToriiSprite.STATES, Act1Palette.COLORS),
			&"sakura_tree": SpriteSet.new(SakuraTreeSprite.STATES, Act1Palette.COLORS),
			&"icons": SpriteSet.new(IconSprites.STATES, Act1Palette.COLORS),
			&"straw_post": SpriteSet.new(StrawPostSprite.STATES, Act1Palette.COLORS),
		}
	return _cache


static func get_set(id: StringName) -> SpriteSet:
	return all().get(id) as SpriteSet


## The set body `body` of a foe draws with: "<id>_<n>" (body n - 1) when it exists, such as
## the second Twin Kunoichi's palette swap, else the foe's own set.
static func body_set(id: StringName, body: int) -> SpriteSet:
	var variant: SpriteSet = get_set(StringName("%s_%d" % [id, body + 1]))
	return variant if body > 0 and variant != null else get_set(id)
