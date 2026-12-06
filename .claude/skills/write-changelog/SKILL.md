---
name: write-changelog
description: Write an internal and a player-facing changelog for a Riposte Pot version from git commits since the last tag, filtering out tooling commits.
argument-hint: "[version]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(git log *), Bash(git tag --list*), Bash(git rev-parse *), Bash(git diff --stat *)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Changelog

Builds a changelog from commits. Follow `CLAUDE.md`; edit only files the task needs. Whether a change improves feel is the owner's verdict: describe what changed, never that it "feels better".

## 1. Verify the history

`git rev-parse --is-inside-work-tree`. No git or no commits: stop (`BLOCKED`), asking for a change list instead. Read `git tag --list --sort=-v:refname | head` and `git log --oneline -30`.

**Provenance filter, per commit** (this repo mixes tooling and game):
- **Game**: changes what the player plays or sees: duel rules, foes, blades, charms, omens, map, shop, art, audio, UI, balance in `Tuning` or `data/`, or a bug in those.
- **Tooling**: `tools/`, `.claude/`, `.githooks/`, `CLAUDE.md`, docs, ADRs, tests-only, lint config, check scripts. Exclude from the player changelog, and list them in the internal one only under Technical.
- **Unclear**: treat as tooling.

At least one Game commit: proceed using only those and state "N of M commits used". Zero Game commits: stop with "0 of M recent commits change the game; they describe <what>. Point me at the right range or give me the change list." Never render tooling commits as player copy: a hook fix must not turn into an invented "fixed a save problem". Check that Game commits name systems that exist in `scripts/`, `data/` or `docs/PROJECT_CONTEXT.md`; if they name a product the repo never mentions, stop.

## 2. Gather

Range: `git log --oneline <last-tag>..HEAD`. No tags: bound with `-n 100`; if that does not reach far enough, ask for a start ref instead of widening. If the version argument matches a tag, use that tag's range. Read touched `data/` and `scripts/tuning.gd` diffs (`git diff <range> -- scripts/tuning.gd data`) so balance changes carry real before and after numbers; if unreadable, say "numbers not verified". Use `docs/PROJECT_CONTEXT.md` names for foes, charms and omens. Count commits that carry no reference (an ADR number, phase task, or issue id).

## 3. Categorize

New Features (blades, charms, omens, foes, acts, modes); Improvements; Bug Fixes; Balance Changes (Tuning, foe data, prices); Technical (refactors, tooling, tests: internal only); Known Issues; Miscellaneous (vague commits). Group related commits instead of one line per commit; clean up reverts and fixups into the narrative.

## 4. Output both

Internal:
```
# Internal Changelog: <version>   Date, commits N (first..last), used N of M
New Features / Improvements / Bug Fixes (root cause, fix, commits) / Balance Changes (old -> new, design intent) / Technical / Miscellaneous / Known Issues (severity)
Metrics: commits, files changed (git diff --stat), commits without reference
```
Player-facing:
```
# What is New in <version>
New Features, Improvements, Bug Fixes ("Fixed an issue where <what the player saw>"), Balance Changes (what changed in player terms with numbers and intent, e.g. "Good parry window is now 30 ms wider"), Known Issues (honest, with workaround), thanks line
```
Player-facing rules: no file paths, class names, commit hashes, developer names or internal systems; no Technical items; write the symptom, not the code cause; use the game's own terms (pot, Ki, bust, draw, Dishonor).

## 5. Write

Ask whether to write `docs/CHANGELOG.md` ([A] add the new entry at the top of the existing file, recommended if it exists; [B] overwrite; [C] do not write). Write only the chosen option; the file holds the internal entry. Verdict: `CHANGELOG WRITTEN` or `COMPLETE` if not written. Next: `/patch-notes <version>` for styled public notes, `/release-checklist` before publishing.
