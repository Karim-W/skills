---
name: honest-self-check
description: Runs a blind code review by a fresh agent that knows nothing about the task, the conversation, the specs or the user's rules, so it can catch what the builder missed (half-built features, things lost in a context reset, claims that aren't true). Use when the user says "give me an honest review", "honest review", "fresh eyes", or says yes after you rated your own work and offered a review.
---

# Honest self check

You built it, so you see what you meant to build, not what is there. A reviewer with no context sees only the code.

## After every implementation

Rate your own work out of 100, honestly. List what costs points, one line each: what is missing, untested, guessed or rough. Then ask: "Want an honest review?" Skip the ask while `seniors-approval` is running, and right after its own final blind review.

## On "yes" or "give me an honest review"

Ask, in one message, each with a recommended answer:

1. **How many passes?** Recommended: 1. Each pass is a new reviewer that has never seen earlier passes.
2. **Include the rules, principles and specs?** Recommended: no, so the review is fully blind. Yes → the reviewer also checks the code against them.

## Run one pass

1. Before copying, check the new files not yet committed (`git status --short`) for secrets (keys, tokens, credentials). Anything that holds one: tell the user and leave it out.
2. Copy the code with [blind-copy.sh](blind-copy.sh) and start the reviewer, in one bash script, so the copy is deleted even if the run fails. Tested example for Claude Code:
   ```
   #!/usr/bin/env bash
   set -euo pipefail
   S=$(mktemp -d); [ -d "$S" ]
   trap 'rm -rf "$S"' EXIT
   <this skill's folder>/blind-copy.sh <repo> "$S"
   # extra reviewer files, if any, go in "$S/.senior-review/" here
   cd "$S" && claude -p --safe-mode --strict-mcp-config --tools "Read,Grep,Glob" \
     --no-session-persistence -- "<reviewer prompt>" < /dev/null > <output file outside the copy>
   ```
   - The script's header says what it copies and leaves out: no ignored files, no nested repos, no symlinks, no `.env*` (keeps `*.example`), no CLAUDE.md, AGENTS.md or `.claude/` at any depth. The copy is its own git repo, so the reviewer can't reach the project.
   - If the user said yes to including rules and specs, copy them into `"$S/.senior-review/"` and add to the prompt: "The project's rules and specs are in .senior-review/; also check the code against them."
3. The reviewer is a separate headless run of your agent tool with no instruction files, skills, plugins, hooks, connectors or memory, and only read tools. Not a subagent: subagents inherit this session's context files.
   - Other tools: use that tool's own headless mode with the same limits. If the tool can't start a run without its instruction files or with read-only tools, tell the user the review is not fully blind, and how.
   - Claude Code: `--tools` decides which tools exist; `--allowedTools` alone only skips prompts and leaves write tools in place.
   - To let the reviewer run the project's build and tests, add `Bash` to `--tools` and allow only those commands: `--allowedTools "Bash(go test:*)"`.
   - Claude Code still passes in the account's email address; nothing else about the user.
4. The reviewer prompt holds only this, never the task, the conversation or your opinion:
   > You are a senior engineer auditing this codebase for the first time, as an expert in its domain. Read it from its entry points. Report, most serious first, each with file:line and the evidence: bugs; anything that looks unfinished, stubbed or not wired up; security problems; code that is hard to read or follow; design that will be hard to change; dead code; missing or weak tests. Then rate the codebase out of 100 and say what costs the most points. Report only what the code shows.
5. Delete the run script and output file when the pass is done; the copy is already gone.

## After each pass

1. Show the findings to the user, most serious first, with the reviewer's rating next to yours.
2. Call out every place where the reviewer's view and yours differ, above all anything you said was done that the reviewer can't find in the code.
3. Mark findings that go against a choice the user made on purpose (their rules, their naming style, the lean pass leaving out polish), so real problems stand apart from deliberate choices. Show them anyway; the user decides.
4. Ask which findings to fix. Fix only those. Fixes follow the user's normal flow (whiteboard if big).
5. If more passes were asked for, run the next one on the fixed code with a brand-new reviewer.
