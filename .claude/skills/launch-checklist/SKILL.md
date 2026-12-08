---
name: launch-checklist
description: Generate a full launch-readiness checklist for Riposte Pot's Steam launch (code, content, QA, store, legal, community, day-one plan) with owner go/no-go, or a dry run.
argument-hint: "[launch date | dry-run]"
user-invocable: true
disable-model-invocation: true
allowed-tools: Read, Glob, Grep, Write, Bash(powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1*), Bash(git status *), Bash(git log *), Bash(git tag --list*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Launch Checklist

Broader than `/release-checklist`, which covers build and store items for one build; run that first and do not repeat its rows here: reference its result. This one covers the people and day-one side for launch (Phase 5, or the demo launch if asked). One owner; no teams, on-call rotations, moderation staff or servers. Follow `CLAUDE.md`; the owner decides go/no-go. Never claim the game feels ready.

## Scope

Read `docs/PROJECT_CONTEXT.md`: platform is Windows on Steam, single player, phases and gates, content targets. Skip anything for multiplayer, servers, DDoS, auto-scaling, anti-cheat, console, mobile. Mark storefront items `NOT ASSESSED - store unknown` if PROJECT_CONTEXT does not name one. Dry-run: generate the checklist, write nothing, ask nothing, status NOT ASSESSED. No argument: target date is `not set`.

## Evidence rules

Every scan states its denominator (`scanned N files, M hits` or `NOT ASSESSED - <reason>`); a bare 0 or tick is not a result. Items nobody could check are `- [?]` ("not assessed: input absent"), distinct from `- [ ]` (work remains).

## Gather

1. Latest `/release-checklist` report in `docs/reports/`, if any.
2. `tools/check.ps1` result (run it); `git status`, last tag.
3. Grep `scripts/`, `scenes/`, `data/` for `TODO`, `FIXME`, `HACK`, `print(`, `placeholder`, `temp_`, debug flags, hard-coded dev values.
4. Bug reports in `docs/reports/bug-*` (open S1, S2).

## Checklist

1. **Code**: clean tagged build; `tools/check.ps1` green; zero FIXME; each HACK justified; no debug output or dev flags; Windows export boots; no leaked dev unlocks (`Meta` defaults sane); GUT tests all pass.
2. **Security and save**: `user://save.json` robust to missing/corrupt/old-version files; no credentials or keys in the repo; resource loading only from `res://` and the save path (run `security-audit` if available).
3. **Content**: no placeholder art or audio; all foes, blades, charms, omens at the 1.0 count; every tell readable; tutorial foe (Ronin) teaches parry, dodge and draw to new players; Dishonor 1-10 and Champion mode work; credits complete; text proofread; localization status noted if relevant.
4. **QA**: full regression passed; zero open S1; S2 either zero or documented exceptions; the owner played full runs through acts 1-3 and Champion mode; soak test passed if one exists; edge cases (window loses focus, alt-tab, gamepad unplugged mid-duel, resolution change, monitor refresh 60/144/240 Hz giving the same timing).
5. **Steam**: Steamworks tested; store page final (capsule, trailer, screenshots, descriptions, system requirements, tags, price by region); depot installs from a fresh account; achievements; leaderboard for biggest single draw; cloud saves if planned; content rules; wishlist and demo/Next Fest history; Deck compatibility only if targeted.
6. **Legal**: EULA and privacy policy as needed; third-party licenses (GUT, any fonts and audio; art is original, ADR 0007) in `THIRD_PARTY_NOTICES.md` and credits; trademark check on the name; music/SFX licensing; GDPR/CCPA only if any data is collected (state if none).
7. **Community and marketing**: launch trailer, press and influencer keys, launch-day post, social posts, Steam news post, known-issues/FAQ, support contact, patch notes for launch (`/patch-notes`).
8. **Day-one plan**: day-one patch ready if needed; hotfix path from commit to Steam depot tested and timed; rollback plan; who checks reviews, crash reports and forum during the first 72 hours (the owner, said plainly); what is a launch-day stop-ship.
9. **Accessibility**: remapping, text size, flash and shake reduction, color-independent tells.

## Confirm what only the owner can

Many items cannot be settled from the repo (Steam page, EULA, keys, pricing). For each section ask once, listing numbered unsettled items; answers are yes / no / not yet / N/A. Yes ticks `- [x]` "(confirmed by the owner)"; no and not yet go to Blocking (or Conditional if a workaround or accepted risk is named); N/A is `- N/A` and leaves the status; unanswered items stay unconfirmed and are named. Never answer for the owner. Dry-run skips this.

## Go / No-Go

```
Overall Status: READY / CONDITIONAL / NOT ASSESSED / NOT READY
```

First match wins: NOT READY if Blocking Items is non-empty; else NOT ASSESSED if any `[?]`, any section not assessed or any item unconfirmed (name each); else CONDITIONAL if Conditional Items is non-empty; else READY. Blocking: every failed check with no workaround and no accepted risk. Conditional: shortfalls with a named workaround or an owner-accepted risk. Sign-off: the owner.

Present summary (status, item count, blocking, conditional, not-assessed). Unless dry-run, ask whether to save, then write `docs/reports/launch-checklist-<date>.md`. Create nothing before the yes. Next: confirm `/release-checklist` and gates pass, then launch.
