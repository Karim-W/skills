---
name: honest-self-check
description: Runs a blind code review by a fresh agent that knows nothing about the task, the conversation, the specs or the user's rules, so it can catch what the builder missed (half-built features, things lost in a context reset, claims that aren't true). Use when the user says "give me an honest review", "honest review", "fresh eyes", or says yes after you rated your own work and offered a review.
---

# Honest self check

You built it, so you see what you meant to build, not what is there. A reviewer with no context sees only the code.

## After every implementation

Rate your own work out of 100, honestly. List what costs points, one line each: what is missing, untested, guessed or rough. Then ask: "Want an honest review?"

## On "yes" or "give me an honest review"

Ask, in one message, each with a recommended answer:

1. **How many passes?** Recommended: 1. Each pass is a new reviewer that has never seen earlier passes.
2. **Include the rules, principles and specs?** Recommended: no, so the review is fully blind. Yes → the reviewer also checks the code against them.

## Run one pass

1. Copy the current code (including uncommitted changes) to a fresh scratch folder. Leave out git history and every file that carries context:
   ```
   rsync -a --exclude .git --exclude .claude --exclude CLAUDE.md --exclude AGENTS.md \
     --exclude rules.md --exclude principles.md --exclude node_modules <repo>/ <scratch>/
   ```
   If the user said yes to including rules and specs, copy those files in after.
2. Start the reviewer as a separate Claude Code run with no user settings, no CLAUDE.md and no skills. Not a subagent: subagents inherit this session's context files.
   ```
   cd <scratch> && claude -p --setting-sources project --disable-slash-commands \
     --no-session-persistence --allowedTools "Read,Grep,Glob" -- "<reviewer prompt>" < /dev/null
   ```
   Add the project's own build and test commands to `--allowedTools` (for example `"Bash(go test:*)"`) so the reviewer can check that the code really runs.
3. The reviewer prompt holds only this, never the task, the conversation or your opinion:
   > You are a senior engineer auditing this codebase for the first time, as an expert in its domain. Read it from its entry points. Report, most serious first, each with file:line and the evidence: bugs; anything that looks unfinished, stubbed or not wired up; security problems; code that is hard to read or follow; design that will be hard to change; dead code; missing or weak tests. Then rate the codebase out of 100 and say what costs the most points. Report only what the code shows.
4. Delete the scratch folder when the pass is done.

## After each pass

1. Show the findings to the user, most serious first, with the reviewer's rating next to yours.
2. Call out every place where the reviewer's view and yours differ, above all anything you said was done that the reviewer can't find in the code.
3. Mark findings that go against a choice the user made on purpose (their rules, their naming style, the lean pass leaving out polish), so real problems stand apart from deliberate choices. Show them anyway; the user decides.
4. Ask which findings to fix. Fix only those. Fixes follow the user's normal flow (whiteboard if big).
5. If more passes were asked for, run the next one on the fixed code with a brand-new reviewer.
