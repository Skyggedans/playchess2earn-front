---
name: dart-style
description: Vertical-spacing formatting rules for generated Dart code in this project. Apply whenever writing or editing .dart files — blank line before return, blank lines around final/const/var declarations, and blank lines surrounding control-flow blocks (for, switch, closures, etc.).
---

# Dart Style — Vertical Spacing

Apply these blank-line rules to **every** `.dart` file you write or edit in this
project. They are additive to `dart format`; run `dart format` afterwards and keep
the blank lines below (formatter preserves single blank lines).

## Rules

### 1. Blank line before `return`

Always put a blank line before a `return` statement, unless it is the **first**
statement in its block (nothing precedes it).

```dart
// BAD
final result = compute(x);
return result;

// GOOD
final result = compute(x);

return result;
```

First-statement exception (no blank line needed):

```dart
// GOOD — return is the only/first statement
String greet() {
  return 'hi';
}
```

### 2. Blank line inside a `final`/`const`/`var` group after a multi-line declaration

When a single declaration spans multiple lines, separate it from the following
declaration with a blank line.

```dart
// BAD
final config = Config(
  host: host,
  port: port,
);
final client = Client(config);

// GOOD
final config = Config(
  host: host,
  port: port,
);

final client = Client(config);
```

Consecutive single-line declarations stay grouped (no blank line between them):

```dart
// GOOD
final a = 1;
final b = 2;
final c = 3;
```

### 3. Blank line after a `final`/`const`/`var` block

Always separate a block of declarations from the code that follows it.

```dart
// BAD
final user = getUser();
final token = getToken();
sendRequest(user, token);

// GOOD
final user = getUser();
final token = getToken();

sendRequest(user, token);
```

### 4. Blank lines surrounding control-flow blocks

Surround `for`, `while`, `do`, `if`/`else`, `switch`, `try`/`catch`, and
multi-line closures with blank lines (above and below), unless the block is the
first/last statement in its enclosing block.

**This rule applies only in statement position** — blocks/closures that stand as
statements in a method or function body. It does **not** apply to closures or
blocks passed as **arguments** (named or positional), nor to elements of a
collection/widget-tree literal. In a Flutter widget tree, do **not** insert blank
lines between widget-list items or around argument-position callbacks like
`validator:`, `onPressed:`, `builder:` — that is non-idiomatic. The *inside* of
such a callback still follows all rules (1–4) normally.

```dart
// GOOD — argument-position closures: no surrounding blank lines, but the
// closure body still obeys the rules internally.
TextFormField(
  controller: controller,
  validator: (text) {
    final value = text?.trim() ?? '';

    if (value.isEmpty) {
      return 'required';
    }

    return null;
  },
),
const Spacer10(),
FilledButton(
  onPressed: () => submit(),
  child: const Text('Sign in'),
),
```

```dart
// BAD
final items = fetch();
for (final item in items) {
  process(item);
}
flush();

// GOOD
final items = fetch();

for (final item in items) {
  process(item);
}

flush();
```

Closures / callbacks:

```dart
// GOOD
final total = computeBase();

stream.listen((event) {
  handle(event);
});

return total;
```

`switch`:

```dart
// GOOD
final code = response.code;

switch (code) {
  case 200:
    return Ok();
  case 404:
    return NotFound();
  default:
    return Unknown();
}
```

## Combined example

```dart
Future<Result> handleSignIn(String email) async {
  final trimmed = email.trim();

  if (!isValidEmail(trimmed)) {
    return Result.invalid();
  }

  final request = SignInRequest(
    email: trimmed,
    timestamp: now(),
  );

  final response = await _api.signIn(request);

  switch (response.status) {
    case Status.ok:
      return Result.success(response.token);
    case Status.error:
      return Result.failure(response.message);
  }
}
```

## Notes

- Never produce **two** consecutive blank lines — collapse to one.
- These rules describe *minimum* separation; existing wider grouping that already
  follows the spirit of the rules is fine.
- When editing existing code, apply the rules to the lines you touch; don't
  reformat unrelated regions of the file unless asked.
