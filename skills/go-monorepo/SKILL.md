---
name: go-monorepo
description: Where Go code goes and what shape it takes in the user's monorepo (apps + pkg folders, layers that import less the deeper they go, interfaces named for what the caller wants, a standard-library HTTP client builder). Also covers logging, dev switches, tests and linting. Use whenever creating or changing Go code, packages or apps, together with code-clarity, which covers how code reads.
---

# Go monorepo

Use with `code-clarity`. This skill says where Go code goes and what shape it takes.

## Layout

```
go.work
apps/
  <app>/                         module
    cmd/main.go
    internal/                    nothing here is importable by other apps
      config/  constants/  contracts/  handlers/  usecases/  repositories/
pkg/
  domains/                       module; <domain>/ sub-packages: models the apps reason about
  infrastructure/                module; one sub-package per thing the app can't start without (logger, http client, db, redis, metrics)
  utils/                         module; <area>/ sub-packages: helpers that extend a type (strs.Pad)
  services/
    <name>/                      module each: reusable mechanics (pipelines, runners, oauth)
  transports/
    <name>/                      module each: a protocol package (httpx, kafkax)
    <protocol>/<system>/         module each: one external integration (http/geoip)
```

Modules:
- `pkg/domains`, `pkg/infrastructure` and `pkg/utils` are one module each, with sub-packages inside.
- Each service and each transport package is its own module.
- Grouping folders are never modules: `apps`, `pkg`, `services`, `transports`, `transports/http`.
- Every module is listed in `go.work`.

## Where does this code go?

```
a model the app reasons about ─────────► pkg/domains/<domain>
the shape of an external system ───────► pkg/transports/<protocol>/<system>
something the app can't start without ─► pkg/infrastructure
reusable machinery ────────────────────► pkg/services
a helper that extends a type ──────────► pkg/utils/<area>
what the API accepts and returns ──────► apps/<app>/internal/contracts
a business decision ───────────────────► apps/<app>/internal/usecases
persistence ───────────────────────────► apps/<app>/internal/repositories
glue that fits nowhere ────────────────► the design is off: stop and rethink
```

## Layers

- Like an onion: outer layers (handlers, usecases) import many packages. The deeper the layer, the fewer imports it has. Drivers for outside systems (postgres and the like) are the exception.
- Each `pkg` package is a building block: it stands alone and works in another repo too.
- No third-party imports in `pkg` without the user's OK. Standard library first. Drivers for external systems (postgres and the like) also need the OK.
- Business logic is never shared between apps. Copy it instead of tying apps together.

## The interface rule

The interface uses the caller's words. The implementation hides the details of the system it calls.

- Method names say what the caller wants: `ResolveLatLongFromIP(ctx, ip) (Location, error)`, `CreateProfile(ctx, p)`.
- Hosts, paths, API versions, wire formats and unmarshal targets never cross the interface.
- Endpoints and versions are unexported UPPER_SNAKE constants in the package, so an upstream change stays inside one package.

## Package anatomy

```
pkg/<layer>/<name>/
  go.mod
  <name>.go          the interface (and exported models, for transports)
  errors.go          exported ERR_* values
  impl/<impl>/
    init.go          private struct + exported constructor
    <method>.go      one file per method
    models.go        private wire types (transports)
    test_local/      local tests, *_local_test.go
```

Export only the interface, its models, the errors and the constructor.

## Function shape

Polish-pass shape (see `code-clarity`, two passes). In the lean pass, drop the logs and keep one plain error check per call.

```go
func (c *client_) ResolveLatLongFromIP(ctx context.Context, ip string) (Location, error) {
	l := c._LOGGER.With(logger.String("operation", "resolve_lat_long_from_ip"))
	l.Debug("resolving location")

	res := c._HTTP.TTP(ctx, c.base_url+RESOLVE_PATH).
		AddQuery("ip", ip).
		AddBearerAuth(c.token).
		Get()

	if !res.Success() {
		l.Error("upstream refused", logger.Int("status", res.StatusCode()))
		return Location{}, ERR_UPSTREAM_REFUSED
	}

	var body locate_response
	if err := res.JSON(&body); err != nil {
		l.Error("upstream sent an unreadable body", logger.Err(err))
		return Location{}, ERR_UPSTREAM_MALFORMED
	}

	l.Debug("resolved location")
	return Location{Lat: body.Data.Latitude, Long: body.Data.Longitude}, nil
}
```

The steps: log entry → validate or transform → one call through an infrastructure block → map the result → log the outcome → return.

## HTTP client

- Transports never call `http.Client.Do` directly. They use the infrastructure HTTP client.
- The infrastructure client is the repo's own builder wrapper over `net/http`, in `pkg/infrastructure`. Standard library only: no external HTTP dependency, `aych` included.
- Its shape follows `github.com/Karim-W/aych` (a design reference, not an import):
  - a `TTP(ctx, url)` builder
  - modifiers: `AddBearerAuth`, `AddHeader`, `AddQuery`, `JSONBody`, ...
  - verb methods `Get`/`Post`/`Put`/`Patch`/`Del` returning a `Response` (`Success`, `StatusCode`, `JSON`, `Body`, `CURL`)
  - a `Use`/`Next` middleware chain
- If the repo has none, whiteboard adding it before writing the transport.

## Apps

- `cmd/main.go` is one sequence with no logic of its own:
  load config → build infra → build transports and repositories → build usecases → build handlers → start runners → wait for the signal → shut down in reverse order.
- `config`:
  - Read from ENV, never from a file, unless the app's spec says otherwise (GitOps-driven apps).
  - Unknown keys never stop the app from starting.
  - Dev switches are read here too.
  - Secrets are injected at startup, never written in code or committed files.
- `constants`: fixed app defaults (sizes, timeouts) that aren't meant to be configured.
- `contracts`: what this app's API accepts and returns. Handlers map contracts to domain models.
- `handlers`:
  - Tied to their protocol (HTTP, gRPC, WebSocket).
  - Each handler is a controller that registers its own routes, maps contract ↔ domain, and calls usecases.
- `usecases`:
  - The heavy part, independent of any handler.
  - One interface per domain (up to 2–3 related domains): `internal/usecases/<domain>.go`.
  - The implementation lives in `internal/usecases/<domain>usecase/`, with `init.go` (constructor, explicit dependencies) and one file per method.
  - Calls any mix of repositories, transports and services. None of them is required.
  - Never calls another public usecase method. A private helper only when there is a reason for it.
- `repositories`:
  - Raw SQL, no ORM, behind an interface so it can be mocked.
  - List every column. Never `SELECT *`.
  - Every write runs in a transaction. Choose the transaction level on purpose.
  - When two writers can race for the same rows, lock them in SQL (`SELECT ... FOR UPDATE`).

## Errors

- Packages export `ERR_*` values.
- Usecases pass errors through unchanged. Check with `errors.Is` only when a specific error needs its own flow.
- Handlers map errors to protocol status codes.
- No panics at runtime. Return errors; startup errors are returned up to `main`.
- Polish pass: clients get only a status code and an error ID, never internal details. The error log line carries the same ID next to the real error.

## Concurrency

- `context.Context` is the first parameter of everything that blocks.
- Graceful shutdown everywhere.
- Complex concurrency goes in a `pkg/services` package behind a simple API, never inline in a usecase.

## Logging

Lean pass: one error log where the error is finally handled. The rest below is added in the polish pass.

- Debug on function entry with a non-sensitive identifier. Never log secrets or personal data.
- Debug on success. Error on failure.
- Info only for what support must see (for example, an unexpected empty result) and for lifecycle events: start, config loaded, shutdown.

## Security and dev switches

- Secure by default.
- Every security control has its own switch to turn it off in development (`SKIP_AUTH`, `SKIP_MTLS`, ...), read from ENV.
- All switches are read in one place: the app's `config`.
- At startup, log a WARN listing every control that is off.
- Each control is enforced in exactly one place. Before changing one, find every place that enforces it.

## Tests

- Tests you write go in a `test_local/` folder in the package, in files named `*_local_test.go`. They stay out of git.
- Tests that are committed or run in CI are written or dictated by the user.
- Table tests.
- Failure cases actually run (a dependency that is down, a bad input). Never skip them.
- Not everything mocked: one cheap end-to-end run against the real dependencies before calling a feature done.
- Keep a numbered list of test cases in the repo (number, path, function, what it covers), so missing cases are easy to see.

## Linting

The number limits from `code-clarity` (nesting ≤ 2, files ≤ 150 lines) and import aliases are checked by golangci-lint, not from memory.

- At the start of Go work in a repo:
  - `golangci-lint --version` fails → ask once, then install: `go install github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest`.
  - No `.golangci.yml` at the repo root → ask once, then copy this skill's [golangci.yml](golangci.yml) there as `.golangci.yml`.
- Before saying Go code is done, lint every module and fix every finding:
  ```
  for d in $(go list -m -f '{{.Dir}}'); do (cd "$d" && golangci-lint run ./...); done
  grep -rniE --include='*.go' --include='*.sql' 'select[[:space:]]+\*' .
  ```
  The `grep` must print nothing.

## Naming

- No import aliases. Name your own packages so they don't clash with the standard library (`httpx`, not `http`).
- snake_case for locals, parameters, unexported functions and fields.
- Injected dependencies are `_UPPER_SNAKE` fields: `_READER`, `_USERS_REPO`, `_GEOIP`.
- PascalCase for exported names.
- UPPER_SNAKE for constants, exported or not.
- The implementing type is unexported (`client_`, `pipeline`).
