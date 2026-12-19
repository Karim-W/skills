---
name: always-whiteboard
description: 'Plans big, unclear or UI changes with the user before any code: a whiteboard with diagrams and mockups, a clear yes from the user, then small numbered specs built one at a time and tested end to end. Use for changes beyond 1–2 files or that add state, an interface or a data format; any UI change; unclear requests; "let''s whiteboard this"; picking work back up after a context reset or in a new session; when the user names a spec ("continue 02-login-form"). Skipped on "just do it" or "skip whiteboarding".'
---

# Always whiteboard

Whiteboard → user says yes → numbered specs → build them in order → test the whole thing.

Agree on the whole plan with the user first, with pictures. Write the result down as specs. After a context reset, the specs are the truth: the spec name is enough to find what was decided.

## Nothing hidden, both ways

The user knows everything the code does.

- Build only once you know exactly what the user wants.
- Build nothing the user doesn't know about. Every behaviour the code gains is named in the whiteboard or a spec: states, modes, flags, defaults, retries, caches, fallbacks, background work, extra features. If the code tracks a status, name the status.
- The build needs something the spec doesn't name, or the spec is wrong → stop, say so, update the whiteboard and the spec after the user's yes, then go on.
- A good idea the user didn't ask for → suggest it. Build it only after a yes.
- When a spec is done, list every behaviour and state it added, so the user's picture matches the code.

## When to whiteboard

- **On your own**, when the change is:
  - big: more than 1–2 files, or adds state, an interface or a data format;
  - unclear: you can't say the result in one sentence;
  - UI: anything the user will see.
- **"let's whiteboard this"** (or similar) → whiteboard, whatever the size.
- **"just do it"** or **"skip whiteboarding"** → skip, for that request only. Still follow `rules.md`.
- **Small and clear** (1–2 files, no new state, interface or data format, no UI, result fits in one sentence) → no whiteboard. Make the change, run a check that proves it, report what changed and what the check showed.
- Questions, explanations, running, testing and looking around need no whiteboard.
- Not sure → whiteboard.

Until the user says yes, change no code, config or infrastructure. Allowed meanwhile: reading code, commands that change nothing, throwaway tests in a scratch folder, and UI mockups in the feature's `mockup/` folder.

## 1. Whiteboard

1. Read `rules.md` (and any older `principles.md`) if the project has them, `.claude/specs/INDEX.md` if it exists, and the code involved.
2. Say back the problem and the goal in the user's words. Find facts yourself before asking:
   - Read the code first.
   - When only running it can tell (what an outside API really returns, how fast a library is, whether config loads), run a throwaway test in a scratch folder and bring the result.
   - Ask the user only what is theirs to decide (scope, trade-offs, taste), a few questions at a time, each with your recommended answer.
3. Plan the whole solution, not only the part asked about. Cover each point that applies:
   - The parts and how they connect.
   - Flows: the main paths step by step, and what happens when things fail.
   - Interfaces: endpoints, function signatures, config fields, data formats.
   - Behaviour: order, running the same thing twice, things running at the same time, limits, retries, security, failure.
   - What existing code changes and what gets removed.
   - Real choices as options with pros and cons, and one recommendation.
   - What is left out.
   - How the result will be checked.
4. Draw a diagram wherever more than one part moves:
   - In chat: ASCII boxes and arrows, so they show in a terminal. Parts, data flow, order of calls, states.
   - In the whiteboard file: Mermaid where it helps.
5. Any UI change, small or big, gets two views in the same round, before UI code is written:
   1. Layout: an ASCII sketch in chat of what goes where.
   2. Mockup: a styled page the user can look at: colours, fonts, spacing, buttons, states (empty, loading, error). Build it with the app's own tools (same framework, components, styles), fake data and no backend, in `.claude/specs/<feature>/mockup/`. Copy in the styles and components it needs so it runs on its own. No app yet → plain HTML and CSS. Before showing it, open it yourself, click every control, screenshot every state and look at each screenshot; fix what's off. Then open it in a browser pane beside the terminal, with screenshots in chat. No browser pane → give the localhost link.

   When the ask is unclear and the mockup is big (several screens, many states, real styling work), agree on what the ask means first, then build the mockup for that meaning only. A small mockup comes in the same round.

   The user reviews layout and look together. A yes to the mockup is a yes to the look. The UI spec moves the mockup code into the app and builds on it.
6. Keep the whiteboard in `.claude/specs/<feature>/whiteboard.md`. Update it as the talk moves on, with a Decisions section and an Open questions section, so a context reset loses nothing. `<feature>` is a short-name-with-dashes.
7. Chat holds exactly five things, as bullets: the goal, the diagrams, the mockup link, the open questions (each with a recommended answer) and the path to `whiteboard.md`. On first use, add one line on whether `.claude/` is ignored by git. File lists, change lists, test plans and notes go in `whiteboard.md`. [example.md](example.md) shows this message, a spec and both reports. After the first round, show only what changed and the open questions.
8. Repeat until the user clearly says yes ("approved", "let's do this", "go ahead"). Answering a question is not a yes.

## 2. Specs

After the yes, split the whiteboard into small numbered specs:

- One file per spec: `.claude/specs/<feature>/NN-<name>.md`. `NN` (01, 02, ...) is the build order. Each spec can be built and checked on its own.
- Template:
  ```
  # <feature>/NN-<name>

  Status: todo
  Whiteboard: whiteboard.md
  Depends on: <specs or none>

  ## Goal
  ## Changes
  ## Interface
  ## Behaviour
  ## Left out
  ## Success criteria
  ## Check results
  ```
- Success criteria is a list of checks that pass or fail: a command and the output it should give, a named test, something you can see happen ("the 11th request in a minute gets 429"). Never a quality ("rate limiting works").
- The last spec of every code feature is `NN-polish`: richer errors and error codes, more logs, input checks, config mapping (see `code-clarity`, two passes). The specs before it build the lean version.
- Index: `.claude/specs/INDEX.md`, one line per spec: `- [todo|in-progress|done|blocked] <feature>/NN-<name>: <one-line summary>`.
- Show the user the spec names with their one-line summaries, then start on 01.

## 3. Build

Every whiteboarded code feature is built with `seniors-approval`: three passes and a senior's approval per spec. The steps below are what each spec must meet.

- One spec at a time, in order. Mark it in-progress in INDEX.md and in the spec before starting.
- The user changes the design midway → go back to the whiteboard for that part and update the specs it touches.
- When done, run every success criterion. Under Check results, write each check, the command you ran and what it showed. Mark it done only when every check passed; otherwise say which failed.
- Name the spec when reporting: "Done: login-form/02-error-messages".

## 4. Close out

When every spec of a feature is done:

1. Run the whole feature end to end through the real way in (the app, the command, the endpoint), against the whiteboard's goal and test plan. Each spec passing alone doesn't prove they work together.
2. Write each check, the command you ran and what it showed in a Close-out section in `whiteboard.md`.
3. Every check passed → add `- [done] <feature>/close-out: feature closed out` to INDEX.md and report "Feature done: <feature>" with what you ran. Any check failed → say which, and fix it as a new spec.

## Picking work back up

After a context reset, in a new session, or when the user names a spec: read INDEX.md, then reread the named or in-progress spec and its whiteboard before anything else. Trust the spec over any summary of earlier talk.

## Files

`.claude/specs/` sits at the repo root (or the working folder outside a repo). Don't commit it or change `.gitignore`. On first use, tell the user whether `.claude/` is ignored by git in this repo.
