---
name: dart-vibe-coding
description: >-
  Vibe-coding workflow skill for Dart and Flutter built on Effective Dart.
  Use whenever the user asks to build, prototype, edit, or refactor Dart/Flutter
  features rapidly while keeping code idiomatic, well-documented, formatted, and
  analyzer-clean. Always displays a visual activation banner when triggered.
---

# Dart Vibe Coding Skill (Effective Dart 기반)

This skill guides rapid, iterative Dart & Flutter vibe coding while strictly following [Effective Dart](https://dart.dev/effective-dart) conventions.

## 1. Visual Activation Indicator (필수)

Whenever this skill is activated, **visibly notify the user** that the skill is running:

1. **Live Status**: Call `update_focus` with a concise status mentioning Effective Dart (e.g., `"Applying Dart vibe-coding & Effective Dart"`).
2. **Response Banner**: At the very top of your response to the user, include the following callout banner:

   ```markdown
   > 🎯 **Dart Vibe Coding Skill Activated** · *Effective Dart (Style · Usage · Documentation · Design) 적용됨*
   ```

3. **Completion Summary**: At the end of your response, include a compact visual status block showing the verification results:

   ```markdown
   ---
   **✅ Effective Dart Verification**
   - `dart format`: Passed / Formatted
   - `dart analyze`: No issues found
   - Applied rules: *(briefly list 2-3 key rules applied, e.g., `final` locals, `///` doc comments, `const` constructors)*
   ```

## 2. Vibe-Coding Workflow

1. **Understand & Scope Quickly**
   - Inspect only the target Dart file(s) and related symbols needed for the change.
   - Check `pubspec.yaml` or `analysis_options.yaml` if project-specific lints or packages matter.

2. **Write Idiomatic Dart Code**
   Follow the full checklist in [effective-dart-checklist.md](../effective-dart/references/effective-dart-checklist.md), with special focus on:
   - **Style**: `UpperCamelCase` types, `lowerCamelCase` members/constants, `lowercase_with_underscores` files/imports; import order (`dart:`, `package:`, relative); 80-char line preference.
   - **Usage**: `final` for non-reassigned locals, no `= null` redundant init, `const` constructors for immutable classes, `async`/`await` over `.then()`, tear-offs, collection `if`/`for`.
   - **Documentation**: `///` doc comments on public APIs starting with a single-sentence summary and `[Symbol]` references.
   - **Design**: Clear, unabbreviated names with the main noun last; call sites that read like sentences.

3. **Auto-Verify & Polish**
   Run formatting and static analysis on the changed files (or `lib test`):
   ```powershell
   dart format lib test
   dart analyze
   ```
   - Fix every analyzer error, warning, or lint before finishing.
   - Never report `dart format` or `dart analyze` as passed unless you ran them after your final edit and observed zero issues.
