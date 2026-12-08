class_name TutorialPrompts
extends RefCounted
## Ronin teaches by play (P2.24, PROJECT_CONTEXT): one-time prompts, each shown once ever. Ids
## go into the seen list given at creation (Meta.tutorial_seen, shared by reference); `changed`
## tells the duel to save Meta when it ends. Reads core events and flags the HUD computes; decides
## no gameplay. A new prompt replaces the shown one (no queue), so a lesson is never late.

const STRIKE: String = "strike"
const PARRY: String = "parry"
const BUST: String = "bust"
const KILL: String = "kill"
const DODGE: String = "dodge"

## True once any prompt was marked seen this duel.
var changed: bool = false

var _seen: Array[String]


func _init(seen: Array[String]) -> void:
	_seen = seen


## At duel start: the strike lesson, before the first impact.
func start() -> String:
	return _once(STRIKE)


## The prompt an event teaches, or "". kill_reached: the kill line is reached now (the kill
## prompt then teaches the draw instead). red_incoming: an unresolved red strike is on its way.
func on_event(event: DuelEvent, kill_reached: bool, red_incoming: bool) -> String:
	match event.type:
		DuelEvent.Type.PARRY_GOOD, DuelEvent.Type.PARRY_PERFECT:
			return "" if kill_reached else _once(PARRY)
		DuelEvent.Type.BUST:
			return _once(BUST)
		DuelEvent.Type.PHRASE_START:
			return _once(DODGE) if red_incoming else ""
	return ""


## True the first time ever the kill line is reached: the HUD shows the long kill prompt.
func first_kill(kill_reached: bool) -> bool:
	return kill_reached and _once(KILL) != ""


## The banner text for a prompt id. glyphs: action name to its button glyph.
static func text(id: String, glyphs: Dictionary) -> String:
	match id:
		STRIKE:
			return "Parry when the flash hits the ring  [%s]" % glyphs.get(&"parry", "parry")
		PARRY:
			return "Ki banked. Draw to cash out  [%s]" % glyphs.get(&"draw", "draw")
		BUST:
			return "Hit while holding Ki = BUST"
		DODGE:
			return "RED = DODGE  [%s]" % glyphs.get(&"dodge", "dodge")
	return ""


## The kill line prompt: long the first time, short after.
static func kill_text(first: bool, draw_glyph: String) -> String:
	if first:
		return "KILL LINE: [%s] draws to kill, or ride for more gold" % draw_glyph
	return "KILL: [%s] or ride?" % draw_glyph


func _once(id: String) -> String:
	if _seen.has(id):
		return ""
	_seen.append(id)
	changed = true
	return id
