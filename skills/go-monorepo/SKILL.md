---
name: go-monorepo
description: How to structure and write Go in the user's monorepo style (apps + pkg, onion layers, intent-named interfaces, stdlib builder HTTP client). Use whenever creating or changing Go code, packages or apps, and with code-clarity, which covers readability and prettiness.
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
  infrastructure/                module; <pillar>/ sub-packages: what the app can't start without (logger, http client, db, redis, metrics)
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
a model my app reasons about ──────────► pkg/domains/<domain>
the shape of an external system ───────► pkg/transports/<protocol>/<system>
a pillar the app can't start without ──► pkg/infrastructure
a reusable mechanic ───────────────────► pkg/services
a helper that extends a type ──────────► pkg/utils/<area>
what my API accepts and returns ───────► apps/<app>/internal/contracts
a business decision ───────────────────► apps/<app>/internal/usecases
persistence ───────────────────────────► apps/<app>/internal/repositories
glue that fits nowhere ────────────────► design smell: stop and rethink
```

## Layers

- Onion: outer layers (handlers, usecases) import many packages. The deeper the layer, the fewer imports, except external drivers (postgres and the like).
- `pkg` packages are lego blocks: each stands alone and is reusable in another repo.
- No third-party imports in `pkg` without the user's OK. Standard library first. Drivers for external systems (postgres and the like) also need the OK.
- Business logic is never shared between apps. Duplicate it (WET) instead of coupling apps.

## The interface rule

The interface speaks the caller's language; the implementation hides the callee's.

- Method names state intent: `ResolveLatLongFromIP(ctx, ip) (Location, error)`, `CreateProfile(ctx, p)`.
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
    test_local/      my tests, *_local_test.go
```

Export only the interface, its models, the errors and the constructor.

## Function shape

```go
func (c *client_) ResolveLatLongFromIP(ctx context.Context, ip string) (Location, error) {
	l := c.l.With(logger.String("operation", "resolve_lat_long_from_ip"))
	l.Debug("resolving location")

	res := c.http.TTP(ctx, c.base_url+RESOLVE_PATH).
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
  - Dev overrides are read here too.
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
  - Every write runs in a transaction.

## Errors

- Packages export `ERR_*` values.
- Usecases pass errors through unchanged. Check with `errors.Is` only when a specific error needs its own flow.
- Handlers map errors to protocol status codes.

## Concurrency

- `context.Context` is the first parameter of everything that blocks.
- Graceful shutdown everywhere.
- Complex concurrency goes in a `pkg/services` package behind a pretty API (like pipeliner or runners), never inline in a usecase.

## Naming

- snake_case for locals, parameters, unexported functions and fields.
- Injected dependencies are `_UPPER_SNAKE` fields: `_READER`, `_USERS_REPO`, `_GEOIP`.
- PascalCase for exported names.
- UPPER_SNAKE for constants, exported or not.
- The implementing type is unexported (`client_`, `pipeline`).
