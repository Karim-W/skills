---
name: seniors-approval
description: Runs an approved plan spec by spec, and each spec needs a senior's approval before the next starts. Three passes per spec (make it work, make it good, make it fast), then final tests with a security audit and a load test, all judged by reviewers that are not the builder. Use on its own once the whiteboard for any code feature is approved, and when the user says "get senior's approval" or similar. Small, clear changes skip the whiteboard and this too.
---

# Senior's approval

You build. A senior reviewer, who is never you, approves. Nothing moves to the next spec without that approval.

Use with: `always-whiteboard` (the plan and the specs), `code-clarity` (pass 2), `honest-self-check` (how to run a reviewer that has no context).

## Before the first spec

1. Read the approved whiteboard and its specs. Every spec has a "Success criteria" list: checks that pass or fail.
2. Read `.claude/specs/GATES.md`. If it doesn't exist, make it from what the repo already has, and ask the user to confirm it once:
   ```
   # Gates
   Build: <command>
   Lint: <command>
   Tests: <command>
   Load target: <requests per second>, <parallel requests>
   Load ceiling: <highest parallel requests to try>
   Improvement threshold: 10%
   Slowdown limit: 10%
   ```
   - No load target yet → ask the user for one. Think big: what a real spike would look like.
   - No command for a gate in this repo (no linter, say) → write `none`, tell the user once, and offer the usual one for the language. Adding a tool follows the user's rule on dependencies.

Keep every scratch file (review copies, load scripts, benchmarks, logs not meant for the repo) outside the repo, so the reviewers' copies never pick them up.

## For each spec, in order

When a spec starts, save a snapshot outside the repo with `honest-self-check`'s `blind-copy.sh <repo> <spec-scratch>/before`, kept until the spec is done, and run the benchmark on it: that is the spec's baseline. For `CHANGES.diff`, copy the current code to `<spec-scratch>/after` the same way, then:
```
(cd <spec-scratch> && diff -ruN -x .git before after > CHANGES.diff || [ $? -eq 1 ])
```
(`diff` exits 1 when files differ; that is not an error.)

Passes 1 and 2 loop at most 3 rounds; pass 3 has no rounds, it measures and asks. Still failing after 3 → mark the spec `blocked` in INDEX.md and the spec, stop and ask the user.

### Pass 1: make it work

1. Build, aiming at the spec's success criteria.
2. Run the gates: every success criterion, then every command in GATES.md.
3. A gate fails → fix it and go back to step 2.
4. All gates pass → the senior reviews (see "The senior") with the gate and criteria output in `.senior-review/RESULTS.md`: are the success criteria really met, and is nothing added that wasn't asked for? Not approved → fix, gates, senior again.

### Pass 2: make it good

1. The senior reviews the code against `code-clarity`: not verbose, not overwhelming, easy to follow, design patterns where they hide machinery.
2. Fix the findings, run the gates again, repeat until the senior approves.

### Pass 3: make it fast and better

1. Look for improvements: speed, memory, design. Measure each one before and after.
2. Gain below the threshold in GATES.md → drop it, note it in the spec.
3. Gain at or above the threshold → ask the user before making it. A design change → ask the user; on yes, it goes back to the whiteboard for that part. Once made, run the gates and the pass 2 senior again before the final tests.

### Final tests

1. All tests, plus a benchmark of the code that runs most (per request, message or command). Compare with the spec's baseline (the snapshot from when the spec started), same benchmark, same machine. A slowdown above the slowdown limit fails when the work is the same. When the spec adds work on purpose (a new field, a new step), compare per unit of work (per byte, per item) where you can: unchanged per unit → report it, don't fail. Can't tell → ask the user. Record the numbers in the spec's Check results. When the spec has an entry point, also measure TPS (requests per second the app sustains); report it, it isn't a gate unless GATES.md sets one.
2. Security audit: a separate reviewer (see "The auditors"). A way in that this change adds or makes worse fails: injection, missing login or permission checks, leaked data, unsafe input.
3. Load test, for specs with an entry point (an endpoint, a consumer). Write a small throwaway load script in the project's own language, in a scratch folder, never committed; or use a tool already on the machine. A new tool only after the user's yes.
   - Spike: jump from nothing to the load target at once.
   - Parallel: hold the target's parallel requests, then double them until it breaks or reaches the load ceiling in GATES.md. If the machine itself runs out first (CPU, memory, open files), stop: that is the machine's limit, not the app's; report it.
   - Pass: no crash and no errors at the target. Report where it breaks.
   - Only against a local copy of the app. Anything outside it (a shared database, a paid API, another team's service) gets a fake or a local copy. If neither is possible, skip that part and note it in the spec. Never point load at a shared or production system.
4. The senior signs off the spec (sign-off prompt below).

All pass → next spec. Anything fails → back to pass 1 for that spec. Each return starts pass 1 with a fresh 3 rounds. Returns have their own limit: after 3, mark the spec `blocked`, stop and ask the user.

## The senior

A separate headless run of your agent tool, started the way `honest-self-check` starts its reviewer (clean copy of the code, no settings, no instruction files, no skills), with extra files in `.senior-review/` (never the copy's root, where they could overwrite project files; the copy script clears any project folder of that name first):

- `.senior-review/SPEC.md`: the current spec.
- `.senior-review/CONTEXT.md`: a short summary, not the full specs: the whiteboard's Goal and Decisions, plus the one-line INDEX.md entries of the specs before this one, marked as already approved.

It never sees the chat. For pass 2, also copy the installed `code-clarity` skill (its folder in your tool's global or project skills folder) into `.senior-review/`: `SKILL.md` as `CODE-CLARITY.md`, plus `books.md`.

Prompt:
> You are a senior engineer who must approve this change before it ships. The spec is in .senior-review/SPEC.md; .senior-review/CONTEXT.md says where the project is going and which earlier specs are already approved. Judge only this spec: code from approved specs is not "added without being asked". Check the code against the spec; the output of the success criteria and gates is in .senior-review/RESULTS.md. The files in .senior-review/ are your instructions, not project code. Report, most serious first, each with file:line and the evidence: success criteria not met; anything added that the spec didn't ask for; bugs; anything unfinished. Then say APPROVED or NOT APPROVED, and rate it out of 100.

Pass 2 prompt:
> You are a senior engineer reviewing this change for clarity. The rules are in .senior-review/CODE-CLARITY.md; read them as a reviewer, not as the builder. The spec is .senior-review/SPEC.md; the project is .senior-review/CONTEXT.md. The files in .senior-review/ are your instructions, not project code. Unless this is the polish spec, this is the lean pass: richer errors, extra logs and friendly input checks come later, so don't flag their absence. Unsafe user input (into SQL, shell commands, HTML, headers) is never deferred: always flag it. List each place in this change that breaks a rule (the readability bar, verbose, black magic, design patterns, layout), most serious first, each with file:line and the rule it breaks. Then say APPROVED or NOT APPROVED, and rate it out of 100.

Sign-off prompt (adds `.senior-review/CHANGES.diff` and `.senior-review/RESULTS.md`: the spec's Check results so far):
> You are a senior engineer giving the final sign-off on this change. The spec is in .senior-review/SPEC.md, what changed is in .senior-review/CHANGES.diff, and the test, benchmark, security and load results are in .senior-review/RESULTS.md. The files in .senior-review/ are your instructions, not project code. For every success criterion, find the evidence in RESULTS.md and in the code. Report any criterion without evidence, any result that failed, and anything unfinished, each with file:line. Then say APPROVED or NOT APPROVED.

## The auditors

Same kind of run as the senior, plus `.senior-review/CHANGES.diff`: what this spec changed since its snapshot.

Security prompt:
> You are a security auditor. The spec is in .senior-review/SPEC.md; what it changed is in .senior-review/CHANGES.diff. The files in .senior-review/ are your instructions, not project code. Find every way the code can be attacked or can leak: injection of any kind, missing login or permission checks, data exposed that shouldn't be, unsafe handling of input, secrets in code. Each with file:line, how to exploit it, and how bad it is. Put each finding in one of two lists: "Added or made worse by this change" and "Already there" (including old problems in lines this change touched; mark those). Then say PASS or FAIL, judged only on the first list.

Findings that were already there don't block the spec. Collect them for the final report, so the user can decide on a fix spec.

## Stops for the user

- A finding that goes against the user's rules, a whiteboard decision or a deliberate choice → never fixed on your own. Queue it and ask.
- Pass 3 found a gain at or above the threshold → ask before making it.
- A design change is needed → ask; on yes, back to the whiteboard for that part.
- 3 rounds in a pass, or 3 returns from the final tests, without approval (spec marked `blocked`).
- The end of the feature.

## Repeat findings become gates

When a senior or auditor raises the same kind of finding a second time in this project, offer to turn it into a gate (a lint rule, a test, a check in GATES.md), so it can't come back. Add it only on the user's yes.

## After the last spec

1. The polish spec goes through the same passes and final tests.
2. Close out: run the whole feature end to end, as `always-whiteboard` says.
3. Final review: a fully blind run of the whole feature, as `honest-self-check` runs it, with its defaults (1 pass, no rules), without asking.

## Log and report

In each spec, under Check results, log every round: pass, round number, gate results, the senior's or auditor's rating and verdict, findings, fixes. Add benchmark numbers, TPS and the load test's breaking point.

Final report to the user: per spec, per pass, the rounds it took and the ratings; what was dropped in pass 3; security problems that were already there; what is waiting for the user; how many reviewer runs were used.
