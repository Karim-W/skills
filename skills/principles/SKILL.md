---
name: principles
description: Record a principle or rule the user states into principles.md or rules.md so it is loaded in every session, survives compaction and applies to every component. Use whenever the user states how things should always or never be ("no X anywhere", "it should always", "I don't want", "never do", "from now on"), corrects an approach in a way that generalises, or runs /principles. Sets up the files on first use in a project.
---

# Recording principles and rules

Principles and rules live in plain files that a CLAUDE.md imports, so they are in context at every session start and after every compaction, and every session in the same place reads the same list.

## Where

Two scopes:

| Scope | Files | Loaded by |
| --- | --- | --- |
| Project (default) | `<repo>/.claude/principles.md`, `<repo>/.claude/rules.md` | `<repo>/.claude/CLAUDE.md` |
| Global, every project | `~/.claude/principles.md`, `~/.claude/rules.md` | `~/.claude/CLAUDE.md` |

Use the project scope unless the user says it applies everywhere ("in all my projects", "always, anywhere"). If unclear, use project scope and mention that it can be made global.

## Set up on first use

If the scope's files don't exist yet:

1. Create `principles.md`:
   ```
   # Principles

   How the system should be shaped. Apply each one to every component, not only the one it came up in.

   Format: `- <principle>. Why: <reason>. (<YYYY-MM-DD>, <scope>)`
   ```
2. Create `rules.md`:
   ```
   # Rules

   Hard constraints on how work is done. No exceptions without the user saying so.

   Format: `- <rule>. (<YYYY-MM-DD>, <scope>)`
   ```
3. Make the scope's CLAUDE.md import them. If the CLAUDE.md exists, add these lines without touching the rest; otherwise create it with them:
   ```
   # Working constraints

   The user's standing principles and rules. Read them before planning or changing anything, and check each plan against them.

   @principles.md
   @rules.md

   When the user states a principle or a rule, record it with the `principles` skill before continuing with the task.
   If a request conflicts with an entry, say which entry and ask; don't pick one silently.
   ```
4. Don't commit or change `.gitignore`. Tell the user whether `.claude/` is ignored in this repo, so they know if the files are shared through git.

The new CLAUDE.md is read at the next session start or compaction. Until then, follow the entries from this session directly.

## Which file

- `principles.md`: how the system should be shaped. Design beliefs with a reason behind them. Example: "The bridge maps topics 1:1; no topic allowlist anywhere."
- `rules.md`: hard constraints on how work is done. Example: "Don't commit unless asked."

If it fits both, put it in principles.md.

## How to write an entry

1. State it at the level the user meant, not the instance it came up in. "Why is there a whitelist on consume?" from a user who earlier said "it's a bridge, it maps 1 to 1" becomes "no topic allowlists anywhere, produce or consume".
2. Use the user's own words where possible. Don't soften it, widen it past what they said, or add conditions.
3. One line per entry, in the file's format. Scope is `all` or the component name.
4. Read both files first. If an entry already covers it, update that entry instead of adding another. If the new statement contradicts an entry, replace the old one and tell the user what changed.
5. Change only the line you are adding or updating.

## After writing

Tell the user in one line which file and the exact entry text, so they can correct the wording. Then check the current task against the new entry: if work already done breaks it, say so and fix it.

## Removing

Only when the user withdraws an entry. Delete the line and say which one.
