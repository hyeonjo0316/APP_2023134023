---
name: effective-dart
description: >-
  Apply official Effective Dart guidelines (Style, Documentation, Usage, Design)
  whenever writing, editing, or refactoring Dart or Flutter code. Use this skill
  during Dart vibe coding to enforce idiomatic naming, clean API design, proper
  doc comments, and verification with `dart format`, `flutter analyze`, and
  `flutter test`.
---

# Effective Dart Vibe-Coding Skill

Follow this workflow whenever creating, modifying, or reviewing Dart/Flutter code so that generated code is idiomatic, readable, and passes static analysis without cleanup.

## Workflow

1. **Follow Core Conventions While Coding**
   - **Style**: Use `UpperCamelCase` for types/extensions/enums/typedefs, `lowerCamelCase` for variables/members/parameters/constants, and `lowercase_with_underscores` for files/directories/libraries/import prefixes. Keep lines within 80 characters and always use `{}` for flow control statements (except single-line `if` without `else`).
   - **Order Imports**: `dart:` imports first, then `package:` imports, then relative imports — sorted alphabetically within each group, with a blank line between groups.
   - **Usage**: Prefer `final` for local variables that are not reassigned. Avoid redundant `= null` initializations. Use collection literals (`[]`, `{}`), collection `if`/`for`, and null-aware operators (`?.`, `??`, `??=`) cleanly. Prefer `async`/`await` over raw `Future.then()` chains, and avoid catching bare `Error` types.
   - **Documentation**: Use `///` doc comments (never `/** ... */`) for public APIs. Start with a concise single-sentence summary, use `[Identifier]` brackets for in-scope references, and format all comments as proper sentences with punctuation.
   - **Design**: Prefer clear, non-abbreviated names with the most descriptive noun last (e.g., `pageCount`, `ChunkedConversionSink`). Make call sites read naturally like sentences (`if (errors.isEmpty)`). Prefer `final` fields and immutable value semantics where appropriate.

2. **Consult Detailed Reference When Needed**
   - For edge cases in naming, constructor patterns, generics, error handling, or API design, read [effective-dart-checklist.md](./references/effective-dart-checklist.md).

3. **Verify Before Finishing**
   After editing Dart files, run formatting, static analysis, and test checks on the modified targets (or the project):
   ```powershell
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze
   flutter test
   ```
   - If `dart format` reports diffs, run `dart format lib test` (or the edited file paths).
   - Fix all `flutter analyze` errors and warnings (and any project lints from `analysis_options.yaml`) and ensure `flutter test` passes before concluding.
