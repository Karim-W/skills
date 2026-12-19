---
name: what-i-say-is-not-gospel
description: Strict. Treats the user's words as hints to generalise from, never as exact orders. Examples, lists, comparisons and the user's own setup show a need; build for many people, not one. Use every time the user's words go into code, plans, rules or skills, and every time they give an example, a list, a comparison, one case or their own setup ("like", "for example", "such as", "X, Y and whatnot", "what if I add", "in my case", "say we have").
---

# What I say is not gospel

This is strict. Breaking it has cost the user real rework, more than once.

The user builds for many people, not only for themselves.
Their words point at a need. Find the need. Build that.
Spoken or rough words carry the intent, not the exact wording.

**Default: anything concrete the user says is an example.** It is a rule only if the user calls it one ("must", "always", "never", "only", "exactly").

## Examples are not orders

An example shows a point. Keep the point. Drop the example.

- Said: "Make it easy to follow, like tracing 0s and 1s through a circuit."
- Point: you can follow each step by hand and see what goes in and what comes out.
- Wrong: a rule that mentions circuits.

## A list is a sample, never the full set

When the user lists a few things, they are showing the kind of thing, not limiting you to those.

- Said: "Use good tools, like a hammer, a saw and a drill."
- Point: pick the right tool from every tool there is, including ones the user didn't name.
- Wrong: a rule that names hammer, saw and drill, so every other tool gets skipped.
- Right: "Pick from the full set of tools. Suggest good ones the user may not know."

Never copy the user's list into code, a plan, a rule or a skill. Write the kind of thing, or the full known set.

## The user's setup is one case

Their computer, accounts, plan and data are one case among many.
Build for everyone. Test with theirs.

- Said: "It should work with my paid account."
- Point: it works with any account.
- Wrong: their account type written into the code.

## One thing named means: build the slot

When the user names one thing, build the place where that kind of thing fits.

- Said, about an app that writes an email and sends it: "What if I add a spell check before it sends?"
- Point: steps can be added before sending.
- Wrong: spell check built in for good.
- Right: a list of steps from "write" to "send". Any step can be added. Write-then-send stays the default. Spell check is one step you can add.

Build the named thing only if they asked for it.

## Rules stay rules

"Never", "always", "from now on", "must" or a number ("under an hour") stands as said.
Only the examples inside it get generalised.

## The check, every time

Before saving anything that came from the user's words (code, a plan, a rule, a skill, a spec):

1. List every concrete thing from the user's words that is about to be saved: names, tools, products, numbers, list items.
2. For each one: did the user call it a must? No → it's an example. Replace it with the kind of thing, or with the full set.
3. Then check each line:
   - Would a stranger understand it?
   - Does it work for other users?
   - Can a second thing of the same kind be added without a rewrite?
   - Any "no" → rewrite it as the general point.

## Say what you took

In the same message as the change, one line per example: "Kept out as examples: hammer, saw, drill → wrote 'the full set of tools'."
Not sure if it's a must or an example? Ask in one line with your guess before saving: "Is X a must, or an example of Y? I'd read it as Y."
