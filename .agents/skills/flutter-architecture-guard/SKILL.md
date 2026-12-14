---
name: flutter-architecture-guard
description: >-
  Enforce layered Flutter architecture (`controllers`, `models`, `screens`,
  `services`, `utils`, `widgets`), state management aligned with `pubspec.yaml`,
  and safe `BuildContext` usage across `async` gaps. Use whenever building,
  editing, or refactoring app features, state flows, or screen-to-service
  interactions.
---

# Flutter Architecture Guard Skill

Follow this workflow when adding or refactoring features so `lib/` layer boundaries stay clean, state management matches `pubspec.yaml`, and async UI callbacks never use an unmounted `BuildContext`.

## Workflow

1. **Detect State Management from `pubspec.yaml` First**
   - Read `pubspec.yaml` before introducing state classes or dependencies.
   - When no third-party state package (`provider`, `riverpod`, `flutter_bloc`, etc.) is installed, use Flutter's built-in `ChangeNotifier` + `ListenableBuilder` pattern (like `DashboardController` in `lib/controllers/`).
   - If a state management package is present in `pubspec.yaml`, strictly follow that package's conventions instead of mixing competing patterns.
   - Always dispose locally owned `ChangeNotifier` controllers inside `State.dispose()`.

2. **Enforce `lib/` Folder & Layer Boundaries**
   - **`screens/`**: Handle UI rendering, user input validation, dialogs/snackbars, and navigation only. Do not place persistence/parsing business logic or direct `services/` calls inside screens; communicate through `controllers/` (or pass controller callbacks/dependencies from the root shell).
   - **`controllers/`**: Extend `ChangeNotifier`, encapsulate mutable state behind read-only getters, expose clear intent methods that call `notifyListeners()`, and coordinate `services/`.
   - **`services/` & `models/` & `utils/`**: Keep platform channels, JSON serialization, storage, and formatting decoupled from `BuildContext` and widget trees.
   - **`widgets/`**: Build reusable, decoupled UI components that accept data and callbacks rather than owning global app state.

3. **Guard `BuildContext` Across `async` Gaps**
   - Never access `context` (`Navigator`, `ScaffoldMessenger`, `showDialog`, `Theme`, `MediaQuery`) after an `await` without verifying mounted state first.
   - Inside a `State` class, check `if (!mounted) return;` immediately after every `await` before using `context` or calling `setState`.
   - Inside `StatelessWidget` or helper functions receiving a `BuildContext`, check `if (!context.mounted) return;` after every `await`.
   - Verify compliance with `flutter analyze` and `flutter test` (via `effective-dart`).
