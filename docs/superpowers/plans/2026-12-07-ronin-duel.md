# Phase 1 task 3 - Ronin duel: implementation plan

Covers ROADMAP steps P1.3.1-P1.3.16. The rules come from PROJECT_CONTEXT "The duel", the layers
from ARCHITECTURE, and time handling from ADR 0002.

## Files

| File | Layer | Purpose |
|---|---|---|
| `scripts/data/foe_data.gd` (`FoeData`) | data | Foe stage values, `foe_index` and `rank` |
| `data/foes/ronin.tres` | data | Ronin values from the foe table |
| `scripts/core/duel_strike.gd` (`DuelStrike`) | core | One strike: id, impact time, lead, red flag, damage, resolved flag |
| `scripts/core/duel_event.gd` (`DuelEvent`) | core | Event type, cause, strike id, amount, gold |
| `scripts/core/duel_model.gd` (`DuelModel`) | core | The duel rules |
| `scripts/core/number_format.gd` (`NumberFormat`) | core | Short number format (ADR 0005) |
| `scripts/duel.gd` + `scenes/duel.tscn` | view | Input, clock feed, pause, the world drawing |
| `scripts/ui/duel_hud.gd` | view | HP, foe bar, Ki meter and kill line, prompt, popups |
| `tests/unit/test_duel_*.gd`, `test_number_format.gd` | tests | Exact-number tests |

## Core API (`DuelModel`)

- **Construction:** `DuelModel.new(foe: FoeData, rng: RandomNumberGenerator, hero_hp: int, hero_max_hp: int)`.
- **Commands:**
  - `press_parry()`, `press_dodge()`, `press_draw()` act at the current clock.
  - `advance(dt)` moves the clock forward.
  - `take_events() -> Array[DuelEvent]` drains the event queue.
- **Readable state (public vars):** `clock`, `ki`, `foe_hp`, `foe_max_hp`, `hero_hp`, `strikes`,
  `streak`, `state` (FIGHTING, DRAWING, WON, LOST).
- **Helpers:**
  - `kill_reached()`
  - `draw_damage()`: equals Ki until blades exist.
  - `is_evasive()`, `is_locked()`
  - `dodge_cooldown_left()`, `draw_elapsed()`

### Scheduling inside `advance(dt)`

`advance` steps from one scheduled moment to the next until it reaches the target time, so the
result is the same however `dt` is split. The scheduled moments are:

- phrase start;
- each strike's impact (the dodge check);
- each strike's late-hit time (impact + good window);
- the draw damage time;
- the draw end.

A moment at time T is handled only when the target is strictly past T. This way a press made
exactly at T still sees the state before T, which keeps the window bounds inclusive.

### Random draws

At each phrase start the RNG is used in this order:

1. the gap;
2. the phrase index;
3. one red roll per strike, even when the red chance is 0.

Within that, "gap first, then reds" follows PROJECT_CONTEXT. Placing the phrase pick between
them is my call.

### Calls I made where PROJECT_CONTEXT is silent

- **First phrase:** starts at `Tuning.DUEL_FIRST_PHRASE_DELAY` = 0.8 s (the browser demo's value).
- **Late strikes during a draw:**
  - Strikes kept at the draw press still resolve.
  - Inputs are ignored during the draw, so each one lands as a hit.
  - A bust before the damage time cancels the draw (`DRAW_CANCELLED`). The pot is gone, and the
    next phrase waits at least 0.7 s.
- **Locked press:** a parry press during the whiff lockout emits `LOCKED` and changes nothing.
- **Win:** the duel is won at the end of the draw cinematic, matching the demo.
- **New values:**
  - `SLOWMO_SCALE` = 0.35 and `MAX_FRAME_DT` = 0.05, from the browser demo.
  - The owner confirms both against v4 in task 5.

## View

- `duel.gd` per frame:
  1. Read the actions.
  2. Call the presses, then `advance(min(delta, MAX_FRAME_DT))`.
  3. Drain the events into popups.
  4. `queue_redraw`.
- Hit stop, slow motion, shake and sound are task 4. This task passes `dt` unscaled.
- **Pause:**
  - A `_paused` flag stops the presses and `advance`; there is no menu (that comes in Phase 2).
  - A pause request during a draw is deferred until the draw ends.
  - Focus loss and gamepad disconnect also pause.
- **End of duel:** the end screen text appears. Pressing `parry` starts a new Ronin duel with a
  fresh seed.
- **Layout:** follows the browser demo. Hero at x 170, foe at 470, ground at y 270, parry ring at
  (215, 225).
