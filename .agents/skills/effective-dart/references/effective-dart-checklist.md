# Effective Dart Reference Checklist

Quick reference based on the official [Effective Dart](https://dart.dev/effective-dart) guidelines across all four pillars: **Style**, **Documentation**, **Usage**, and **Design**.

## 1. Style

### Identifiers
- **DO** name types (`class`, `enum`, `typedef`, `mixin`, `extension`) using `UpperCamelCase`.
- **DO** name extensions using `UpperCamelCase`.
- **DO** name packages, directories, source files, and libraries using `lowercase_with_underscores`.
- **DO** name import prefixes using `lowercase_with_underscores`.
- **DO** name other identifiers (variables, parameters, named parameters, class/top-level members) using `lowerCamelCase`.
- **PREFER** `lowerCamelCase` for constant names (`const defaultTimeout = 30;`), not `SCREAMING_CAPS`.
- **DO** capitalize acronyms and abbreviations longer than two letters like words (`HttpConnection`, `Id` / `ID` -> `id`, `Db` -> `db` except two-letter all-caps like `IO` / `UI` when appropriate: `IOStream`, `UiComponent` or `UI` consistently).

### Ordering & Formatting
- **DO** place `dart:` imports before `package:` imports, and `package:` imports before relative imports.
- **DO** place `export` sections separately after all `import` sections.
- **DO** sort sections alphabetically.
- **DO** format your code using `dart format`.
- **PREFER** lines of 80 characters or fewer.
- **DO** use curly braces `{}` for all flow control structures (`if`, `for`, `while`), except an `if` statement with no `else` clause whose entire statement fits on one line.

## 2. Documentation

### Comments
- **DO** format comments like sentences: capitalize the first word (unless it starts with a case-sensitive identifier) and end with punctuation (`.`, `!`, `?`).
- **DON'T** use block comments (`/* ... */`) for documentation; reserve them for temporarily commenting out code.

### Doc Comments (`///`)
- **DO** use `///` doc comments to document members and types.
- **PREFER** writing doc comments for public APIs.
- **DO** start doc comments with a single-sentence summary separated by a blank line from the rest of the doc comment.
- **DO** start library/type doc comments with a noun phrase (`/// A cache that evicts...`).
- **DO** start function/method doc comments with a third-person verb (`/// Returns the...`, `/// Calculates...`).
- **AVOID** redundancy with the signature (don't just repeat parameter/return types).
- **DO** document only one of a getter/setter pair (usually the getter).
- **DO** use square brackets `[Identifier]`, `[foo()]`, `[ClassName.member]` in doc comments to reference in-scope symbols.
- **CONSIDER** adding short ` ```dart ` code samples for non-trivial APIs.

## 3. Usage

### Libraries & Parts
- **DON'T** import libraries inside another package's `lib/src/` directory.
- **PREFER** relative paths when importing files within your own package's `lib/` directory (and never reach out of `lib/` with `../`).

### Null & Variables
- **DON'T** explicitly initialize variables to `null` (`String? name;` instead of `String? name = null;`).
- **AVOID** `late` if a nullable type or constructor initialization works cleanly; use `late` only when initialization is guaranteed before read.
- **PREFER** `final` for local variables and fields that are not reassigned.
- **DO** use `?.`, `??`, and `??=` instead of verbose `if (x != null)` checks where cleaner.

### Strings, Collections & Functions
- **DO** use adjacent string literals or interpolation (`'Hello $name'`) instead of `+` concatenation.
- **DO** use collection literals (`<int>[]`, `<String, int>{}`, `<String>{}`) instead of constructors like `List.empty()` when creating simple collections.
- **DO** use `isEmpty` / `isNotEmpty` instead of `.length == 0` / `.length > 0`.
- **PREFER** `for-in` or collection `for` / `if` / spread (`...`) over `.forEach()` with a function literal.
- **DO** use tear-offs (`items.forEach(print)` or `names.map(User.fromName)`) instead of redundant lambdas.
- **DO** use `=>` only for single-expression functions/members that fit cleanly; use a block `{}` for multi-statement bodies.

### Classes & Constructors
- **DO** use initializing formals (`this.name`) and super parameters (`super.key`) in constructors.
- **DO** use `;` instead of `{}` for empty constructor bodies.
- **DON'T** wrap a field in a trivial getter/setter pair with no extra logic; expose a `final` field or public field directly.
- **PREFER** `const` constructors when all fields are `final` and the class represents an immutable value.

### Error Handling & Async
- **AVOID** catches without `on` clauses; catch specific `Exception` types (`on FormatException catch (e)`).
- **DON'T** catch `Error` or its subclasses (`AssertionError`, `TypeError`, etc.) in normal control flow; `Error` indicates a programmer bug.
- **DO** use `rethrow` to rethrow a caught exception while preserving its stack trace.
- **PREFER** `async`/`await` over raw `Future.then()` chains for readability.
- **DO** use `Future<void>` (not `Future<dynamic>` or bare `Future`) for async functions that don't return a value.

## 4. Design

### Naming
- **DO** use terms consistently across your codebase.
- **AVOID** unfamiliar abbreviations; spell words out (`pageCount`, not `numPgs`).
- **PREFER** putting the most descriptive noun last (`ChunkedConversionSink`, `InputElement`).
- **CONSIDER** making call sites read like a sentence (`if (errors.isEmpty)`, `subscription.cancel()`).

### Libraries, Classes & Members
- **PREFER** making declarations private (`_helper`) unless they are part of the intended public API.
- **CONSIDER** declaring multiple classes in one library if they are tightly coupled and form a single cohesive feature.
- **DO** avoid defining a class that contains only static members; use top-level functions and constants instead (unless grouping namespace constants/constructors makes clear sense).
- **PREFER** `final`, `interface`, or `sealed` class modifiers where appropriate to express inheritance intent in Dart 3+.
- **PREFER** positional parameters for required, obvious arguments (1-2 params) and named parameters for optional or boolean/flag arguments so call sites are self-documenting.
