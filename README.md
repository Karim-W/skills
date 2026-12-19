# skills

Agent skills by [karim-w](https://github.com/karim-w). Plain `SKILL.md` folders that work with Claude Code and any other agent that reads Agent Skills.

## Skills

| Skill | What it does |
|---|---|
| [`principles`](skills/principles/SKILL.md) | Records the user's standing rules into a rules.md every session loads, so they survive compaction. |
| [`always-whiteboard`](skills/always-whiteboard/SKILL.md) | Whiteboard a solution with diagrams before building, then implement it as named, ordered specs. |
| [`what-i-say-is-not-gospel`](skills/what-i-say-is-not-gospel/SKILL.md) | Treats the user's words as signal to generalise from, not decrees: examples stay examples, products are built for many. |
| [`honest-self-check`](skills/honest-self-check/SKILL.md) | Blind code review by a fresh agent with no task, chat, specs or rules in its context; self-rating after every build. |
| [`seniors-approval`](skills/seniors-approval/SKILL.md) | Builds an approved plan spec by spec; each spec passes make-it-work, make-it-good and make-it-fast loops, a security audit and a load test, and needs a separate senior reviewer's approval. |
| [`always-call-me-out`](skills/always-call-me-out/SKILL.md) | Challenges the user's ideas instead of agreeing: weakest point first, what else it affects, a concrete alternative, back and forth until both agree. |
| [`always-clean-up-after-yourself`](skills/always-clean-up-after-yourself/SKILL.md) | Tracks everything made while working (files, build output, containers, processes) and deletes exactly those at the end, never by pattern. |
| [`code-clarity`](skills/code-clarity/SKILL.md) | Code people of any skill level can read and change: a measurable readability bar, lean pass first and polish pass last, plain over clever, no hidden behaviour, open for extension. |
| [`go-monorepo`](skills/go-monorepo/SKILL.md) | Go monorepo layout: apps + pkg, onion layers, intent-named interfaces, stdlib builder HTTP client. |

## Install

### Claude Code (plugin marketplace)

```
/plugin marketplace add karim-w/skills
/plugin install go-monorepo@karim-w-skills
```

Updates arrive when the marketplace refreshes.

### Script (any agent)

```sh
# all skills -> ~/.claude/skills
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh

# one skill
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- go-monorepo

# into the current project (./.claude/skills)
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- --project go-monorepo

# into another agent's skills folder
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- --dir ~/path/to/skills go-monorepo

# pin a release
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- --ref v1.0.0 go-monorepo
```

Run it again to update. Needs `curl` and `tar`. Prefer to read it first? It's [`install.sh`](install.sh), under 120 lines.

## Use

Skills trigger automatically on matching work. To force one: "use the go-monorepo skill to add a users app".

## Contributing

Issues and PRs welcome. One folder per skill under `skills/`; bump `metadata.version` in `.claude-plugin/marketplace.json` and tag a release.

## License

MIT
