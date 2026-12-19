---
name: always-whiteboard
description: 'Plans big, ambiguous or UI changes with the user before code: a whiteboard with diagrams and mockups, explicit approval, then named, ordered specs built one by one and closed out end to end. Use for changes beyond 1–2 files or that add state, contracts or data formats; any UI change; unclear requests; "let''s whiteboard this"; resuming after compaction or in a new session; when the user names a spec ("continue 02-cursor-signing"). Skipped on "just do it" or "skip whiteboarding".'
---

# Always whiteboard

Whiteboard → approval → named specs → implement in order → close out.

The user and you agree on a holistic approach first, with visual aids, and the result is written down as specs. Specs are the source of truth after a compaction: the spec name is enough to find what was decided.

## No blind implementation

Both ways. No comprehension debt: the user knows everything the code does.

- Build only once you know exactly what the user wants.
- Build nothing the user doesn't know about. Every behaviour the code gains is named in the whiteboard or a spec: states and state machines, modes, flags, defaults, retries, caches, fallbacks, background work, extra features. If code tracks a status, the status is named.
- Implementation needs something the spec doesn't name, or the spec turns out wrong → stop, describe it, update the whiteboard and the spec once approved, then continue.
- A good idea beyond the ask → propose it. Build it only after approval.
- Reporting a spec done → list every behaviour and state it added, so the user's picture of the app matches the code.

## When it applies

- **Whiteboard by yourself** when the change is:
  - big: beyond 1–2 files, or adds state, a contract or a data format;
  - ambiguous: you can't state the result in one sentence;
  - UI: anything the user will see.
- **"let's whiteboard this"** (or similar) → whiteboard, whatever the size.
- **"just do it"** or **"skip whiteboarding"** → skip, for that request only. Still follow principles.md and rules.md.
- **Small and clear** (1–2 files, no new state, contract or data format, no UI, result fits in one sentence) → no whiteboard. Make the change, run a check that proves it, report what changed and what the check showed.
- Questions, explanations, running, testing and inspecting need no whiteboard.
- If unsure, whiteboard.

Until the whiteboard is approved, change no code, config or infrastructure. Reading code, read-only commands, throwaway experiments in a scratch directory and UI mockups in the feature's `mockup/` folder are fine, as research.

## 1. Whiteboard

1. Read `principles.md` and `rules.md` if the project has them, `.claude/specs/INDEX.md` if it exists, and the code involved.
2. Restate the problem and the goal in the user's terms. Settle facts yourself before asking:
   - Read the code first.
   - When the answer depends on real behaviour that reading can't show (an external API's actual response, a library's speed, whether config loads at runtime), run a throwaway test in a scratch directory and bring the result.
   - Ask the user only what is theirs to decide (scope, trade-offs, taste), a few questions at a time, each with a recommended answer.
3. Shape the whole solution, not only the part asked about. Cover each point that applies:
   - Components and how they connect.
   - Flows: the main paths, step by step, and the failure paths.
   - Contract: endpoints or interfaces, config fields, data formats.
   - Behaviour: ordering, idempotency, concurrency, limits, retries, security, what happens on failure.
   - What existing code changes and what gets removed.
   - Real choices as options with trade-offs and one recommendation.
   - Out of scope.
   - How the result will be verified.
4. Diagrams wherever there is more than one moving part:
   - In chat, ASCII boxes and arrows, so they render in a terminal: architecture, data flow, sequence of calls, state machines.
   - Mermaid in the whiteboard file where it helps.
5. Any UI change, small or big, gets two views in the same round, before UI code is written:
   1. Layout: ASCII wireframe in chat, showing what goes where.
   2. Mockup: a styled mockup the user looks at: colours, type, spacing, buttons, states (empty, loading, error). Build it in the app's own stack (same framework, components, styles) with fake data and no backend, in `.claude/specs/<feature>/mockup/`. Copy in the styles, tokens and components it needs so it runs on its own. No stack yet → plain HTML and CSS. Before showing it, open it yourself, click every control, screenshot every state and look at each screenshot; fix what's off. Then open it in a browser pane beside the terminal, with screenshots in chat; if no browser pane is available, give the localhost link.

   When the ask is vague and the mockup is expensive (several screens, many states, real styling work), settle what the ask means first, then build the mockup for that meaning only. A cheap mockup comes in the same round.

   The user reviews layout and look together. Approving the mockup approves the look. The UI spec moves the mockup code into the app and builds on it.
6. Keep the whiteboard in `.claude/specs/<feature>/whiteboard.md` and update it as the discussion moves, with a Decisions section and an Open questions section, so a compaction mid-whiteboard loses nothing. `<feature>` is a short kebab-case name.
7. Chat holds exactly five things, as bullets: the goal, the diagrams, the mockup link, the open questions (each with a recommended answer) and the path to `whiteboard.md`, plus on first use one line on whether `.claude/` is git-ignored. File lists, change lists, verification plans and notes live in `whiteboard.md`. [example.md](example.md) shows this message, a spec and both reports. After the first round, show only what changed and the open questions.
8. Iterate until the user approves explicitly ("approved", "lets do this", "go ahead"). Answering a question is not approval.

## 2. Specs

Once approved, split the whiteboard into named, ordered specs:

- One file per spec: `.claude/specs/<feature>/NN-<name>.md`, where `NN` (01, 02, ...) is the implementation order. Each spec is implementable and verifiable on its own.
- Template:
  ```
  # <feature>/NN-<name>

  Status: todo
  Whiteboard: whiteboard.md
  Depends on: <specs or none>

  ## Goal
  ## Changes
  ## Contract
  ## Behaviour
  ## Out of scope
  ## Acceptance
  ## Verification result
  ```
- Acceptance is a list of checks that pass or fail: a command and its expected output, a named test, an observable behaviour ("11th request in a minute returns 429"). Never a quality ("rate limiting works").
- Index: `.claude/specs/INDEX.md`, one line per spec: `- [todo|in-progress|done|blocked] <feature>/NN-<name>: <one-line summary>`.
- Show the user the spec names with their one-line summaries, then start on 01.

## 3. Implement

- One spec at a time, in order. Set it to in-progress in INDEX.md and the spec before starting.
- If the user changes the design midway, go back to whiteboarding for that part and update the affected specs.
- When done, run every acceptance check. Under Verification result, write each check with the command run and what it showed. Set the status to done only when every check passed; otherwise report which failed.
- Name the spec when reporting: "Done: bridge-paging/02-cursor-signing".

## 4. Close out

When every spec of a feature is done:

1. Run the whole feature end to end through the real entry point, against the whiteboard's goal and its verification plan. Each spec passing alone doesn't prove they work together.
2. Write each check, the command run and what it showed under a Close-out section in `whiteboard.md`.
3. If every check passed, add `- [done] <feature>: closed out` to INDEX.md and report "Feature done: <feature>" with what was run. If any failed, report which, and fix it as a new spec.

## Resuming

After a compaction, in a new session, or when the user names a spec: read INDEX.md, then reread the named or in-progress spec and its whiteboard before doing anything else. Don't rely on a summary of earlier conversation over the spec.

## Files

`.claude/specs/` sits at the repo root (or the working directory outside a repo). Don't commit it or change `.gitignore`. On first use, tell the user whether `.claude/` is ignored in this repo.
