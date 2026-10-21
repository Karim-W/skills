---
name: "go-app"
description: "Opinionated production Go standard: N-tier x DDD layout, interface/impl split, numeric error codes, structured logging, W3C tracing, ULIDs, env config, mocks/tests, scratch images. Use when writing, scaffolding, reviewing or refactoring Go code or a Go service/CLI."
---

# Go App Standard

The structure and guidelines for building consistent, production-grade Go applications, especially HTTP-based ones, so every service looks and behaves the same. Apply to **all** Go code you generate, scaffold, refactor or review.

**Scale to the ask.** A snippet or a single function follows the code rules (errors, logging, naming, early returns) but doesn't need a full scaffold. A new service or feature gets the full layout, mocks and tests. If a repo has an `AGENTS.md`, read it first; it may refine these rules for that repo.

## Non-negotiables

- **Prioritize interfaces.** Any core component exposed by a package is an interface.
  - Interfaces are generic enough to support multiple implementations.
  - Follow the Interface–Implementation Paradigm below.
- **Mocks for every interface.**
- **N-Tier × DDD.** Handlers → usecases → repositories → externals; each layer depends only on the *interface* of the layer below. Never skip a layer. `pkg/*` never imports `internal/*`.
- **Every package has a `tests/` folder** where all dependencies injected into the interface are mocked.
  - One green case and one failing case for every business validation.
  - Minimum 75% coverage; favor 100% whenever possible.
- **Follow the Scaffolding** below exactly.
- **Early returns.** No `else` after a returning branch.
- **One file per function** when implementing an interface (`get.go`, `resolve_city.go`). `init.go` holds only the struct + `Init`.
- **No panics.** CLI apps handle errors logically and `os.Exit(1)` from `main`.
- **Structured logging** — see Logging.
- **Verbose errors** — Go's `error` is extended with a custom type used across the app. See Errors.
- **Usecases / repositories / handlers are never reused across applications.** Reimplement them per app. Only `pkg/*` is shareable.
- **All configuration comes from one place:** `internal/config`, loaded from environment variables. No other package reads env.
- **W3C Trace Context everywhere**, hand-rolled (no tracing library).
- **IDs are ULIDs.**
- **Stdlib first.** Add a dependency only when it clearly earns its place. No ORMs — raw, parameterized SQL.
- **Absent values are `gopts.Option[T]`**, never `*T` or `(T, bool)`.
- **Super slim images:** static binary on `scratch`.

## Libraries

- Optional values: `github.com/karim-w/gopts` — `gopts.Some(v)`, zero value is None, `.IsSome()`, `.IsNone()`, `.Unwrap()`, `.GetOrElse(d)`. Only `Unwrap()` after an `IsSome()` check.
- Outbound HTTP in externals: `github.com/karim-w/aych` — `aych.TTP(ctx, url).AddQuery(k, v).Get()`, `resp.Success()`, `resp.Error()`, `resp.JSON(&out)`.
- Logging: Zap or `log/slog`.
- HTTP transport: gin (`transports/httpservers/ginserver`) unless the repo already uses something else.
- Tracing, ULIDs, config loading: **stdlib only**, implemented in this codebase (code below).

Only use library methods shown here or verified in the library's source/docs. Don't invent APIs; say so if you need one you can't verify.

## Scaffolding

### Single app

```
cmd/
  main.go
internal/
  config/
  handlers/
  usecases/
  repositories/
  constants/
pkg/
  infra/
  externals/
  utils/
  transports/
  domains/
docs/
```

Repo root also carries: `go.mod`, `AGENTS.md`, `Makefile`, `Dockerfile`, `.dockerignore`, `.golangci.yml`, `.env.example`.

### Monorepo (workspace)

```
go.work
apps/
  demoapp/
    go.mod
    docs/
    cmd/
      main.go
    internal/
      config/
      handlers/
      usecases/
      repositories/
      constants/
pkg/
  domains/
    go.mod
    demomodel/
      ent.go
  infra/
    logging/
      go.mod
      logger.go
    tracing/
      go.mod
      tracing.go
    utils/
      go.mod
      utility.go
    externals/
      b2bsystem/
        go.mod
        client.go
transports/
  httpservers/
    ginserver/
      go.mod
      router.go
  pubsubs/
    kafka/
      go.mod
      pubsub.go
```

### What lives where

- **cmd** — every Go app is a CLI. Flags passed as args decide how the app is wired up, e.g. the same build can start an HTTP server for app logic, another HTTP server for metrics, and a gRPC server. `main` is the composition root: config is loaded, then all dependencies are injected bottom-up, all the way to the handler. No business logic.
- **config** (internal) — the single source of configuration. Loads every value from env into a typed `Config`, validates it, and `main` passes the relevant pieces into each `Init`. Flags choose *what runs*; env decides *how it's configured*.
- **handlers** (internal) — the app/presentation layer, implementation-specific. E.g. `internal/handlers/weather.go` can hold the interface for an HTTP, gRPC or GraphQL handler.
- **usecases** (internal) — the **contracts** for the business logic layer. Presentation-agnostic; they model the business use case as input and output. Each usecase domain is one interface (a `Users` interface can have `SignUp` and `Login`). An implementation folder is created per usecase file: `internal/usecases/weather.go` → `internal/usecases/weatherusecase/init.go`, where a private struct implements the public interface (avoids import cycles).
- **repositories** (internal) — the **contracts** for the data access layer. Agnostic of presentation and usecase layers; they are the building blocks usecases compose into business functions. Each repository interface is domain-specific (a `Users` repository can have the four CRUD functions). Implementation folder per file: `internal/repositories/users.go` → `internal/repositories/usersrepository/init.go`.
- **constants** (internal) — constant values referred to across the app.
- **infra** — application infrastructure: logging, tracing, DB migrations, DB connections, Redis connections, etc.
- **utils** — utilities split by domain file (`strings.go`, `date.go`, `ids.go`).
- **domains** — models split by domain. Each domain folder has an `ent.go` with the base entity plus any models for that domain, including usecase input/output models and their `Validate()`. The `errs` package lives here (`pkg/domains/errs`).
- **transports** — packages that simplify the transport layer (HTTP, pub/sub, gRPC, Redis streams, websockets…) behind a simple API. `main` plugs handlers into these so requests reach the presentation layer; outbound transport (publishing) lives here too.
- **externals** — wrappers around any external SDK/API used as a dependency. Exact wrappers are allowed; wrappers that simplify the API are preferred. Each owns its `models.go` and sentinel errors.
- **docs** — API docs (OpenAPI).

A usecase with its mock and tests:

```
internal/usecases/
  users.go                   # interface
  mocks/users.go             # mock of the interface
  usersusecase/
    init.go                  # private struct + Init
    sign_up.go               # one file per method
    login.go
    tests/
      sign_up_test.go
      login_test.go
```

## Interface–Implementation paradigm

Public interface in the parent package; private struct in the implementation package; `Init(...)` takes interfaces and returns the interface. (Returning the interface is deliberate: every component stays swappable and mockable.)

```go
// internal/repositories/location.go
package repositories

type Location interface {
	// ResolveCity returns the optional longitude and latitude for a city.
	ResolveCity(
		ctx context.Context,
		city string,
	) (longitude gopts.Option[float64], latitude gopts.Option[float64], err error)
}
```

```go
// internal/repositories/locationrepository/init.go
package locationrepository

var _ repositories.Location = (*location)(nil)

type location struct {
	_GEOCODING_CLIENT geocoding.Client
}

func Init(
	geocoding_client geocoding.Client,
) repositories.Location {
	return &location{
		_GEOCODING_CLIENT: geocoding_client,
	}
}
```

### Conventions

- `context.Context` is the first param of anything doing I/O. Never store a context in a struct.
- Multi-line parameter lists, one per line, trailing comma.
- Doc comment on every exported identifier and every interface method.
- Named returns + bare `return`.
- Dependency fields on impl structs: `_SCREAMING_SNAKE`. Locals and params: `snake_case`.
- Enums: `SCREAMING_SNAKE` string types with `String()` and `Validate()`; no `break` in switch cases.
- Non-deterministic inputs (IDs, time) are injected (`utils.IdGenerator`, `utils.Clock`), never called directly inside usecases, so tests are deterministic.
- Time is UTC, serialized as RFC 3339. Money is never a float (integer minor units or a decimal string).
- Keep interfaces small and focused on one domain.
- Use generics when they remove real duplication, not speculatively.
- No package-level mutable state except the logger set up in `main`. No `init()` with side effects.
- Spell-check identifiers and package names; typos in import paths are forever.

## Method shape

Scoped logger (with trace fields) → entry log → work with early returns → Error log on every failure branch → success log → return.

```go
func (r *location) ResolveCity(
	ctx context.Context,
	city string,
) (longitude gopts.Option[float64], latitude gopts.Option[float64], err error) {
	l := logger.With(
		slog.String("module", "locationrepository"),
		slog.String("operation", "resolve_city"),
		slog.String("trace_id", tracing.TraceID(ctx)),
		slog.String("city", city),
	)

	l.Debug("resolving city")

	response, err := r._GEOCODING_CLIENT.LookupCity(ctx, city)
	if err != nil {
		l.Error("city lookup failed", slog.Any("error", err))

		if errors.Is(err, geocoding.ERR_UPSTREAM_ERROR) {
			err = errs.EXTERNAL_UNREACHABLE.Entity().
				InjectMessage("geocoding unreachable")
			return
		}

		err = errs.EXTERNAL_INVALID_SERVICE.Entity().
			InjectMessage("geocoding lookup failed")
		return
	}

	if response.IsNone() || len(response.Unwrap().Results) == 0 {
		l.Error("city lookup failed", slog.String("error", "no results"))
		err = errs.DOMAIN_LOCATION_CITY_NOT_FOUND.Entity().
			InjectMessage("city not found")
		return
	}

	result := response.Unwrap().Results[0]

	longitude = gopts.Some(result.Longitude)
	latitude = gopts.Some(result.Latitude)

	l.Debug("city resolved",
		slog.Float64("longitude", result.Longitude),
		slog.Float64("latitude", result.Latitude),
	)

	return
}
```

## Config (`internal/config`)

One package, one `Load()`, env only. Every value the app needs is a typed field here; nothing else calls `os.Getenv`. Collect **all** problems before failing so one boot shows every missing/invalid variable.

```go
package config

type Config struct {
	AppEnv          string
	LogLevel        string
	HTTPAddr        string
	AdminAddr       string
	DatabaseURL     string
	GeocodingURL    string
	HTTPTimeout     time.Duration
	DrainDelay      time.Duration
	ShutdownTimeout time.Duration
}

func Load() (cfg Config, err error) {
	var problems []string

	cfg.AppEnv = optional("APP_ENV", "local")
	cfg.LogLevel = optional("LOG_LEVEL", "info")
	cfg.HTTPAddr = optional("HTTP_ADDR", ":8080")
	cfg.AdminAddr = optional("ADMIN_ADDR", ":9090")
	cfg.DatabaseURL = required("DATABASE_URL", &problems)
	cfg.GeocodingURL = required("GEOCODING_URL", &problems)
	cfg.HTTPTimeout = duration("HTTP_TIMEOUT", 10*time.Second, &problems)
	cfg.DrainDelay = duration("DRAIN_DELAY", 5*time.Second, &problems)
	cfg.ShutdownTimeout = duration("SHUTDOWN_TIMEOUT", 15*time.Second, &problems)

	if len(problems) > 0 {
		err = errs.CONFIG_INVALID.Entity().
			InjectMessage(strings.Join(problems, "; "))
		return
	}

	return
}

func optional(key string, fallback string) string {
	val, ok := os.LookupEnv(key)
	if !ok || val == "" {
		return fallback
	}

	return val
}

func required(key string, problems *[]string) string {
	val, ok := os.LookupEnv(key)
	if !ok || val == "" {
		*problems = append(*problems, key+" is required")
		return ""
	}

	return val
}

func duration(key string, fallback time.Duration, problems *[]string) time.Duration {
	val, ok := os.LookupEnv(key)
	if !ok || val == "" {
		return fallback
	}

	d, err := time.ParseDuration(val)
	if err != nil {
		*problems = append(*problems, key+" must be a duration (e.g. 10s)")
		return fallback
	}

	return d
}
```

- Secrets come from env (or files mounted by the platform whose *path* is in env), never flags or code.
- Never log the config struct whole; log non-secret fields at boot.
- Every variable appears in `.env.example` with a comment.

## W3C Trace Context (`pkg/infra/tracing`)

Hand-rolled implementation of the [W3C Trace Context](https://www.w3.org/TR/trace-context/) `traceparent` / `tracestate` headers. Format: `{version}-{trace-id}-{parent-id}-{trace-flags}`, e.g. `00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01`.

```go
package tracing

type SpanContext struct {
	TraceID  string               // 32 lowercase hex, shared by the whole trace
	SpanID   string               // 16 lowercase hex, this hop
	ParentID gopts.Option[string] // caller's span, when one came in
	Flags    string               // 2 hex, "01" = sampled
	State    gopts.Option[string] // raw tracestate, propagated untouched
}

type _ctx_key struct{}

// Parse validates an inbound traceparent and starts a server span under it.
// Invalid headers return None; the caller then starts a new trace and drops tracestate.
func Parse(traceparent string) (sc gopts.Option[SpanContext]) {
	if len(traceparent) < 55 {
		return
	}

	version := traceparent[0:2]
	if !is_hex(version) || version == "ff" {
		return
	}

	if version == "00" && len(traceparent) != 55 {
		return
	}

	if len(traceparent) > 55 && traceparent[55] != '-' {
		return
	}

	if traceparent[2] != '-' || traceparent[35] != '-' || traceparent[52] != '-' {
		return
	}

	trace_id := traceparent[3:35]
	parent_id := traceparent[36:52]
	flags := traceparent[53:55]

	if !is_hex(trace_id) || is_zero(trace_id) ||
		!is_hex(parent_id) || is_zero(parent_id) ||
		!is_hex(flags) {
		return
	}

	sc = gopts.Some(SpanContext{
		TraceID:  trace_id,
		SpanID:   random_hex(8),
		ParentID: gopts.Some(parent_id),
		Flags:    flags,
	})

	return
}

// New starts a fresh trace.
func New() SpanContext {
	return SpanContext{
		TraceID: random_hex(16),
		SpanID:  random_hex(8),
		Flags:   "01",
	}
}

// Child creates the span for an outbound call (HTTP, Kafka, gRPC).
func (sc SpanContext) Child() SpanContext {
	return SpanContext{
		TraceID:  sc.TraceID,
		SpanID:   random_hex(8),
		ParentID: gopts.Some(sc.SpanID),
		Flags:    sc.Flags,
		State:    sc.State,
	}
}

// Header renders the traceparent value for this span.
func (sc SpanContext) Header() string {
	return "00-" + sc.TraceID + "-" + sc.SpanID + "-" + sc.Flags
}

func WithSpan(ctx context.Context, sc SpanContext) context.Context {
	return context.WithValue(ctx, _ctx_key{}, sc)
}

func FromContext(ctx context.Context) (sc gopts.Option[SpanContext]) {
	val, ok := ctx.Value(_ctx_key{}).(SpanContext)
	if !ok {
		return
	}

	sc = gopts.Some(val)
	return
}

func TraceID(ctx context.Context) string {
	sc := FromContext(ctx)
	if sc.IsNone() {
		return ""
	}

	return sc.Unwrap().TraceID
}

// Outbound returns the headers to attach to an outbound call made from ctx.
func Outbound(ctx context.Context) map[string]string {
	current := FromContext(ctx).GetOrElse(New())
	child := current.Child()

	headers := map[string]string{"traceparent": child.Header()}
	if child.State.IsSome() {
		headers["tracestate"] = child.State.Unwrap()
	}

	return headers
}

func random_hex(n int) string {
	b := make([]byte, n)
	_, _ = rand.Read(b) // crypto/rand never returns an error (Go 1.24+)

	return hex.EncodeToString(b)
}

func is_hex(s string) bool {
	for i := 0; i < len(s); i++ {
		c := s[i]
		if (c < '0' || c > '9') && (c < 'a' || c > 'f') {
			return false
		}
	}

	return true
}

func is_zero(s string) bool {
	return strings.Trim(s, "0") == ""
}
```

Rules:
- **Inbound** (HTTP middleware, Kafka consumer, gRPC interceptor): `Parse` the header; if None, `New()` and drop any `tracestate`; if valid and a `tracestate` came in, keep it verbatim. Store with `WithSpan`.
- **Outbound** (externals, publishers): attach `tracing.Outbound(ctx)` as headers on every call (set them through aych's header method — verify its name in the source). Kafka messages carry `traceparent`/`tracestate` as message headers.
- Upper-case hex, all-zero IDs, wrong lengths or `ff` version = invalid; start a new trace.
- Every scoped logger includes `trace_id`; the access log also has `span_id` and `parent_id`, so logs alone reconstruct the call tree.
- `errs.Entity.TransactionID` is the `trace_id`; responses echo it in an `X-Trace-Id` header.
- Tests cover `Parse`: valid, each invalid shape, future version with extra fields. Add a fuzz test.

## IDs — ULID (`pkg/utils/ids.go`)

Entity IDs are ULIDs: 26-char Crockford base32, 48-bit millisecond timestamp + 80 bits of crypto randomness, lexicographically sortable by creation time. Generated through an injected interface.

```go
package utils

type IdGenerator interface {
	// Generate returns a new ULID.
	Generate() string
}

const _crockford = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"

type ulid_generator struct {
	_NOW func() time.Time
}

func ULID() IdGenerator {
	return &ulid_generator{_NOW: time.Now}
}

func (g *ulid_generator) Generate() (id string) {
	var b [16]byte

	ms := uint64(g._NOW().UnixMilli())
	for i := 5; i >= 0; i-- {
		b[i] = byte(ms)
		ms >>= 8
	}

	_, _ = rand.Read(b[6:]) // crypto/rand never returns an error (Go 1.24+)

	hi := binary.BigEndian.Uint64(b[:8])
	lo := binary.BigEndian.Uint64(b[8:])

	var out [26]byte
	for i := 25; i >= 0; i-- {
		out[i] = _crockford[lo&31]
		lo = lo>>5 | hi<<59
		hi >>= 5
	}

	id = string(out[:])
	return
}
```

- Store as `CHAR(26)` / text. Validate inbound IDs (26 chars, Crockford alphabet, first char ≤ `7`) and return `DOMAIN_PROPERTY_INVALID` otherwise.
- ULIDs sort by time, so use them as the cursor for list pagination (`WHERE id > $1 ORDER BY id LIMIT $2`) instead of offsets.
- Order within the same millisecond is random; don't rely on it.
- Tests inject a fake `IdGenerator` returning fixed IDs.

## Domain models & validation

Usecase inputs/outputs live in `pkg/domains/<domain>/` and validate themselves, returning `errs` entities. One early return per rule:

```go
type WeatherQuery struct {
	City      gopts.Option[string]   `json:"city"`
	Latitude  gopts.Option[float64]  `json:"latitude"`
	Longitude gopts.Option[float64]  `json:"longitude"`
	Unit      units.TEMPERATURE_UNIT `json:"unit"`
}

func (q WeatherQuery) Validate() error {
	if q.Unit == "" {
		return errs.DOMAIN_PROPERTY_REQUIRED.Entity().
			InjectMessage("unit is required")
	}

	if err := q.Unit.Validate(); err != nil {
		return err
	}

	if q.City.IsNone() && (q.Latitude.IsNone() || q.Longitude.IsNone()) {
		return errs.DOMAIN_PROPERTY_REQUIRED.Entity().
			InjectMessage("city or latitude+longitude is required")
	}

	return nil
}
```

Usecases call `Validate()` first. Every rule here = one failing test case.

## Logging

Use **Zap** or **Slog**. The base logger is JSON to stdout with log level and timestamp, set up in `pkg/infra/logging`. Level comes from config.

Every function creates a dedicated logger for its scope:

```go
l := <logging_instance>.With(
	(zap/slog).String("module", <package_name>),
	(zap/slog).String("operation", <function_name>),
	(zap/slog).String("trace_id", tracing.TraceID(ctx)),
	// any args passed into the function, as long as they're not
	// too much and identify the transaction being done
)
```

- **Debug** everywhere; **Info** only when needed (startup, shutdown, access log, notable state changes).
- **Error** on every error control flow, logged once at the point it's handled with the original cause, before translating it.
- Format: `l.[Info/Debug/Error]("brief description", {params/error})`.
- Never log secrets, tokens, passwords, full auth headers or raw request bodies with PII.
- Tests use a no-op logger.

## Errors

Errors are their own package in the domain layer (`pkg/domains/errs`), one file per namespace.

```go
package errs

import (
	"errors"
	"net/http"
	"strconv"
)

type Entity struct {
	Code          int    `json:"code"`       // HTTP status
	ErrorCode     int    `json:"error_code"` // _errorCode
	Message       string `json:"message"`
	TransactionID string `json:"transaction_id"` // W3C trace-id
}

func (e Entity) Error() string {
	err_code := strconv.Itoa(e.ErrorCode)

	if e.Message == "" {
		return "Error Code: " + err_code
	}

	return err_code + ": " + e.Message
}

func (e Entity) InjectMessage(message string) Entity {
	e.Message = message

	return e
}

func (e Entity) InjectCode(code int) Entity {
	e.Code = code

	return e
}

func (e Entity) InjectTransactionID(transactionID string) Entity {
	e.TransactionID = transactionID

	return e
}

func MatchErrorCode(err error, code _errorCode) bool {
	var e Entity
	if !errors.As(err, &e) {
		return false
	}

	return e.ErrorCode == int(code)
}

func WithCode(err error, code int) Entity {
	var val Entity
	if !errors.As(err, &val) {
		return Entity{
			Code:      code,
			ErrorCode: int(UNEXPECTED_ERROR),
			Message:   err.Error(),
		}
	}

	val.Code = code

	return val
}

func WithMessage(err error, message string) Entity {
	var val Entity
	if !errors.As(err, &val) {
		return Entity{
			Code:      http.StatusInternalServerError,
			ErrorCode: int(UNEXPECTED_ERROR),
			Message:   message,
		}
	}

	val.Message = message

	return val
}

func WithTransactionID(err error, transactionID string) Entity {
	var val Entity
	if !errors.As(err, &val) {
		return Entity{
			Code:          http.StatusInternalServerError,
			ErrorCode:     int(UNEXPECTED_ERROR),
			Message:       err.Error(),
			TransactionID: transactionID,
		}
	}

	val.TransactionID = transactionID

	return val
}

type _errorCode int

func (e _errorCode) Error() string {
	return Entity{
		ErrorCode: int(e),
	}.Error()
}

func (e _errorCode) Entity() Entity {
	return Entity{
		ErrorCode: int(e),
	}
}

const (
	_BOOT_ERROR_BASE     _errorCode = 100_0000
	_CONFIG_ERROR_BASE   _errorCode = 200_0000
	_JSON_ERROR_BASE     _errorCode = 300_0000
	_IO_ERROR_BASE       _errorCode = 400_0000
	_DOMAIN_ERROR_BASE   _errorCode = 500_0000
	_SQL_ERROR_BASE      _errorCode = 600_0000
	_HTTP_ERROR_BASE     _errorCode = 700_0000
	_EXTERNAL_ERROR_BASE _errorCode = 800_0000
	_UNKNOWN_ERROR_BASE  _errorCode = 900_0000
)

// unknown_errors.go
const (
	UNKNOWN = _UNKNOWN_ERROR_BASE + iota + 1
	UNEXPECTED_ERROR
)

// config_errors.go
const (
	CONFIG_INVALID = _CONFIG_ERROR_BASE + iota + 1
	CONFIG_ENV_VAR_NOT_FOUND
	CONFIG_ENV_VAR_INVALID
)

// http_errors.go
const (
	HTTP_INVALID = _HTTP_ERROR_BASE + iota + 1
	HTTP_GENERIC_INTERNAL_ERROR
	HTTP_ROOT_LEVEL_PANIC
	HTTP_EMPTY
	HTTP_UNKNOWN
	HTTP_NOT_FOUND
	HTTP_CONFLICT
	HTTP_INVALID_ROUTER
)
```

Create dedicated codes in the enum for better handling and to make it clear where an error was thrown. Group per domain with a comment, and **only append** to an existing block — inserting in the middle shifts every `iota` value after it and breaks clients that match on codes.

```go
// domain_errors.go
const (
	DOMAIN_PROPERTY_REQUIRED = _DOMAIN_ERROR_BASE + iota + 1
	DOMAIN_PROPERTY_INVALID
	DOMAIN_VALIDATION_ERROR
	// LOCATION
	DOMAIN_LOCATION_CITY_NOT_FOUND
	// WEATHER
	DOMAIN_WEATHER_TEMPERATURE_NOT_FOUND
)
```

### Rules

- `Entity` is passed **by value**. Check with `var e errs.Entity; errors.As(err, &e)` — never assert `*errs.Entity`.
- `Code` is an HTTP status, never an `_errorCode`. Usecases set it with `.InjectCode(http.Status...)`.
- Branch with `errs.MatchErrorCode` / `errors.Is`, never string compare.
- Every `if MatchErrorCode` branch returns; don't fall through into a generic overwrite.
- Never return internal details (SQL, stack, upstream bodies) in `Message` for 5xx; log them, return a safe message.
- Flow: externals return plain sentinels → repositories translate to `errs` codes → usecases map to domain codes + HTTP status → the transport's error writer injects the trace-id and writes the `Entity`.

```go
// pkg/externals/geocoding/errs.go
var (
	ERR_UPSTREAM_ERROR  = fmt.Errorf("upstream error")  // non-2xx / unreachable
	ERR_INVALID_REQUEST = fmt.Errorf("invalid request") // bad input to the external
	ERR_PARSING_ERROR   = fmt.Errorf("parsing error")   // decode failure
)
```

```go
// usecase mapping
long_opt, lat_opt, err = u._LOCATION.ResolveCity(ctx, query.City.Unwrap())
if err != nil {
	l.Error("city resolution failed", slog.Any("error", err))

	if errs.MatchErrorCode(err, errs.DOMAIN_LOCATION_CITY_NOT_FOUND) {
		err = errs.WithCode(err, http.StatusNotFound)
		return
	}

	err = errs.WithCode(err, http.StatusBadGateway)
	return
}
```

## Handlers

Each resource handler implements the transport's controller contract (defined in `pkg/transports`, since `pkg` can't import `internal`):

```go
// pkg/transports/httpservers/ginserver/router.go
type Controller interface {
	SetupRoutes(router any) error
}
```

```go
// internal/handlers/weather.go
type weather struct {
	_USECASE usecases.Weather
}

func Weather(usecase usecases.Weather) ginserver.Controller {
	return &weather{_USECASE: usecase}
}

func (h *weather) SetupRoutes(router any) error {
	rg, ok := router.(gin.IRouter)
	if !ok {
		return errs.HTTP_INVALID_ROUTER.Entity()
	}

	v1 := rg.Group("/v1")
	v1.GET("/weather", h.Get)

	return nil
}
```

- Version routes (`/v1`).
- Parse every input and handle parse failures (400 via `errs`); never `x, _ := strconv.Parse...`.
- Build the domain input, call the usecase, write the response with `net/http` status constants.
- Pass `ctx.Request.Context()` to usecases (it carries the span), not the gin context.
- Errors always go through the transport's error writer.
- Create endpoints accept an `Idempotency-Key` header when retries could duplicate side effects.
- No business rules in handlers.

## Transports & production hardening

HTTP servers in `pkg/transports`:

- Timeouts: `ReadHeaderTimeout`, `ReadTimeout`, `WriteTimeout`, `IdleTimeout`, `MaxHeaderBytes`. Cap request bodies (`http.MaxBytesReader`).
- Middleware order: recovery → tracing → access log → routes. Recovery is the only place `recover()` appears and returns `HTTP_ROOT_LEVEL_PANIC`.
- Liveness `/healthz` (process up) and readiness `/readyz` (dependencies reachable, not draining) are separate.
- Graceful shutdown for Kubernetes: on cancel, flip readiness to 503, wait `DrainDelay` so endpoints stop routing, then `Shutdown` within `ShutdownTimeout`.
- Return errors instead of panicking; `http.ErrServerClosed` is a clean stop.
- Metrics and `pprof` live on the **admin** server only, never the public one.
- CORS only when configured.

```go
type Options struct {
	Addr            string
	Ready           gopts.Option[func(ctx context.Context) error]
	DrainDelay      time.Duration
	ShutdownTimeout time.Duration
}

func Run(
	ctx context.Context,
	opts Options,
	controllers ...Controller,
) (err error) {
	var draining atomic.Bool

	engine := gin.New()
	engine.Use(recovery(), trace(), access_log())

	engine.GET("/healthz", func(c *gin.Context) { c.Status(http.StatusOK) })
	engine.GET("/readyz", func(c *gin.Context) {
		if draining.Load() {
			c.Status(http.StatusServiceUnavailable)
			return
		}

		if opts.Ready.IsSome() {
			if ready_err := opts.Ready.Unwrap()(c.Request.Context()); ready_err != nil {
				c.Status(http.StatusServiceUnavailable)
				return
			}
		}

		c.Status(http.StatusOK)
	})

	api := engine.Group("")
	for _, c := range controllers {
		if err = c.SetupRoutes(api); err != nil {
			return
		}
	}

	srv := &http.Server{
		Addr:              opts.Addr,
		Handler:           engine,
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       15 * time.Second,
		WriteTimeout:      30 * time.Second,
		IdleTimeout:       120 * time.Second,
		MaxHeaderBytes:    1 << 20,
	}

	err_ch := make(chan error, 1)
	go func() { err_ch <- srv.ListenAndServe() }()

	select {
	case err = <-err_ch:
		if errors.Is(err, http.ErrServerClosed) {
			err = nil
		}
		return
	case <-ctx.Done():
		draining.Store(true)
		time.Sleep(opts.DrainDelay)

		shutdown_ctx, cancel := context.WithTimeout(context.Background(), opts.ShutdownTimeout)
		defer cancel()

		err = srv.Shutdown(shutdown_ctx)
		return
	}
}

func trace() gin.HandlerFunc {
	return func(c *gin.Context) {
		parsed := tracing.Parse(c.GetHeader("traceparent"))

		sc := tracing.New()
		if parsed.IsSome() {
			sc = parsed.Unwrap()

			if state := c.GetHeader("tracestate"); state != "" {
				sc.State = gopts.Some(state)
			}
		}

		c.Request = c.Request.WithContext(tracing.WithSpan(c.Request.Context(), sc))
		c.Header("X-Trace-Id", sc.TraceID)

		c.Next()
	}
}

// Error writes any error as an errs.Entity carrying the trace-id.
func Error(c *gin.Context, err error) {
	var e errs.Entity
	if !errors.As(err, &e) {
		e = errs.UNEXPECTED_ERROR.Entity().
			InjectMessage("internal error").
			InjectCode(http.StatusInternalServerError)
	}

	if e.Code < 400 || e.Code > 599 {
		e.Code = http.StatusInternalServerError
	}

	e = e.InjectTransactionID(tracing.TraceID(c.Request.Context()))

	c.AbortWithStatusJSON(e.Code, e)
}
```

The access log writes one Info line per request: `method`, `route`, `status`, `duration_ms`, `trace_id`, `span_id`, `parent_id`.

Pub/sub transports (Kafka etc.): propagate trace headers, consumers are idempotent, commit offsets only after successful processing, route poison messages to a dead-letter topic, stop cleanly on context cancellation.

Externals: every outbound call carries the request `ctx`, trace headers and a timeout from config; reuse clients; retry only idempotent operations, with backoff and a cap.

## Data access

- Raw, parameterized SQL only (`$1`/`?` placeholders). Never concatenate input into queries.
- Always pass `ctx` (`QueryContext`, `ExecContext`); always `defer rows.Close()` and check `rows.Err()`.
- Map `sql.ErrNoRows` to a `SQL_NOT_FOUND`/domain not-found code in the repository.
- Pool limits (`SetMaxOpenConns`, `SetMaxIdleConns`, `SetConnMaxLifetime`) set in `pkg/infra` from config.
- Migrations are versioned files run from `pkg/infra`, triggered by the `-migrate` flag, not on every boot.
- Cursor pagination on ULID ids; no `OFFSET` on large tables.

## Concurrency

- Every goroutine has an owner, a way to stop (context) and someone waiting on it. No fire-and-forget.
- The sender closes channels. Bound concurrency for fan-out (semaphore / worker pool).
- Protect shared state with `sync.Mutex` / `atomic`, or confine it to one goroutine; prefer the latter.
- Run tests with `-race`.

## main.go

```go
func main() {
	run_http := flag.Bool("http", false, "start the public API server")
	run_admin := flag.Bool("admin", false, "start the admin server (metrics, pprof)")
	run_migrate := flag.Bool("migrate", false, "run database migrations and exit")
	flag.Parse()

	cfg, err := config.Load()
	if err != nil {
		slog.Error("invalid config", slog.Any("error", err))
		os.Exit(1)
	}

	logger := logging.New(cfg.LogLevel)

	if !*run_http && !*run_admin && !*run_migrate {
		logger.Error("nothing to run", slog.String("hint", "pass -http, -admin and/or -migrate"))
		os.Exit(1)
	}

	if *run_migrate {
		// run migrations from pkg/infra, exit 1 on failure, exit 0 when done
	}

	// shared
	ids := utils.ULID()

	// externals
	geocoding_client := geocoding.Init(cfg.GeocodingURL, cfg.HTTPTimeout)

	// repositories
	location_repository := locationrepository.Init(geocoding_client)

	// usecases
	weather_usecase := weatherusecase.Init(location_repository, ids)

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	var wg sync.WaitGroup
	failures := make(chan error, 2)

	if *run_http {
		wg.Go(func() {
			err := ginserver.Run(ctx, ginserver.Options{
				Addr:            cfg.HTTPAddr,
				DrainDelay:      cfg.DrainDelay,
				ShutdownTimeout: cfg.ShutdownTimeout,
			}, handlers.Weather(weather_usecase))
			if err != nil {
				failures <- err
				stop()
			}
		})
	}

	if *run_admin {
		// same pattern on cfg.AdminAddr
	}

	wg.Wait()
	close(failures)

	for err := range failures {
		logger.Error("server failed", slog.Any("error", err))
		os.Exit(1)
	}
}
```

- No `os.Exit` outside `main`; it skips deferred cleanup.
- `sync.WaitGroup.Go` needs Go 1.25; otherwise `wg.Add(1)` + `defer wg.Done()`.
- Go 1.25+ sets `GOMAXPROCS` from the container CPU limit; set `GOMEMLIMIT` from the pod memory limit (~90%) in the deployment.

## Testing

**Mocks** — hand-written, one file per interface in a `mocks/` package next to the interface, with function fields so each test controls behaviour, and call counters when the test needs to assert them:

```go
// internal/repositories/mocks/location.go
package mocks

var _ repositories.Location = (*Location)(nil)

type Location struct {
	ResolveCityFn func(
		ctx context.Context,
		city string,
	) (gopts.Option[float64], gopts.Option[float64], error)
	ResolveCityCalls int
}

func (m *Location) ResolveCity(
	ctx context.Context,
	city string,
) (gopts.Option[float64], gopts.Option[float64], error) {
	m.ResolveCityCalls++

	return m.ResolveCityFn(ctx, city)
}
```

Externals get mocks too, so repositories test offline. Externals themselves are tested against `httptest.NewServer`, asserting they send a valid `traceparent`.

**Tests** — `<impl package>/tests/<function>_test.go`, `package tests`, table-driven, every dependency mocked:

```go
func TestGet(t *testing.T) {
	cases := []struct {
		name      string
		query     weather.WeatherQuery
		location  *mocks.Location
		want_code int // 0 = expect success
	}{
		{name: "green: city resolves" /* ... */},
		{name: "fail: unit missing", want_code: int(errs.DOMAIN_PROPERTY_REQUIRED) /* ... */},
		{name: "fail: city not found", want_code: int(errs.DOMAIN_LOCATION_CITY_NOT_FOUND) /* ... */},
		// one failing case per validation and per dependency error branch
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			uc := weatherusecase.Init(tc.location, fixed_ids{"01J0000000000000000000000A"})

			_, err := uc.Get(t.Context(), tc.query)

			if tc.want_code == 0 {
				if err != nil {
					t.Fatalf("unexpected error: %v", err)
				}
				return
			}

			var e errs.Entity
			if !errors.As(err, &e) || e.ErrorCode != tc.want_code {
				t.Fatalf("want code %d, got %v", tc.want_code, err)
			}
		})
	}
}
```

- Assert the error **code** and HTTP status, not the message text.
- Handlers are tested with `httptest.NewRecorder` against the real router and a mocked usecase; assert the `X-Trace-Id` header and `transaction_id` in error bodies.
- `config.Load` is tested with `t.Setenv` (missing, invalid, defaults).
- Validators, parsers and `tracing.Parse` get a fuzz test; hot paths get a benchmark.
- Tests needing real infrastructure sit behind `//go:build integration` and/or `testing.Short()`.
- Tests live in a separate package, so measure coverage with `-coverpkg`:

```sh
go test ./... -race -short -coverpkg=./... -coverprofile=cover.out && go tool cover -func=cover.out
```

## Container image — super slim

Static binary on `scratch`: no shell, no package manager, no libc. The image is roughly the size of the binary.

```dockerfile
# syntax=docker/dockerfile:1
FROM golang:1.25-alpine AS build
WORKDIR /src
RUN apk add --no-cache ca-certificates
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download
COPY . .
ARG VERSION=dev
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=linux go build \
      -trimpath -tags timetzdata \
      -ldflags="-s -w -buildid= -X main.version=${VERSION}" \
      -o /out/app ./cmd

FROM scratch
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=build /out/app /app
USER 65532:65532
ENTRYPOINT ["/app"]
CMD ["-http"]
```

- `CGO_ENABLED=0` for a fully static binary; `-tags timetzdata` embeds the timezone DB (no `/usr/share/zoneinfo` in scratch); CA certs copied for outbound TLS.
- `-s -w -trimpath -buildid=` strip symbols and paths for smaller, reproducible builds.
- Runs as non-root UID 65532. Pair with `runAsNonRoot`, `readOnlyRootFilesystem: true`, and dropped capabilities in the pod spec.
- No `HEALTHCHECK` (no shell); Kubernetes probes hit `/healthz` and `/readyz`. Debug with `kubectl debug` ephemeral containers.
- `.dockerignore` excludes `.git`, `bin/`, `cover.out`, `.env*`, docs builds.
- Monorepo: build context is the repo root, target `./apps/<app>/cmd`.

## Tooling

`Makefile` targets: `fmt`, `lint`, `test`, `cover`, `vuln`, `build`, `run`, `docker`.

- Lint with golangci-lint; enable at least `errcheck`, `govet`, `staticcheck`, `gosec`, `revive`, `errorlint`, `bodyclose`, `noctx`, `contextcheck`, `gocritic`, and `forbidigo` banning `os.Getenv`/`os.LookupEnv` outside `internal/config`.
- `govulncheck ./...` in CI.
- `AGENTS.md` in each repo, version-controlled, recording repo-specific deviations from this standard.

## Adding a feature — order of work

1. Domain model + `Validate()` (`pkg/domains/<domain>/ent.go`) and error codes (`pkg/domains/errs`, appended).
2. New config values in `internal/config` + `.env.example`.
3. External wrapper if needed (`pkg/externals/<system>/`) + sentinels + trace propagation + mock + `httptest` test.
4. Repository interface + mock + `<name>repository/` + `tests/`.
5. Usecase interface + mock + `<name>usecase/` + `tests/`.
6. Handler + route + handler test.
7. Wire in `cmd/main.go`; update `docs/` OpenAPI.

## Reviewing Go code

When asked to review, check against this file and report findings ordered by severity (correctness/security → reliability → standard violations → style), each with file:line, the problem, and the fix. Common catches: ignored errors, swapped arguments, error branches that fall through, missing timeouts, goroutine leaks, `Unwrap()` without `IsSome()`, pointer vs value type assertions on errors, env read outside `internal/config`, trace context not propagated on outbound calls, layer skipping.

## Before you finish

- [ ] `gofmt -l .` empty, `go vet ./...` and lint clean, `go build ./...` passes.
- [ ] `go test -race` passes; coverage ≥ 75% on touched packages.
- [ ] No `panic(` outside recovery middleware; no ignored errors that matter.
- [ ] Every error branch logs at Error and returns.
- [ ] Config only from `internal/config`; new vars in `.env.example`.
- [ ] Trace context parsed inbound, propagated outbound, `trace_id` in every log line.
- [ ] New IDs are ULIDs via the injected generator.
- [ ] Every outbound call has `ctx` and a timeout; every goroutine can stop.
- [ ] No layer skipping; no `internal/*` import from `pkg/*`.
- [ ] Image builds on `scratch` and runs as non-root.
- [ ] Identifiers and package names spell-checked.