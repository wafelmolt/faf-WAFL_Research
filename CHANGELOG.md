# Changelog — [WAFL] Research (Station + Pacing)

## ResearchStation v18 / ResearchPacingPatch v6 (imported; not validated in game)
- Repository created 2026-12-09 (monorepo, two packages). History before that is tracked internally.

## Unreleased
- Both mods warn when Research Mode is not among the active mods (log `WARN` + on-screen text via `Sync.PrintText`, 15 s). Untested in game: `Sync.PrintText` display and `__active_mods` layout to be confirmed. Not done: a lobby-chat message (would need a hook on the FAF lobby, fragile).
