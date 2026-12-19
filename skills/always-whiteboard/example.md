# Worked example: rate limiting

## Contents
- First whiteboard message in chat
- A spec
- Spec done report
- Feature done report

## First whiteboard message in chat

```
Whiteboard: rate limiting. Nothing built yet.

- Goal: cap requests per client IP; over the cap → 429 + Retry-After.

  client ──> [rateLimit middleware] ──allowed──> mux ──> handlers
                   │ over limit
                   ▼
             429 + Retry-After
             [map: ip -> bucket] <── cleanup goroutine, 1/min

- Questions (recommended in bold):
  1. Per IP or global? **Per IP**: one noisy client can't lock out everyone.
  2. Limit? **5 req/s, burst 10.**
  3. Behind a proxy? **No**: key on the IP from RemoteAddr with the port stripped (`net.SplitHostPort`), ignore X-Forwarded-For.
- Full whiteboard: .claude/specs/rate-limiting/whiteboard.md
- .claude/ is git-ignored here, so specs stay local.
```

## A spec

```
# rate-limiting/01-middleware

Status: todo
Whiteboard: whiteboard.md
Depends on: none

## Goal
Limit requests per client IP, in a layer in front of every handler.
## Changes
- New ratelimit.go; main.go wraps the mux.
## Interface
- Over limit → 429, header Retry-After: <seconds until the next token, rounded up>, body "too many requests".
## Behaviour
- State: map ip (port stripped) -> {tokens, last_refill, last_seen}, one mutex. The clock is passed in, so tests can control time.
- Background: cleanup goroutine every minute drops buckets idle > 3 min.
## Left out
- Proxy headers, shared limits across instances.
## Success criteria
- `go test ./...` passes, including `TestLimiter` with a fake clock: 10 requests from one IP → allowed, the 11th → 429 with Retry-After: 1; after 0.2 s on the fake clock → 1 more allowed.
- Two connections from the same IP (different ports) share one bucket.
- 20 quick `curl localhost:8080/hello` → at least one 429 with Retry-After: 1.
- After 2 s, `curl localhost:8080/hello` → 200.
## Check results
```

## Spec done report

```
Done: rate-limiting/01-middleware

- Added: per-IP buckets (map + mutex, port stripped), cleanup goroutine every minute, 429 + Retry-After.
- Checks:
  - `go test ./...` → ok, TestLimiter: 10 allowed, 11th 429, +1 after 0.2 s ✓
  - same IP, two ports → one bucket ✓
  - 20 curls → 11× 200, 9× 429 with Retry-After: 1 ✓
  - after 2 s → 200 ✓
```

## Feature done report

```
Feature done: rate-limiting

- End to end via `go run .`: page loads (200), 20 curls → 429s with Retry-After: 1, recovers after 2 s ✓
- Results in whiteboard.md under Close-out.
```
