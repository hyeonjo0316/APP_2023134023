---
name: flutter-workflow-automation
description: >-
  Automate Flutter package/asset management (`flutter pub add`), enforce unit
  and widget test updates in `test/` for `controllers/` and `services/` changes,
  and run end-to-end verification commands. Use whenever adding dependencies,
  registering assets, or modifying core app logic.
---

# Flutter Workflow & Test Automation Skill

Follow this workflow whenever adding packages, managing assets, or changing application logic so dependencies stay cleanly resolved and regressions are caught automatically.

## Workflow

1. **Manage Dependencies & Assets via Sanctioned Tooling**
   - When adding or updating dependencies, always run `flutter pub add <package>` (or `flutter pub add dev:<package>` / `flutter pub remove <package>`) instead of editing dependency versions in `pubspec.yaml` by hand.
   - Only add packages that are strictly needed for the task.
   - Place static assets under `assets/` (for example, `assets/images/`), register every asset path in `pubspec.yaml` under `flutter: assets:`, and verify referenced asset paths match actual files on disk.

2. **Write & Update Tests for Core Logic Changes**
   - Whenever creating or modifying files in `lib/controllers/`, `lib/services/`, or `lib/models/`, add or update corresponding tests in `test/`.
   - Cover normal execution paths, boundary/error cases (invalid inputs, malformed JSON, empty storage), and mocked platform integrations (`SharedPreferences.setMockInitialValues`, `TestDefaultBinaryMessengerBinding`) without relying on external network access.
   - Ensure widget tests account for the app's `MobilePortraitFrame` viewport and `analysis_options.yaml` rules.

3. **Verify Formatting, Static Analysis, and Tests Before Finishing**
   Run the full verification suite after your final edit:
   ```powershell
   dart format --output=none --set-exit-if-changed lib test
   flutter analyze
   flutter test
   ```
   - If formatting diffs exist, run `dart format lib test` and re-check.
   - Never report checks as passing unless all commands ran after the final edit with zero errors and zero test failures.
