---
name: ux-design
description: Author a UX spec for a Riposte Pot screen (map, shop, rest, pause, run end, menu), the duel HUD, an interaction-pattern list, or the project accessibility requirements, section by section.
argument-hint: "[screen name | hud | patterns | accessibility]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# UX Design

Specs describe what the player sees and does; views implement them. Follow `CLAUDE.md`; edit only files the task needs; refuse anything on PROJECT_CONTEXT's "Out of scope" list (walkable levels, free movement, more than three duel actions, other platforms). Never claim a layout "feels right": that is the owner's verdict. When layout comes down to taste, present 2-3 options with a recommendation and let the owner choose.

## Modes

| Argument | Output |
|---|---|
| a screen or flow (`map`, `shop`, `rest`, `pause`, `run-end`, `main-menu`, `settings`) | UX spec |
| `hud` | the duel HUD spec |
| `patterns` | interaction patterns (focus, buttons, cards, popups) |
| `accessibility` | project-wide accessibility requirements and tier |
| none | ask which |

Files go to `docs/reports/ux-<name>-YYYY-MM-DD.md` (accessibility: `docs/reports/ux-accessibility-YYYY-MM-DD.md`). Create the file with all headings and `[To be designed]`, then fill sections in place so work survives interruptions. If the file exists, list each section as Complete / Placeholder / Empty and work only on incomplete ones. A decision future sessions might reverse (HUD layout lock, accessibility tier) gets an ADR in `docs/adr/` in the same commit.

## Read first

`docs/PROJECT_CONTEXT.md` (pillars, controls and input map, game feel, phases), `docs/ARCHITECTURE.md`, existing `docs/reports/ux-*` specs (match their entry and exit points), the art bible if any, and the accessibility spec if any. Input is keyboard, mouse and full gamepad on Windows, 640x360 viewport, integer scaling, nearest filtering. Summarize context in a few lines (what feeds this spec, related specs, accessibility tier or "not yet defined"), then proceed.

## Layering rules for specs

- Views read input, feed the core, draw core events. A spec may state what is shown and when; it never invents gameplay rules or timing. Duel timing comes from the duel clock and `Tuning`, not animation lengths or frame counts.
- UI never owns game state. Data tables name the owner: core model, `RunState`, `Meta`, or `Tuning`. Flag any UI that would write state.
- Reference nodes by `@export` or `%UniqueName`, never cross-scene paths; call down, signal up. Mention these only where a spec touches wiring.
- Numbers in specs that are gameplay values (timings, thresholds) point to `Tuning`; layout numbers stay in the view.

## UX spec sections (in order)

1. **Purpose and Player Need**: "The player arrives wanting to ___." Player perspective, not system perspective. Ties to a pillar.
2. **Player Context on Arrival**: when, what they just did, emotional state (a map after a duel is calm; a shop after a bust is stung).
3. **Navigation Position**: root > parent > this screen, alternate entries.
4. **Entry and Exit Points**: two tables (source, trigger, carried context; destination, trigger, irreversible changes).
5. **Layout**: information hierarchy first (rank everything the screen must say), then zones (2-3 options), component inventory (type, content, interactive, pattern), optional ASCII wireframe at 640x360.
6. **States and Variants**: default, empty (no gold, no charm slots free), error, loading if any, locked content, gamepad vs keyboard variants. Table of state, trigger, what changes.
7. **Interaction Map**: per component, action, keyboard/mouse/gamepad input, immediate feedback, outcome. Use the project's input map (parry, dodge, draw, pause) and note where UI actions reuse them. Nothing needs mouse precision on gamepad.
8. **Data Requirements**: data, owner, read/write, update trigger, null handling.
9. **Events Fired**: player action to signal/event or "none" with reason; flag anything touching saved state (`user://save.json`, `Meta`).
10. **Transitions and Animations**: enter, exit, at least one state-change animation; reduced-motion alternative for anything flashing or shaking.
11. **Input Method Completeness**: per method (keyboard, mouse, gamepad): reachable, focus order, visible focus, Esc/back, modal focus trap, hit-target size at 640x360, controller disconnect. Tick only what the Interaction Map already specifies; list the rest under Open Questions.
12. **Accessibility**: keyboard-only and gamepad-only paths, contrast and minimum text size at 640x360, nothing by color alone, reduced motion, no flashing without a setting.
13. **Localization**: longest strings and fit; flag any element that breaks at 40% text expansion; locale-formatted numbers (Ki uses 1.2K/3.4M/5.6B short format). Note if PROJECT_CONTEXT puts localization later.
14. **Acceptance Criteria**: at least 5 checkbox criteria a tester can verify without other docs: one navigation, one empty/error state, one accessibility, one specific to the screen's purpose (a performance criterion only with a number the owner supplied).
15. **Open Questions**.

Per section: state what it must contain, ask only what you cannot derive, offer options where a real choice exists, draft, get the owner's go-ahead, write it.

## HUD mode

Order differs: start with philosophy, then information architecture, only then layout.

1. **HUD Philosophy** in 1-2 sentences. The pillar is the bet, so the pot decision must be readable at a glance.
2. **Information Architecture**: inventory everything the duel must show (HP, Ki and pot, kill-line mark on the Ki meter, foe HP, streak, gold, charms and omens, strike tells and travel to the parry ring, popups, prompts such as "Cash out now = KILL. Or ride it higher?"). Categorize each as Must Show, Contextual, On Demand or Hidden (done by sound or world). Step through in groups of 3-4. Conflict check: a long Must Show list against a minimal philosophy must be surfaced.
3. **Layout Zones** (2-3 options): the strike lane and parry ring and both fighters are never covered; HUD never competes with tells.
4. **Element Specifications**: name, category, content, form (bar, number, icon), update behavior (core event driven), contextual trigger, animation (kill-line glow pulse, heartbeat vignette).
5. **States by Context**: duel idle, tell incoming, pot at or above kill line, bust, draw cinematic, hit stop, map, shop, paused (no exploration or dialogue states exist). Table of state, trigger, what changes.
6. **Information Hierarchy**: MUST KEEP / SHOULD KEEP / CAN HIDE / ALWAYS HIDE per element, with what carries the information when hidden (sound, glow).
7. **Visual Budget**: max simultaneous elements and screen share; what drops first.
8. **Feedback and Notifications**: popup types (PERFECT x1.6, good x1.25, WHIFF, BUST, DEFEATED, gold), position, duration, priority and queue behavior when two arrive at once.
9. **Platform Adaptation**: keyboard, mouse, gamepad glyph swapping on input device change. Windows only.
10. **Accessibility**: tells need a non-color cue (Red tell is also "!", Grab is purple glow plus shape or sound); kill-line cue not red-only; reduced-motion and reduced-flash options for heartbeat vignette, shake (up to 18), bust and draw flashes.
11. **Tuning Knobs**: player-adjustable settings (shake, flash, HUD scale) with range and default. These are settings, separate from the gameplay `Tuning` autoload.
12. **Acceptance Criteria** (5+): kill line visible at every foe HP, each tell distinguishable without color, popup queueing, a screen-share criterion, an accessibility criterion.

## Patterns mode

Catalog patterns already used in existing specs, formalize each (name, category, used in, description, spec of behavior/input/feedback/accessibility, when to use, when not), then list gaps and inconsistencies. Work in batches.

## Accessibility mode

Author the Tier Definition first, since the owner commits it (ask; recommend a baseline: color-independent tells, remappable keys and gamepad buttons, reduce flash and shake, text size option). Then sections: visual, motor (single-button actions, no holds required, timing-critical by design: say so under Known Intentional Limitations), cognitive, auditory (every audio cue has a visual counterpart; the heartbeat has a visual), per-feature matrix, test plan, known limitations. Parry timing windows are game design and stay in PROJECT_CONTEXT; do not weaken them here without the owner.

## Cross-reference check before calling a spec ready

1. Every UI requirement in PROJECT_CONTEXT for this screen has an element in the spec.
2. Patterns used are named; new ones flagged for the pattern list.
3. Entry and exit match related specs.
4. The committed accessibility tier is addressed, or its absence is an Open Question.
5. Every data-dependent element has an empty state.

Report counts for each. Next: `/ux-review <file>` to validate, then `ui-programmer` implements with the `ux-designer` and `accessibility-specialist` as consultants. Never contradict an approved spec without flagging the conflict. Never silently drop a requirement or silently expand the layout.
