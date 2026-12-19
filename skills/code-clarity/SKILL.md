---
name: code-clarity
description: How to write code that people of any skill level can read, follow and change. Use whenever writing, changing or reviewing code in any language. Covers the readability bar, working in two passes (lean first, polish last), a design pass using design patterns, plain over clever, what "verbose" and "black magic" mean, coupling, extension, comments and layout.
---

# Code clarity

Code is written for people of mixed skill, not for other AIs.
Plain and small beats clever and complete.
Write like a software engineer, not only a coder: low-level machinery spread through the codebase is slop. Put it behind a small, pretty interface or a design pattern (see the design pass).

When rules pull apart: security and correct behaviour first, then readable, then fast.

## The bar

- A developer with 1.5 years of experience can find their way around and make a change in under an hour.
- Any behaviour is understood in 1–2 jumps (go to definition), 3 at most.
- Follow by hand: pick any input and follow it from where it enters to where it ends. At each step you can see what goes in and what comes out, right at the call.
- From a log line, someone who never saw the code finds the step that failed.

## Two passes

1. **Lean pass:** as few lines as possible. A plain error check that says what failed in a few words (`find user: %w`). An error log only where the error is finally handled. Safety stays in: login and permission checks, anything that could lose data, and making user input safe before it goes into another system (SQL, shell commands, email headers, HTML).
2. **Polish pass:** the last step of a feature, planned and shown to the user. Adds richer errors and error codes, more logs, input checks, config mapping.

Fewest lines never means clever code. Plain steps beat a chain of calls the reader must picture in their head.

## Plain over clever

"Black magic" is anything a reader can't follow without knowing a trick:
- clever one-liners, long call chains, heavy generics, reflection;
- hidden flow: work started where you can't see it, global state, code that runs on import;
- a name that hides what the code does;
- a special value that changes the meaning (an empty string meaning "all"). Use a separate, named function instead.

Use the plain form instead. For patterns, see the design pass.

## Design pass

Most code you learned from is small hobby apps. Think like a software engineer, not only a coder.

1. Work out a plain solution first.
2. Then treat the full catalogue in the design books in [books.md](books.md) as the menu: design patterns of every kind (creational, structural, behavioural, architectural), SOLID and dependency injection. Pick from all of it, including less known ones, not only the familiar few. Consider the patterns that fit this kind of problem.
3. Use a pattern when it hides machinery behind a small API, often in its own package, so the reader has less to hold. Keep plain code when the pattern adds jumps and hides nothing.
4. Name each pattern you used in the report, in one line with why it fits, so the user knows it's there. A pattern the user may not know gets one extra line on what it does.

## Not verbose

Verbose means:
- **Over-guarded:** checks for things that can't happen. Check input once where it enters; trust it inside.
- **Mapping that adds nothing:** data copied into another shape just to pass it on. Use the data where it is.
- **Spin-off functions:** a simple thing split into many tiny functions, or one function doing too much. Split at the real steps.

## Only what was asked

- No hidden limits, defaults, allow-lists or hard-coded values the user didn't ask for. If one seems needed, ask.
- Nothing tied to one person's setup (their machine, account, plan). Build for any user.

## Change inside the existing code

- Make small changes inside the code that's there. Never rewrite or restyle what the user wrote.
- Follow the patterns the codebase already uses (how packages are shaped, how things are built). A new part looks like its neighbours.
- New names follow the naming style already in the code.
- If the existing design forces ugly code, say so and propose a redesign. Let the user decide.

## Few walls

- Parts talk through small interfaces, not each other's insides. A change stays in one place.
- Complex concurrency lives behind a simple API, not inline.
- Set things up with builders at startup; keep runtime code as plain functions.

## Open for extension

- An interface is named for the kind of thing, not one instance: `Notifier.Send(ctx, msg)`, not `EmailClient.SendViaSMTP(...)`.
- Build one implementation today. A new feature adds an implementation or a step; it doesn't rewrite the old one.
- Before settling a design, ask: what will the next 2 features need? Make sure they fit without a rewrite.

## Fast without fuss

- No needless copies, locks or allocations on paths that run per request.
- Nothing slow blocks the request path. No polling when an event or a signal works.
- Background work starts in one visible place and has a limit (one worker, a fixed pool). Never one new background task per item. Say in the report that it runs in the background.

## Comments

- The code explains itself. Comment only the truly tricky part, and say why, not what.
- No file headers, no docs repeating the code.

## Layout

- Early return over else. Nesting 2 deep at most.
- Files of 100–150 lines. Split by meaning, not by size alone.
- Blank lines mark the steps of a function. A call and its error check stay together.

## Example: lean pass

Before:
```go
func GetUserName(repo UserRepo, id string) (string, error) {
	if repo == nil {
		return "", errors.New("repo is nil")
	}
	if id == "" {
		return "", errors.New("id is empty")
	}
	user, err := repo.FindByID(id)
	if err != nil {
		var nf *NotFoundError
		if errors.As(err, &nf) {
			return "", fmt.Errorf("user %s not found: %w", id, err)
		}
		return "", fmt.Errorf("failed to find user: %w", err)
	}
	dto := toUserDTO(user)
	return dto.Name, nil
}
```

After:
```go
func GetUserName(repo UserRepo, id string) (string, error) {
	user, err := repo.FindByID(id)
	if err != nil {
		return "", fmt.Errorf("find user: %w", err)
	}
	return user.Name, nil
}
```

Gone: guards for things that can't happen, a branch per error type, a mapping step that added nothing.

## Before showing code

- [ ] A 1.5-year developer could change this in under an hour.
- [ ] Every behaviour is 3 jumps or fewer from where it starts.
- [ ] No guard, mapping or helper that adds nothing.
- [ ] No limit, default or feature the user didn't ask for.
- [ ] Existing code kept in its own style.
- [ ] A second kind of the same thing fits without a rewrite.
- [ ] Design pass done: patterns from the books considered, each one used is named.
