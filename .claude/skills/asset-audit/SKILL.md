---
name: asset-audit
description: Read-only audit of art/ and audio/ assets for naming, format, size, import settings, orphans and missing references in the Riposte Pot Godot project.
argument-hint: "[art|audio|data|all]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(stat *), Bash(file *), Bash(od *), Bash(wc *), Bash(du *)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Asset Audit

Read-only: produces a report in conversation, changes nothing. Write a file only if asked, to `docs/reports/asset-audit-YYYY-MM-DD.md`. Never run anything but the read-only measuring commands above.

## Rule zero: no invented numbers

File sizes, PNG dimensions, sample rates and modified times need `stat`, `file`, `od` or `wc`. If you cannot measure it, the cell is `NOT ASSESSED`, never an estimate. Audio duration is not measurable with these tools: `NOT ASSESSED - duration not measurable here`.

Before reporting, list each input as FOUND or ABSENT: the standards source, the asset folders, the code that references assets. A section whose input is ABSENT is `NOT ASSESSED - NO DATA`. If everything is absent, the whole verdict is `NOT ASSESSED - NO DATA`, naming what is missing. A scan of zero files verified nothing; say which case happened. `NOT ASSESSED` is a valid, successful answer.

## 1. Standards

Read the asset standards: the art bible (a `docs/reports/art-bible-*.md` or PROJECT_CONTEXT's "Art and audio" section) and any `asset-spec` reports. Size budgets, formats and naming come from there. With no stated size budget, Size is `NOT ASSESSED - no size budget set`; suggest `/art-bible`.

## 2. Scan

Glob `art/**/*`, `audio/**/*`, `data/**/*` (skip `*.import` sidecars when counting assets, but read them for import settings; skip `.uid` files). Count is `Total assets scanned`. With zero assets, the file checks are `NOT ASSESSED - no assets`; the missing-asset search still runs.

## 3. Checks

- **Naming**: art `<category>_<name>_<variant>_<nn>.<ext>`, audio `<category>_<context>_<name>_<variant>.<ext>`, all lowercase with underscores, unless the standards say otherwise.
- **Format**: sprites PNG (lossless, no JPG). Audio WAV or OGG for SFX, OGG for music (Windows only, so no other-platform formats). Data: `.tres` files load, valid headers.
- **Pixel-art import** (read the `.import` sidecar or `project.godot`): texture filter nearest (project default), no mipmaps, no lossy compression for sprites. Dimensions fit the 640x360 viewport and the spec'd frame sizes; PNG dimensions come from the header via `od -An -tu1 -j16 -N8`. Do not demand power-of-two for 2D sprites unless an atlas standard says so.
- **Size**: against the stated budget only.
- **Licensing**: assets from Mattz Art packs or other bought packs must be covered by `THIRD_PARTY_NOTICES.md`; flag an asset folder from a third party with no entry there.
- **Orphaned**: Grep `scenes/`, `scripts/`, `data/` for each asset path (`res://art/...`). No reference found is a candidate, not proof: assets can be loaded from a built path string or only by an animation resource, so say "no reference found". If there is no code yet, Orphaned and Missing are `NOT ASSESSED - no code to search`.
- **Missing**: every `res://art/...` or `res://audio/...` path found in `.tscn`, `.tres` and `.gd` must exist.
- **Timing hygiene**: flag any asset spec or data that ties gameplay timing to an animation length (CLAUDE.md trap); timing comes from the duel clock and `Tuning`.

## 4. Report

```
# Asset Audit - <category> - <date>
Summary: scanned N; naming N; size N; format N; import N; licensing N; orphaned N; missing N; not assessed: <sections and why>
Per check: table of file, expected, actual/issue
Recommendations: one fix per violation, naming the change
Verdict: NOT ASSESSED / COMPLIANT / WARNINGS / NON-COMPLIANT
```

First match wins: NON-COMPLIANT (any size violation, or a referenced asset that does not exist); WARNINGS (only naming, format, import, licensing or orphan findings); NOT ASSESSED (scope not covered: no data, zero assets, or any section not assessed, naming which); COMPLIANT (at least one asset scanned, every section assessed, no findings).

Next: fix names, set import options in the editor (do not hand-edit `.tres`/`.import` beyond trivial changes), delete confirmed orphans only after the owner reviews them.
