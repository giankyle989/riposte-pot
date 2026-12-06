---
name: localize
description: Prepare and check Riposte Pot localization (scan hardcoded UI strings, extract a Godot translation table, validate, status, translator brief, cultural review, string freeze, QA) when localization is in scope.
argument-hint: "[scan|extract|validate|status|brief|cultural-review|freeze|qa|rtl-check]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Localization

Making the game read natively in other languages: string extraction and readiness first, translation second. No subcommand: print the mode list and stop (`FAIL - missing subcommand`). Follow `CLAUDE.md`; edit only files the task needs; refuse anything on PROJECT_CONTEXT's "Out of scope" list. Check the Godot 4.7 docs for translation APIs; the model's knowledge may predate 4.7.

## Check scope first

Grep `docs/PROJECT_CONTEXT.md` for localization and languages. If it does not mention localization or places it in a later phase, say so in one line ("not in the current phase; running as readiness work only") and keep to `scan`, `extract` and `status`, which are cheap and stop new hardcoded strings from piling up. Do not translate or add languages the owner has not asked for.

## Godot conventions

- Source locale is English (`en`). Keep `tr("key")` or `Control` auto-translate with keys; message keys follow `<category>.<subcategory>.<name>` (`ui.duel.kill_prompt`, `popup.perfect`, `charm.bust_guard.desc`).
- Table: one CSV or `.po` source under `data/translations/` (propose the path; check the repo first). Each entry carries a context note: screen, max characters, placeholder meaning. Do not hand-edit generated `.translation` files, and do not hand-edit `.tscn`/`.tres` beyond trivial changes; set text from code or the editor.
- Use named or ordered placeholders via `tr("...").format({ki = ...})`, never string concatenation for sentences.
- View layer only. Core (`scripts/core/`) emits event ids and numbers, never display text; text lives in views, `scripts/ui/` and data resources. If core holds a user-facing string, that is a layering bug to report.
- Numbers: the short Ki format (1.2K, 3.4M, 5.6B) needs a per-locale decision (CJK uses 万/億 grouping). Flag it; do not decide it.
- Content data (`data/**/*.tres` foe names, charm names, descriptions) is where most strings live: extract these too.

## Modes

**scan** (read-only). Grep `scripts/`, `scenes/`, `data/` for user-facing string literals not wrapped in `tr()`: `Label.text`, `Button.text`, popups ("PERFECT x1.6", "WHIFF", "BUST!", "<FOE> DEFEATED"), prompts, charm and omen text, foe names. Also: concatenated sentences, `%s`/`%d` where named placeholders fit, locale-blind number formatting, dates and currencies, text baked into sprites in `art/`, layout that assumes left-to-right, plural or gender assumptions, hardcoded punctuation. Report file:line. If `scripts/` and `scenes/` hold no files, `NOT ASSESSED - no source to scan`, never zero hits.

**extract**. Compare the code and data strings against the existing table. Propose new keys with a context note (where, max characters, placeholder meaning, plurality). Show the diff of new entries only, then ask whether to write it. Write only the diff, never a full replacement. If a freeze is ACTIVE (see below), append the new keys to its Post-Freeze Changes and warn that these are freeze violations.

**validate** (read-only). Per locale: missing keys, placeholder mismatches (source has `{ki}` and translation drops or adds one), length over the recorded limit, plural-form count, orphaned keys (nothing references them), stale translations (source changed after), glyph coverage. Group by locale and severity. Important for this game: the 640x360 pixel font must cover each target script (Japanese, Chinese, Korean need CJK glyphs; a bitmap pixel font may not have them). Flag as BLOCKING if uncertain.

**status** (read-only). Count strings per locale: translated, missing, stale, coverage. Every cell is counted from the table; never pre-fill the source row as 100%. With no table: `NOT ASSESSED - no string table found`. Also list hardcoded strings (from scan), over-limit strings, placeholder mismatches, orphans, freeze violations.

**brief**. Translator context document per locale: game overview (a 2D duel roguelite; parry is a bet; cash out with a single killing draw), tone (feudal Japan with samurai and yokai: serious and sharp, with arcade excitement, not slapstick), player address, do-not-translate list (game name, "Ki" if kept), a glossary of game terms (pot, bust, draw, parry, Dishonor, tell, blade, charm, omen) and foe names with notes, placeholder reference, character limits (the viewport is 640x360; where no limit is recorded, aim within +30% of English length), delivery format. Source facts only from PROJECT_CONTEXT and data; leave contact blank. Ask before writing `docs/reports/translator-brief-<locale>-YYYY-MM-DD.md`.

**cultural-review**. Audit the English source and art for each target locale. This game's theme (Japanese folklore) needs special care: correct yokai names and kanji, respectful use of Shinto and Buddhist imagery (torii, shrines), samurai honorifics, accurate romanization (Mattz Art sprites may carry their own conventions), plus the standard checks: symbols and gestures, colors (white for mourning, red for danger vs luck), numbers (4 and 9 in Japanese/Chinese), idioms and humor, violence ratings (blood color and gore for DE, AU, CN), names. Table: finding, locales, severity (BLOCKING / ADVISORY / NOTE), action. Ask before writing `docs/reports/cultural-review-YYYY-MM-DD.md`.

**freeze**. Source strings are locked so translators do not chase a moving target. Check `docs/reports/freeze-status.md`. If ACTIVE, report violations since. Otherwise show the pre-freeze checklist (all screens implemented, all text final, `/localize scan` zero hardcoded, source placeholders valid, store and achievement strings final), and ask the owner whether to call it. On yes, write `docs/reports/freeze-status.md` (Status ACTIVE, date, string count). `freeze lift` asks first, sets LIFTED with reason and date, and warns that modified strings need retranslation.

**qa**. Run only for locales with delivered translations. Checks: every string displays without truncation or encoding corruption; UI overflow at 640x360 in every screen (duel prompt, shop, map, charm text); context accuracy on a sample of strings in-game; BLOCKING cultural items resolved; store-page text and age-rating text. A playthrough is the owner's job: list what to try and have the owner report back. Verdict per locale, first match wins: FAIL (any open BLOCKING), else NOT ASSESSED (any check could not run: a locale nobody played in-game cannot pass on the tables alone; name each), else PASS WITH CONDITIONS, else PASS. Findings table with IDs `LOC-001`, area, severity, status. Ask before writing `docs/reports/loc-qa-<locale>-YYYY-MM-DD.md`.

**rtl-check**. Only if the owner targets Arabic, Hebrew, Persian or Urdu. Check `Control.layout_direction` use, mirrored HUD and bars, font coverage and ligatures, concatenation order, directional icons. BLOCKING if unreadable, ADVISORY if cosmetic. Retrofitting RTL is expensive, so say that.

Dropped: a voice-over pipeline. PROJECT_CONTEXT lists no voiced dialogue. If VO is added later, recreate that mode.

## Rules

- English is always the source.
- Never edit translation files directly; show diffs first. Every entry has a context note and a character limit (enforced in validate).
- Freeze before sending strings out. Cultural review before selling in a locale.
- Do not let text drive timing: no gameplay duration may depend on string length or text animation.
- Workflow: scan, extract, freeze, brief, [translators], validate, cultural-review, qa. After qa passes, attach the report paths to `/release-checklist`.
