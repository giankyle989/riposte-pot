---
name: quick-design
description: "Write a short spec for a small Riposte Pot change (a tuning adjustment, a minor rule tweak) that fits the current phase and does not need a PROJECT_CONTEXT rewrite."
argument-hint: "[brief description of the change]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Quick Design

The lightweight path for work under about a day or two. `docs/PROJECT_CONTEXT.md` stays the source of truth: a spec here proposes a change, and the owner decides. Specs go in `docs/specs/<kebab-title>-YYYY-MM-DD.md`, written only when asked. Follow `CLAUDE.md` for the build itself (failing test first for core changes, `tools/check.ps1`, scope-reviewer, commit).

## 1. Gate first

Read PROJECT_CONTEXT: Current phase task list, Fixed decisions, Out of scope. Refuse and say why if the change is on the out-of-scope list (multiplayer, walking or platforming levels, free movement in duels, knight or western theme, permanent stat upgrades, more than three duel actions, non-Windows platforms) or belongs to a later phase. If it changes a pillar, a fixed decision, or the three-action control set, or needs a new autoload (needs an ADR), it is not quick: tell the owner to edit PROJECT_CONTEXT or write an ADR (`docs/adr/NNNN-kebab-title.md`) first.

## 2. Classify

- **Tuning**: numbers only (parry window, Ki multiplier, strike lead, gold, price). Edit `scripts/tuning.gd` or `data/foes/*.tres`.
- **Tweak**: small behavior change, no new states (for example what a whiff lockout cancels).
- **Addition**: adds 1-2 states or interactions to an existing rule (a new charm effect, a new tell variant).
- **New small system**: standalone, under about two days, with no cross-layer ripple.

Bigger than that: stop and redirect to the owner / ADR / PROJECT_CONTEXT update.

## 3. Context scan

Read the PROJECT_CONTEXT section for the rule, the numbers in `Tuning`, related foe/charm data, `docs/ARCHITECTURE.md` layers, and existing specs in `docs/specs/` (name each, say whether it agrees; "no conflicts" alone is not enough). Decide the layer: pure rule goes in `scripts/core/` (RefCounted, `advance(dt)`, injected seeded RNG, no magic numbers); presentation goes in the view; content goes in `.tres`.

## 4. Spec

**Tuning:**
```
# Quick Spec: <title>   Type: Tuning   Date
| Parameter | Old | New | Rationale |
Source section in PROJECT_CONTEXT; within documented range? (if outside, say whether PROJECT_CONTEXT needs updating)
Effect on other numbers (windows, kill line, gold, Ki growth) - show the arithmetic
Acceptance: Tuning reads the new value; test_tuning.gd (or a rule test) asserts it; owner plays X and judges feel
```

**Tweak / Addition:**
```
# Quick Spec: <title>   Type   Layer (core/view/data)   Date
Change summary (1-2 sentences) and the player-facing reason (which pillar it serves)
Current rule: quote PROJECT_CONTEXT; New rule: precise enough to implement without questions
Time: all timing via the duel clock, never frames or animation length
Affected: core class, events emitted, view reaction, data, tests
Acceptance (testable, exact numbers): ...  Regression: ...
PROJECT_CONTEXT update needed? Which section and the new text
```

**New small system:** overview, core rules, tuning knobs (name, default, range, why; all in `Tuning`), acceptance criteria including one for the owner's feel check, ADR needed?

## 5. Finish

Show the draft, revise on request. If PROJECT_CONTEXT must change, show old vs new text and apply only on the owner's yes. Hand off: next step is the build workflow in `CLAUDE.md`; feel is the owner's verdict.
