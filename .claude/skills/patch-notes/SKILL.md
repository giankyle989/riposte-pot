---
name: patch-notes
description: Turn the changelog or git history for a Riposte Pot version into player-facing patch notes (Steam news or itch.io devlog) in brief, detailed or full style.
argument-hint: "[version] [--style brief|detailed|full]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Bash(git log *), Bash(git tag --list*), Bash(git diff *)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Patch Notes

Translates developer changes into player language. Follow `CLAUDE.md`; edit only files the task needs. Never claim a change "feels" better; state what changed.

## Provenance check (before reading history)

Sample `git log --oneline -20`. If empty or unavailable, skip this check and use the no-data stop in Gather. Classify each commit in the range: **Game** (duel rules, foes, blades, charms, omens, map, shop, art, audio, UI, balance, or bugs in those), **Tooling** (`tools/`, `.claude/`, `.githooks/`, `CLAUDE.md`, docs, ADRs, tests-only, lint, check scripts), **Unclear** (counts as tooling). At least one Game commit: proceed using only Game commits and say "N of M used". Zero: stop with `BLOCKED` and "0 of M commits change the game; they describe <what>". Tooling commits rendered as player copy read as real changes ("hook timeout" becomes "fixed lost progress"): fluent, plausible and false. Do not do that. Game commits should name systems that exist in `scripts/`, `data/` or PROJECT_CONTEXT; otherwise stop.

## Arguments

`version` (ask if missing); `--style` brief (bullets), detailed (default, with context), full (adds developer commentary).

## Gather

- Entry for the version in `docs/CHANGELOG.md` (from `/write-changelog`).
- Fallback: `git log` between the previous tag and the target.
- Tuning and data diffs for before/after balance numbers (`git diff <range> -- scripts/tuning.gd data`); unverified numbers are labeled so.
- Bug records in `docs/reports/bug-*` if any.
- No changelog entry and no usable git log: `BLOCKED`, "run `/write-changelog <version>` first".

## Tone and template

Look for tone guidance in `docs/PATCH-NOTES-STYLE.md` or a `docs/patch-notes-template.md`; if a template exists, use its structure and headers/footers and mention that it replaced `--style`. Otherwise: player-friendly, enthusiastic but not hyperbolic, the voice of a solo dev who respects players' skill. Use the game's terms (pot, Ki, bust, draw, parry, Dishonor).

## Categorize and translate

Categories: New Content (foes, blades, charms, omens, acts, modes), Gameplay Changes (balance, mechanics), Quality of Life (UI, controller, accessibility, settings), Bug Fixes (by area: duel, map, shop, UI, saves), Performance, Known Issues. Translate: "Refactored strike resolution" becomes "Improved parry consistency" only if behavior truly changed; internal-only changes are dropped and listed for the owner's review. Keep exact numbers for balance ("Oni Brute HP 4,000 -> 3,500"; "Perfect parry multiplier x1.6 -> x1.7"). Describe symptoms, not causes ("Fixed the pot display showing the wrong value after a bust").

## Styles

Brief: `# Patch <version> - <title>` then New, Changes, Fixes, Known Issues bullets.
Detailed: title and date; Highlights (1-2 sentences); New Content (a short paragraph per feature); Gameplay Changes with a table (Change, Before, After, Reason); Quality of Life; Bug Fixes by area; Performance; Known Issues with workarounds.
Full: Detailed plus Developer Commentary in first person, only from reasons the owner or ADRs stated (never invent intent).

## Review pass

No internal jargon, file names, ticket ids or ADR numbers; balance changes carry before/after; fixes describe player experience; tone consistent; no claim about feel.

## Save

Show the notes with counts per category and the internal changes you left out. Ask: "May I write these to `docs/patch-notes/<version>.md`?" Write only on yes. Verdict `COMPLETE` (saved or shown). Next: `/release-checklist` before publishing; the owner posts them (Steam news, itch.io devlog), never you.
