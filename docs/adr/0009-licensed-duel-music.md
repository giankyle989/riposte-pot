# 0009 Licensed duel music

Status: Accepted, 2026-12-09

## Context

PROJECT_CONTEXT wants taiko and shamisen music whose intensity rises with the pot. Art is made in code (ADR 0007), and music could be too, as synthesized stems. For P2.34 the owner chose recorded royalty-free tracks instead (2026-12-09), and picked them by ear from Pixabay.

## Decision

- Duel music is three unedited Pixabay tracks under the Pixabay Content License, listed in THIRD_PARTY_NOTICES.md: Silent Blade (calm, every duel), Fight Action (intense, regular foes) and No Defeat (intense, elites and the boss).
- `DuelMusic` plays the calm and intense tracks together on the Music bus and crossfades them with equal power: an empty pot is all calm, draw damage at or past the target's HP all intense. The mix eases toward the target (rise 2/s, fall 3/s) on real time, never the duel clock, and decides nothing.
- Music sits at -8 dB under the sound effects, drops 10 dB more while paused, and fades out over 1.5 s once the duel ends.
- The tracks are not stems, so they are not beat-matched; each loops on its own length.

## Consequences

- The game's music is not original. Replacing it (commissioned or code-made) changes only the files and `DuelMusic`'s paths.
- MP3s are committed as downloaded (about 11 MB). If the export size matters, convert them to OGG.
- Map and menus have no music yet.
