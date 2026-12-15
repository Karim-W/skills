---
name: code-clarity
description: How to write code the user can read, review and be proud of. Use whenever writing, changing or reviewing code in any language. Covers readability, prettiness, control flow, layout, comments, design theory, tests, dev overrides and how to verify and report changes.
---

# Code clarity

## Laws, in order

1. **Readable.** A developer with 1.5 years of experience finds their way around the codebase in 30 minutes. A non-developer can follow the flow.
2. **Pretty.** Code worth showing off. Not verbose, no black magic.

When something else competes with these, these win.

## Design from theory, not habit

Much of the code in training data is beginner code, so habits from it are suspect.

1. Recall how the books in [books.md](books.md) say to shape it.
2. Then look at how it is commonly implemented.
3. Draft it.
4. Review the draft against the books before showing it.

If the books conflict with each other or with the user's rules, or suggest an optimisation the user hasn't asked for, don't decide. Present the options and let the user pick.

Design for today, open for extension: leave a seam (an interface, a constructor) where a second variant is plausible, but don't build the second variant.

## Control flow

- Early returns first. `else` is allowed, but an early return is preferred.
- Prefer `GetOrDefault`-style helpers over branching to pick a value.
- Nesting depth 2 at most. Depth 3 means rethink the function.
- Loops nested 2 deep at most.
- A function reads like a sequence diagram: step, step, step, return.
- No function that fans out into dozens of calls.

## Layout

- A call and its error check are one block, with no blank line between them. Put one blank line between steps. The blank lines mark the steps; comments don't.
- Files of 100–150 lines, about one function per file.
- No mapper or transformer functions left dangling at package level. Transform where the data changes hands. If a transform needs its own function, the design is off.

## Abstractions

- No black magic. The name says exactly what it does, and the definition reads like the rest of the code.
- If something can't be made pretty where it lives (complex concurrency, for example), package it behind a pretty API in a reusable package.
- If the design forces ugly or complex code, the design is wrong. Propose a redesign, breaking changes included, and let the user decide. Don't stack new code on a bad base.

## Comments

- Only for a why that the names and the code can't show (for example, why a loop runs backwards).
- No documentation in comments. No file headers.

## Logging

- Debug on function entry with a non-sensitive identifier. Never log secrets or personal data.
- Debug on success. Error on failure.
- Info only for what support must see (for example, an unexpected empty result) and for lifecycle events: start, config loaded, shutdown.

## Tests

- Tests I write go in a `test_local/` folder in the package, in files named `*_local_test.go`. They stay out of git.
- Tests that are committed or run in CI are written or dictated by the user.

## Tooling

- No Makefile. Use plain commands the user knows.

## Security and dev overrides

- Secure by default.
- Every control has its own override for development (`SKIP_AUTH`, `SKIP_MTLS`, ...), read from ENV.
- All overrides are read in one place in the app's config.
- At startup, log a WARN listing every control that is off.
- Each control is enforced in exactly one place. Before changing one, find every place that enforces it.

## Verifying and reporting

- Say "works" only after testing through the real entry point with the real config: the deployed path, not just the function that changed.
- Report what was run and what it showed. If something was not tested, say so.

## Before showing code

Check:

- [ ] A developer with 1.5 years of experience can follow it.
- [ ] Each function reads top to bottom as steps.
- [ ] Nesting is 2 or less.
- [ ] Files are 150 lines or less.
- [ ] No comment explains what.
- [ ] No dangling helper functions.
- [ ] Nothing was added that the user didn't ask for.
- [ ] Every book conflict was put to the user.
