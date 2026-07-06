---
name: dart-style
description: Formatting and structure rules for generated Dart code in this project. Apply whenever writing or editing .dart files — vertical spacing (blank line before return, around final/const/var declarations, surrounding control-flow blocks), always using enum dot-shorthands where the type is inferable, keeping imports alphabetically sorted after any edit, preferring widget classes over widget-returning helper methods, and using private-named initializing formals (this._field) for constructor params that back private fields rather than reassigning them in the initializer list.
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

**Brace-less single-line `if` counts too.** A guard / early-return written without
braces (`if (cond) return;`, `if (cond) continue;`, `if (cond) foo();`) is still a
control-flow statement — surround it with blank lines exactly as you would the
braced form, unless it is the first/last statement in its block.

```dart
// BAD
final id = parse(input);
if (id == null) return;
final user = lookup(id);

// GOOD
final id = parse(input);

if (id == null) return;

final user = lookup(id);
```

First-statement exception (nothing precedes it — no blank line above needed):

```dart
// GOOD
void handle(String? id) {
  if (id == null) return;

  process(id);
}
```

### 5. Always use enum shorthands when possible

When the target type is known (the context expects a specific enum), use the
dot-shorthand form instead of repeating the enum type name. This applies to named
arguments, returns, collection elements, `switch` cases, comparisons — anywhere
the analyzer can infer the enum.

```dart
// BAD
crossAxisAlignment: CrossAxisAlignment.start,
mainAxisSize: MainAxisSize.min,
return Brightness.dark;
status == LobbyStatus.waiting

// GOOD
crossAxisAlignment: .start,
mainAxisSize: .min,
return .dark;
status == .waiting
```

`switch` arms on an enum subject also take the shorthand:

```dart
// GOOD
final label = switch (status) {
  .waiting => 'Waiting',
  .finished => 'Finished',
  _ => 'Unknown',
};
```

Only spell the enum type out when it is genuinely required — e.g. the type can't
be inferred, or you're referencing the enum as a value (`MainAxisSize.values`).

### 6. Keep imports sorted after edits

Whenever you add, remove, or change an import in a file, re-sort the **whole**
import block. Do not just append a new import at the top or next to a related
one — put it in its correct alphabetical position.

Order: `dart:` imports first, then `package:`, then relative imports; each group
sorted alphabetically by the full URI (case-sensitive ASCII). This project uses
`package:` imports throughout, so in practice it's a `dart:` block followed by
one alphabetical `package:` block.

```dart
// BAD — new import dumped at the top / out of order
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// GOOD — one alphabetical block
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
```

`dart format` does **not** sort imports — do it yourself (or via the IDE's
"Organize Imports") as part of finishing the edit.

### 7. Prefer a widget class over a widget-returning helper method

Whenever you extract a piece of UI, **consciously weigh a `Widget`-returning method
against a dedicated widget class — and default to the class.** A `Widget _buildXxx()`
method is inlined into the parent's `build`: it rebuilds whenever the parent does,
can never be `const`, and shows up as an anonymous node in the tree / DevTools. A
`StatelessWidget` / `HookWidget` class participates in element diffing (its subtree
can be skipped when inputs are unchanged), can be `const`, names itself in the tree,
and states its inputs explicitly via the constructor.

Treat the urge to name a method `_build*` as the signal that it should be a widget.

```dart
// BAD — widget-returning helper method
Widget _tick(double x, String text) => Positioned(
  left: x - 30,
  child: Text(text),
);

// GOOD — a named widget with explicit inputs
class _Tick extends StatelessWidget {
  const _Tick({required this.x, required this.text});

  final double x;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Positioned(left: x - 30, child: Text(text));
  }
}
```

**Analyze appropriateness — it is a judgement, not an absolute.** A helper method is
acceptable for a tiny, purely-local fragment that gains nothing from a class — e.g. a
node that is rebuilt every frame by an enclosing animation/drag anyway (so rebuild
isolation buys nothing) and isn't `const`-able. Make the call deliberately each time;
when the benefits are a wash or unclear, prefer the widget. State the reasoning if it
is a close call.

### 8. Prefer HookWidget over StatefulWidget for local state

When a widget needs local state, use `HookWidget` (or `HookConsumerWidget` when
riverpod is also involved) with `useState`/`useEffect`/`useTextEditingController`
etc. — not `StatefulWidget`/`ConsumerStatefulWidget` with `setState`.

```dart
// BAD — State class + setState for a single field
class LiveBlock extends ConsumerStatefulWidget {
  @override
  ConsumerState<LiveBlock> createState() => _LiveBlockState();
}

class _LiveBlockState extends ConsumerState<LiveBlock> {
  GameVariant? _filter;

  @override
  Widget build(BuildContext context) {
    // ...
    onTap: () => setState(() => _filter = f),
  }
}

// GOOD — hooks keep the state inside build
class LiveBlock extends HookConsumerWidget {
  const LiveBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = useState<GameVariant?>(null);

    // ...
    onTap: () => filter.value = f,
  }
}
```

Fall back to a StatefulWidget only when hooks genuinely can't express the
lifecycle cleanly (rare; state the reason when you do).

### 9. No `k` prefix on constants

Per Effective Dart, constants are plain `lowerCamelCase` — never the Flutter-SDK
internal `k` prefix.

```dart
// BAD
const String kDisplayFontFamily = 'Roboto Vidaloka';
const LinearGradient kPrimaryGradient = LinearGradient(/* ... */);

// GOOD
const String displayFontFamily = 'Roboto Vidaloka';
const LinearGradient primaryGradient = LinearGradient(/* ... */);
```

When touching code that still has a `k`-prefixed constant, rename it (and its
references) rather than propagating the prefix.

### 10. Never build a TextStyle from scratch

Always start from an existing theme token — `AppText.*`
(core/theme/text_styles.dart), `context.appText.*` (the `AppTextTheme`
extension), or `context.textTheme.*` — and `copyWith` only the deltas. If no
token fits, add a named token to `AppText` instead of inlining the style.

```dart
// BAD — raw style duplicating token metrics
Text(nickname, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Palette.ink))

// GOOD — token, modified only where needed
Text(nickname, style: AppText.bodyBold)
Text(label, style: AppText.bodyBold.copyWith(color: foreground))
```

A color-only override on a `TextSpan` that inherits its parent's style is fine —
that's a modification, not a new style.

### 11. Prefix boolean names with is / are / has / was

Boolean variables, parameters, and fields read as yes/no questions — give them an
`is` / `are` / `has` / `was` prefix. Applies to locals, named params, and class
fields (including private ones).

```dart
// BAD
final compact = width <= 1024;
const _MobileTab({required this.selected});
bool waiting, cameraDenied;

// GOOD
final isCompact = width <= 1024;
const _MobileTab({required this.isSelected});
bool isWaiting, isCameraDenied;
```

Past-state flags take `was`/`has` (`hasConnected`, `wasDismissed`). Don't prefix
non-booleans, and don't force it onto names that already read as a predicate from
a different verb where a prefix would be awkward (`mounted`, `visible` →
`isVisible` is still preferred, but SDK-provided names like `mounted` stay).

### 12. Private-named initializing formals for private fields — never reassign in the initializer list

When a constructor parameter backs a private field, declare it as a
**private-named initializing formal** (`this._field`) directly in the parameter
list — **including optional and named params**. Do **not** introduce a separate
public-named parameter and reassign it to the field in the initializer list
(`: _field = field`).

Dart strips the leading underscore for the call-site label, so callers still pass
the clean public name (`cancelToken:`, `remoteDataSource:`) while the field stays
private — and this is the form `prefer_initializing_formals` wants, so it stays
lint-clean.

```dart
// BAD — public param reassigned to a private field in the initializer list
class AnalysisRemoteDataSource {
  AnalysisRemoteDataSource(this._api, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final AnalysisApi _api;
  final CancelToken? _cancelToken;
}

// GOOD — private-named initializing formals throughout
class AnalysisRemoteDataSource {
  AnalysisRemoteDataSource(this._api, {this._cancelToken});

  final AnalysisApi _api;
  final CancelToken? _cancelToken;
}
```

Required named params take the same form — `({required this._remoteDataSource})`,
not `({required X remoteDataSource}) : _remoteDataSource = remoteDataSource`.

### 13. Functional iteration; never C-style index loops; always `final`

Build and transform **values** with the iterator / collection methods — `.map`,
`.where`, `.fold`, `.reduce`, `.expand`, `.any`, `.every`, `.firstWhere`,
`.takeWhile`, `.indexed`, `List.generate`, etc. — they state *what* is computed
instead of *how* to step.

**Never** write a C-style index loop, or a manual `while`/`do` cursor, when an
iterator expresses it:

```dart
// BAD — C-style index loop (banned)
for (var i = 0; i < xs.length; i++) {
  use(i, xs[i]);
}

// BAD — accumulate / transform with a loop
var total = 0;
for (final o in orders) {
  total += o.amount;
}
final names = <String>[];
for (final u in users) {
  names.add(u.name);
}

// GOOD
final total = orders.fold(0, (sum, o) => sum + o.amount);
final names = users.map((u) => u.name).toList();
final cells = xs.indexed.map((e) => Cell(e.$1, e.$2)).toList();
```

**`for (final x in xs) { ... }` (for-in) is allowed** — and is the right choice for
a multi-statement side-effect body: prefer it over `.forEach((x) { ...block... })`.
Reserve `.forEach` for a short single-expression callback or a tear-off. Walk an
index or range via `.indexed` or a generated iterable — never a manual counter:

```dart
// GOOD — for-in for a block of side effects
for (final move in moves) {
  applyMove(move);
  log(move);
}

// GOOD — short callbacks: .forEach / tear-off
moves.forEach(applyMove);
points.skip(1).forEach((p) => path.lineTo(p.dx, p.dy));

// GOOD — index / range WITHOUT a C-style counter
for (final (i, move) in moves.indexed) {
  paint(i, move);
}
for (final t in Iterable<int>.generate(steps, (k) => yMin + k * step)) {
  gridLine(t);
}
```

This project disables `avoid_function_literals_in_foreach_calls`, so a `.forEach`
closure is lint-clean when you do reach for one.

**Always `final`, never `var`.** Use `var` only for a local that is genuinely
reassigned. This includes the loop variable: `for (final x in xs)`, not
`for (var x in xs)`.

**Keep an imperative loop only** when no iterator expresses it: stateful
accumulation bound to the step (building a `Path` with `moveTo`/`lineTo`, a
dashed-line cursor advancing by a variable amount), an `await` per element where
order matters, or a genuine early `break` that `.any`/`.every`/`.firstWhere`/
`.takeWhile` can't capture. Don't contort code to avoid a loop — clarity wins;
state the reason.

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
