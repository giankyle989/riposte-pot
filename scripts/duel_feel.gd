class_name DuelFeel
extends RefCounted
## Turns core duel events into hit stop, slow motion, shake, sparks, flash and sound. Reads
## events only and decides nothing (docs/ARCHITECTURE.md, "Events").

const SPARK_WHITE: Color = Color("ffffff")
const BUST_ORANGE: Color = Color("ff8a3c")
const SPARKS_GOOD: int = 10
const SPARKS_PERFECT: int = 18
const SPARKS_BUST: int = 30

var _time: DuelTime
var _fx: DuelFx
var _sound: DuelSound


func _init(time: DuelTime, fx: DuelFx, sound: DuelSound) -> void:
	_time = time
	_fx = fx
	_sound = sound


## Hit stop, slow motion, shake, sparks, flash and sound for one core event.
func play(event: DuelEvent, streak: int) -> void:
	match event.type:
		DuelEvent.Type.PARRY_GOOD:
			_time.hit_stop(Tuning.HITSTOP_GOOD)
			_fx.shake(Tuning.SHAKE_GOOD)
			_fx.sparks(DuelView.RING, SPARKS_GOOD, SPARK_WHITE)
			_sound.parry(false, streak)
		DuelEvent.Type.PARRY_PERFECT:
			_time.hit_stop(Tuning.HITSTOP_PERFECT)
			_fx.shake(Tuning.SHAKE_PERFECT)
			_fx.sparks(DuelView.RING, SPARKS_PERFECT, DuelView.GOLD)
			_sound.parry(true, streak)
		DuelEvent.Type.SLOWMO:
			_time.slow_motion(Tuning.PERFECT_SLOWMO_DURATION)
		DuelEvent.Type.WHIFF:
			_sound.whiff()
		DuelEvent.Type.DODGE:
			_sound.dodge()
		DuelEvent.Type.HIT:
			_fx.shake(Tuning.SHAKE_HIT)
			_sound.hit()
		DuelEvent.Type.BUST:
			_fx.shake(Tuning.SHAKE_BUST)
			_fx.flash(BUST_ORANGE, Tuning.FLASH_BUST)
			var chest: Vector2 = Vector2(DuelView.HERO_X, DuelView.GROUND_Y) + DuelView.HERO_CHEST
			_fx.sparks(chest, SPARKS_BUST, BUST_ORANGE)
			_sound.bust()
		DuelEvent.Type.DRAW_START:
			_sound.sheathe()
		DuelEvent.Type.DRAW_DAMAGE:
			var decades: float = log(event.amount + 1.0) / log(10.0)
			_fx.shake(
				minf(
					Tuning.SHAKE_DRAW_MAX,
					Tuning.SHAKE_DRAW_BASE + Tuning.SHAKE_DRAW_PER_DECADE * decades
				)
			)
			_fx.flash(SPARK_WHITE, Tuning.FLASH_DRAW)
			_time.slow_motion(Tuning.DRAW_SLOWMO_DURATION)
			_sound.slash()
