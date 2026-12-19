---
name: principles
description: Saves the user's standing rules ("from now on", "never", "always", "no X anywhere", "I don't want") into a rules.md file that every session loads, so they survive a context reset and apply everywhere they fit. Use when the user says how things should always or never be, corrects you in a way that applies beyond this one case, or runs /principles. Asks whether the rule is global or for this project, sets up the file on first use, and offers an automatic check when a tool could enforce the rule.
---

# Saving rules

Rules live in a plain `rules.md` file that the instruction file your agent tool loads every session points to (CLAUDE.md in Claude Code; AGENTS.md or the tool's own file in other tools). So they are there at every session start and after every context reset, and every session in the same place reads the same list. One file holds both kinds: how the system should be built and how work is done.

## Where

| Scope | File | Loaded by |
| --- | --- | --- |
| This project | `<repo>/.claude/rules.md` | the project's instruction file (Claude Code: `<repo>/.claude/CLAUDE.md`) |
| Global, every project | `~/.claude/rules.md` | the tool's global instruction file (Claude Code: `~/.claude/CLAUDE.md`) |

Other tools: use the folder and instruction file that tool loads every session.

Unless the user already said ("in all my projects", "just here"), ask before writing: "Global or this project only?", with a recommendation:
- How the user works with you (process, talking, reviews, working style) → recommend global.
- How one system is built (this app's API, this repo's folders) → recommend this project.

If the reason is missing too, ask both in one message.

## First use

If the scope has no `rules.md` yet, copy it from this skill's `templates/` folder:

1. `templates/rules.md` → the scope's `rules.md`.
2. `templates/claude-md-block.md` → the scope's instruction file, so it loads `rules.md`. The file exists → add the block at the end and touch nothing else. No file → create it from the block. The block's `@rules.md` line is Claude Code's import; in a tool without imports, write "Read rules.md in this folder before any work" instead.
3. Don't commit and don't change `.gitignore`. Tell the user whether git ignores `.claude/` in this repo, so they know if the file is shared.

If the scope still has a `principles.md` from an older setup, offer to move its entries into `rules.md` and stop loading it.

The instruction file is read at the next session start or context reset. Until then, follow the new entries yourself.

## How to write an entry

1. Write it at the level the user meant, not the one case it came up in. "Why is there a Makefile here?" from a user who doesn't use them becomes "No Makefiles in any project."
2. Keep the user's own words for the rule. Don't soften it or add conditions. An example or comparison inside it becomes the general point it stands for (see `what-i-say-is-not-gospel`). The example never becomes the rule.
3. One line per entry, in the file's format. Scope is `all` or the part of the system it covers.
4. The `Why` is the reason the user gave. None given → ask once, in one short question. Still none → `Why: user's call.` Never make up a reason.
5. Read the file first. An entry already covers it → update that entry, don't add another. The new rule contradicts an entry → replace the old one and tell the user what changed.
6. Change only the line you add or update.

## After writing

Tell the user in one line which file and the exact entry, so they can fix the wording.

If a tool could enforce the entry (a lint rule, a test, a CI or pre-commit check; "No Makefiles" → fail when one shows up), offer that check in one line. Add it only on a yes.

Then check the current work against the new entry. Work already done breaks it → say so and offer to fix it.

## Removing

Only on the user's yes. Delete the line and say which one.

Every entry loads into every session, so keep the list short. Only while writing a new entry:
- An old entry is now replaced, or names something that no longer exists (a deleted part, a dropped tool) → say which and offer to remove it.
- The file has more than about 30 entries → offer one quick cleanup: list them and let the user pick what to drop.
