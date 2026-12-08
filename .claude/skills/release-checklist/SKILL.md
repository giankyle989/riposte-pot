---
name: release-checklist
description: Generate a pre-release checklist (build verification, quality gates, Windows and Steam requirements, store metadata) for a Riposte Pot build such as the itch.io playtest, the Steam demo or 1.0.
argument-hint: "[version or target: playtest | demo | 1.0]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Bash(powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1*), Bash(git status *), Bash(git log *), Bash(git tag --list*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Release Checklist

Scope the list to what this build is. Dumping every item trains the reader to skip the list. Follow `CLAUDE.md`; edit only files the task needs. The owner makes the go/no-go call; never claim the game "feels ready".

## Scope first

Read `docs/PROJECT_CONTEXT.md`: platform (Windows, Steam), the "Phases" table with each gate, and the content targets table (Phase 2 slice, Demo, Release 1.0). Items for phases not yet reached are out of scope: say so instead of listing them unchecked.

- `playtest` (Phase 2 gate): Windows build for itch.io strangers. No Steam items.
- `demo` (Phase 3): Steam demo, act 1 only. Store page, depot, wishlists.
- `1.0` (Phase 5): full content, Steam leaderboard (Champion mode, Phase 4), achievements if planned.

If the target is unclear, ask once. If PROJECT_CONTEXT does not name a storefront for the target, mark storefront items `NOT ASSESSED - store unknown` rather than inventing them. Windows only: no console, mobile, Mac or Linux rows.

## Evidence rules

State the denominator with every count: `scanned N files: M TODO, M FIXME, M HACK`. A bare `0` is ambiguous (nothing found vs nothing to search). With no files, `NOT ASSESSED - no source files found`. An item nobody could check is `- [?]` ("not assessed: the input was absent"), not `- [ ]` (work remains). Never tick from assumption.

## Gather

1. Run `powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1` for the real gate result (godot, compile, lint, magic-numbers, tests, boot). Report each stage. If you could not run it, `NOT ASSESSED`.
2. Grep `scripts/`, `scenes/`, `tests/` for `TODO`, `FIXME`, `HACK`, stray `print(`, `placeholder`, `temp_`, debug flags.
3. Open bugs: Glob `docs/reports/bug-*` if bug reports exist and read their severity and status lines; open means not closed or verified fixed. No records: `NOT ASSESSED - no bug records` (never zero).
4. `git status --porcelain` clean? Tag or commit the build is made from? (`git log -1`, `git tag`.)
5. Read `project.godot` and `export_presets.cfg` if present: version string, Windows export preset, icon, window settings (640x360 base, stretch `canvas_items`, nearest filter). No preset: `NOT ASSESSED - no export preset`.

## Checklist

```
## Release Checklist: <version/target> - Windows [Steam]
Generated: <date>

### Codebase health
- Scanned N files; TODO, FIXME, HACK counts (list all FIXME and HACK)
- tools/check.ps1: each stage pass/fail

### Build verification
- [ ] Clean Windows export from a clean tree at the tagged commit
- [ ] Exported build boots to the main scene, no errors in the log
- [ ] Version string set and matches the tag
- [ ] All data (.tres foes, blades, charms, omens) loads in the exported build; no missing resource paths
- [ ] Build size within budget (if one is stated)
- [ ] Placeholder art/audio replaced where the target requires (Phase 2 onward uses code-made art, ADR 0007; check THIRD_PARTY_NOTICES.md covers any bought audio or fonts)

### Quality gates
- Open bugs: N S1, N S2, N S3, or NOT ASSESSED
- [ ] Zero open S1 (crash, save corruption, softlock, wrong damage math)
- [ ] S2/S3 listed in Rationale as risks unless the owner requires zero
- [ ] Owner has played a full run start to finish on the exported build
- [ ] Parry/dodge/draw timing is identical in the export (duel clock only; no frame-rate dependence): verify at 60 Hz and the monitor's refresh rate
- [ ] No regression: tests for each fixed bug exist (GUT)
- [ ] Performance: stable frame rate on the owner's minimum target hardware (no number invented; ask for the target)
- [ ] Save: `user://save.json` loads after an update, survives a missing or corrupt file, Dishonor and unlocks persist

### Content complete (per target's column in the content targets table)
- [ ] Foe, blade, charm and omen counts match the target
- [ ] All player-facing text proofread; Ki display uses short format 1.2K/3.4M/5.6B
- [ ] Credits and third-party attributions complete

### Windows device
- [ ] Keyboard and mouse fully usable; full gamepad support (Xbox, PlayStation, generic) incl. menus, shop, map
- [ ] Windowed, fullscreen and resolution scaling at 1080p, 1440p, 4K, ultrawide (integer scaling, keep aspect)
- [ ] Settings save and load; input rebinding if offered

### Steam (demo and 1.0 only)
- [ ] Steamworks integration tested (only if the project uses it; leaderboard is Phase 4)
- [ ] Depot uploads and installs cleanly from a fresh account
- [ ] Store page: capsule art, trailer, screenshots, short and long descriptions, system requirements, age/content tags, wishlist counter vs the 2,000+ Next Fest gate
- [ ] Achievements and cloud saves (if planned)
- [ ] Steam content rules reviewed
Itch.io playtest: build size, page cover/screenshots/description, content tags, butler channel.

### Legal and launch (1.0)
- [ ] EULA/privacy policy if any data is collected (the game is single player; state if none is)
- [ ] Third-party licenses (GUT, fonts, music, SFX)
- [ ] Day-one patch plan, rollback plan, patch notes drafted (`/patch-notes`, `/write-changelog`)

### Go / No-Go: READY / NOT ASSESSED / NOT READY
First match wins: NOT READY if any blocking item fails; else NOT ASSESSED if any section or item is `[?]` (name each); else READY. Never bury a blocker behind NOT ASSESSED.
Rationale: blockers, risks, what remains.
Sign-off: owner.
```

Present item counts and blockers, then ask whether to save. Write only with a yes, to `docs/reports/release-checklist-<version>.md`. Next: `/write-changelog`, `/patch-notes`, then `/launch-checklist` for 1.0.
