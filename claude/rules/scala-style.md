---
paths:
  - "**/*.scala"
  - "**/*.sbt"
---

# Zignal Scala Style (condensed)

Full guide: `~/zignal-repos/scala-style-guide/README.md` (adapted from the Databricks Scala guide).

## Naming
- Classes, traits, objects, annotations: PascalCase. Packages: lowercase ASCII.
- Methods and variables: camelCase. Serialized fields (JSON, Elasticsearch): snake_case.
- Constants: UPPER_SNAKE_CASE in a companion object.
- One-letter names only in small local scopes. Never `l`.
- Every method declares its return type.

## Formatting
- Max line length 120 (imports and URLs excepted where unavoidable).
- Methods under 30 lines. Classes under 30 methods.
- 2-space indentation. Spaces around operators, after commas, after colons (none before colons).
- Method declarations that do not fit in two lines: one parameter per line, indented 2 spaces past the `(`, return type on the line with the closing `)`.
- Class headers that do not fit in two lines: one parameter per line, `extends` after the closing `)`, blank line after the header.
- Calls that do not fit in two lines: one argument per line, 2-space indent.
- No vertical alignment of `=` or other tokens.
- One blank line between class members and between top-level definitions. No runs of blank lines.
- Curly braces on every `if`/loop/`try` body. Exception: a side-effect-free one-line `if (c) a else b`.
- Long literals use uppercase `L`.
- Scaladoc style for doc comments (`/** ... */`, continuation lines start with `  *`).

## Syntax
- Declare methods with `()` unless they are side-effect-free accessors. Call sites match the declaration.
- Imports: no wildcards unless importing 6+ entities or implicits. Absolute paths only. Groups in order `java/javax`, `scala`, third-party, `com.zignallabs`, blank line between groups, alphabetical within each.
- Method whose body is one match: put `match` on the declaration line.
- Single-case closure: `xs.map { case (a, b) =>` on one line. Multiple cases: wrap and indent.
- Type-only matches use `case x: Foo =>`, not full extractor patterns.
- No infix notation for non-symbolic methods (`list.map(f)`, not `list map f`).
- Closures: `xs.map { x => ... }` or `xs.map(x => ...)`. Never `xs.map(x => { ... })` or `xs.map({ x => ... })`.

## Language features
- Case class fields are immutable. Use `copy`.
- `apply` only on companion objects as factories returning the companion type.
- Always write `override`, including when implementing abstract members.
- No destructuring binds (`val (a, b) = ...`) in class bodies or constructors.
- No call-by-name parameters. Use `() => T`.
- No multiple parameter lists, except a trailing implicit list in low-level libraries.
- No symbolic method names except arithmetic operators.
- Explicit types on public methods, implicit methods, and any value whose type is not obvious in 3 seconds.
- No `return` inside closures. `return` is fine as an early guard or loop exit.
- Avoid recursion unless the problem is naturally recursive. Annotate tail recursion with `@tailrec`.
- Avoid implicits except for DSLs, `ClassTag`/`TypeTag`, or private conversions. Never overload implicit method names.
- No symbol literals.
- Catch `NonFatal(e)`, never `Throwable` or `Exception`.
- Build options with `Option(x)`, not `Some(x)`. Do not use `None` to signal errors. No `.get` unless the value is guaranteed present.

## Testing and misc
- `intercept[SpecificException]`, never `intercept[Exception]` or `intercept[Throwable]`.
- Durations and timeouts use `System.nanoTime()`, never `currentTimeMillis()`. Never persist a `nanoTime` value.
- Use `TimeUnit` or `scala.concurrent.duration` for unit conversion. Prefer existing well-tested methods over hand-rolled ones.
