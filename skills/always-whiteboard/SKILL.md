---
name: always-whiteboard
description: Whiteboard every solution with the user before building it, then turn the approved whiteboard into named, ordered specs that get implemented one by one and survive compaction. Use before any request that builds or changes behaviour (feature, component, refactor, API, config, infra, UI), when resuming work after compaction or in a new session, and when the user names a spec ("continue 02-cursor-signing", "go back to bridge-paging"). Skipped only when the user says "skip whiteboarding".
---

# Always whiteboard

Whiteboard → approval → named specs → implement in order.

No blind implementation. The user and you agree on a holistic approach first, with visual aids, and the result is written down as specs. Specs are the source of truth after a compaction: the spec name is enough to find what was decided.

## When it applies

- Applies to any request that builds or changes behaviour.
- Not needed for questions and explanations, for running, testing or inspecting things, or for edits the user dictates exactly ("change the port to 8443").
- If unsure, whiteboard.
- Skip: when the user says "skip whiteboarding", for that request only. Still follow principles.md and rules.md.

Until the whiteboard is approved, change no code, config or infrastructure. Reading code, read-only commands and throwaway experiments in a scratch directory are fine, as research.

## 1. Whiteboard

1. Read `principles.md` and `rules.md` if the project has them, `.claude/specs/INDEX.md` if it exists, and the code involved.
2. Restate the problem and the goal in the user's terms. Ask about what is unknown, a few questions at a time, each with a recommended answer.
3. Shape the whole solution, not only the part asked about:
   - Components and how they connect.
   - Flows: the main paths, step by step, and the failure paths.
   - Contract: endpoints or interfaces, config fields, data formats.
   - Behaviour: ordering, idempotency, concurrency, limits, retries, security, what happens on failure.
   - What existing code changes and what gets removed.
   - Real choices as options with trade-offs and one recommendation.
   - Out of scope.
   - Anything you would add beyond the ask, as a question. Never assume it in.
   - How the result will be verified.
4. Use visual aids wherever there is more than one moving part:
   - Diagrams in the chat as ASCII boxes and arrows, so they render in a terminal: architecture, data flow, sequence of calls, state machines.
   - Mermaid in the whiteboard file where it helps.
   - UI: sketch the layout in ASCII first; for real fidelity build an HTML wireframe (or an artifact page if the environment can publish them) and give the user the path or link.
5. Keep the whiteboard in `.claude/specs/<feature>/whiteboard.md` and update it as the discussion moves, with a Decisions section and an Open questions section, so a compaction mid-whiteboard loses nothing. `<feature>` is a short kebab-case name.
6. Iterate until the user approves explicitly ("approved", "lets do this", "go ahead"). Answering a question is not approval.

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
- Index: `.claude/specs/INDEX.md`, one line per spec: `- [todo|in-progress|done|blocked] <feature>/NN-<name>: <one-line summary>`.
- Show the user the spec names with their one-line summaries, then start on 01.

## 3. Implement

- One spec at a time, in order. Set it to in-progress in INDEX.md and the spec before starting.
- Build what the spec says, nothing more.
- If the spec turns out wrong or incomplete, stop and explain. Update the whiteboard and the spec with the user's approval, then continue.
- If the user changes the design midway, go back to whiteboarding for that part and update the affected specs.
- When done, run the acceptance checks, write what was run and its results under Verification result, and set the status to done.
- Name the spec when reporting: "Done: bridge-paging/02-cursor-signing".

## Resuming

After a compaction, in a new session, or when the user names a spec: read INDEX.md, then reread the named or in-progress spec and its whiteboard before doing anything else. Don't rely on a summary of earlier conversation over the spec.

## Files

`.claude/specs/` sits at the repo root (or the working directory outside a repo). Don't commit it or change `.gitignore`. On first use, tell the user whether `.claude/` is ignored in this repo.
