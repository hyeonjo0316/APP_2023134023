---
name: flutter-ui-performance
description: >-
  Optimize Flutter widget trees for minimal rebuilds, modular `StatelessWidget`
  decomposition under `widgets/`, and responsive mobile layouts without
  `RenderFlex overflow`. Use whenever creating or editing widgets, screens,
  dialogs, or responsive layouts.
---

# Flutter UI Performance & Responsive Layout Skill

Follow this workflow whenever building or modifying Flutter UI so widget trees stay fast, modular, overflow-free, and resilient to mobile notches and on-screen keyboards.

## Workflow

1. **Minimize Rebuilds & Prefer `const` Constructors**
   - Add `const` constructors to immutable `StatelessWidget` / `StatefulWidget` classes and mark static subtrees (`SizedBox`, `Padding`, `Icon`, `Text`, `EdgeInsets`, `BoxDecoration`) as `const`.
   - Wrap only the dynamic portion of a screen inside `ListenableBuilder` (or `AnimatedBuilder`) rather than rebuilding unchanging headers, scaffolds, or static cards.
   - Dispose all `TextEditingController`, `AnimationController`, `FocusNode`, and `ScrollController` instances in `State.dispose()`.

2. **Decompose Large `build()` Trees into Small Widgets**
   - Avoid monolithic `build()` methods and avoid private `_buildSection()` helper methods that return `Widget` (which obscure widget boundaries and block `const` optimization).
   - Extract logical sections into small, single-purpose `StatelessWidget` classes (private `_SectionCard` classes in the same file, or shared public components under `lib/widgets/`).

3. **Prevent Overflow & Handle Safe Areas / Keyboards**
   - Wrap vertical forms, cards, and dialog contents in scrollable containers (`ListView` or `SingleChildScrollView`) so compact screens (`9:16` / small-height devices) never overflow.
   - Constrain flexible row children using `Expanded`, `Flexible`, `FittedBox(fit: BoxFit.scaleDown)`, and `maxLines` + `TextOverflow.ellipsis` to eliminate `RenderFlex overflow` errors.
   - Wrap screen bodies with `SafeArea` to respect status bars, notches, and bottom gestures, and account for soft keyboards via scrollable containers and `MediaQuery.viewInsetsOf(context)` where bottom sheets or custom overlays are used.
   - Verify layout integrity with widget tests (`tester.takeException() == null`) and `flutter analyze`.
