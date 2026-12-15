# skills

Agent skills by [karim-w](https://github.com/karim-w). Plain `SKILL.md` folders that work with Claude Code and any other agent that reads Agent Skills.

## Skills

| Skill | What it does |
|---|---|
| [`go-app`](skills/go-app/SKILL.md) | Opinionated production Go standard: N-tier x DDD layout, interface/impl split, numeric error codes, structured logging, hand-rolled W3C trace context, ULIDs, env-only config, mocks and table tests, `scratch` images. |
| [`principles`](skills/principles/SKILL.md) | Records the user's principles and rules into files every session loads, so they survive compaction. |
| [`always-whiteboard`](skills/always-whiteboard/SKILL.md) | Whiteboard a solution with diagrams before building, then implement it as named, ordered specs. |
| [`code-clarity`](skills/code-clarity/SKILL.md) | Readable, pretty code: control flow, layout, comments, design from the books, dev overrides, honest verification. |
| [`go-monorepo`](skills/go-monorepo/SKILL.md) | Go monorepo layout: apps + pkg, onion layers, intent-named interfaces, stdlib builder HTTP client. |

## Install

### Claude Code (plugin marketplace)

```
/plugin marketplace add karim-w/skills
/plugin install go-app@karim-w-skills
```

Updates arrive when the marketplace refreshes.

### Script (any agent)

```sh
# all skills -> ~/.claude/skills
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh

# one skill
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- go-app

# into the current project (./.claude/skills)
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- --project go-app

# into another agent's skills folder
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- --dir ~/path/to/skills go-app

# pin a release
curl -fsSL https://raw.githubusercontent.com/karim-w/skills/main/install.sh | sh -s -- --ref v1.0.0 go-app
```

Run it again to update. Needs `curl` and `tar`. Prefer to read it first? It's [`install.sh`](install.sh), under 120 lines.

## Use

It triggers automatically on Go work. To force it: "use the go-app skill to scaffold a users service".

## Contributing

Issues and PRs welcome. One folder per skill under `skills/`; bump `metadata.version` in `.claude-plugin/marketplace.json` and tag a release.

## License

MIT
