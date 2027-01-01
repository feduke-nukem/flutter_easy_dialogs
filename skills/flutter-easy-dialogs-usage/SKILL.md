---
name: flutter-easy-dialogs-usage
description: >-
  Use when showing, hiding or awaiting dialogs, banners, modals or tooltips with
  flutter_easy_dialogs 6.x, when setting the package up, when a dialog has to
  belong to a page, when a widget inside of a dialog needs a Navigator, or when
  testing the code that shows dialogs.
metadata:
  install-from: package
---

# Dialogs with flutter_easy_dialogs

The examples use dot shorthands, they need `sdk: ^3.10.0` or higher in the `pubspec.yaml` of the application. With a lower one write `EasyDialogPosition.bottom` instead of `.bottom`.

## Setup

Add the builder once. Dialogs do not need a `BuildContext` after that.

```dart
MaterialApp(
  builder: FlutterEasyDialogs.builder(),
  home: const Scaffold(),
);
```

The dialogs take the theme from `material_ui`, so the application has to import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`. Otherwise use the `flutter-easy-dialogs-migration-5-to-6` skill.

If the application already has a builder, call the returned function inside of it: `FlutterEasyDialogs.builder()(context, child)`.

## Choose a dialog

| Dialog | Use for | Default `id` | Hides itself |
|---|---|---|---|
| `positioned` | banners and notifications at the top, center or bottom | its `position` | after 3 seconds |
| `fullScreen` | modals, loaders | `FullScreenDialog.defaultId` | no |
| `tooltip` | hints next to a widget | its `targetId` | no |

Both forms are the same, prefer the one that the project already uses:

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    content: const Text('Saved'),
    position: .bottom,
    decoration: const EasyDialogAnimation.fade(),
  ),
);

const Text('Saved')
    .positioned(position: .bottom)
    .fade()
    .show();
```

## Rules

- A dialog with an `id` that is already shown replaces the shown one. Give different `id`s to the dialogs that have to be on the screen together.
- Pass `autoHideDuration: null` to a `positioned` dialog that waits for the user.
- Do not call `show` from `initState` or `build`. Use `WidgetsBinding.instance.addPostFrameCallback`.
- "FlutterEasyDialogs is not in the widget tree" means that the builder is not added or the first frame is not built yet.
- Without a background the content of a `fullScreen` dialog gets the size of the screen. Wrap it with `Center` or `FullScreenShell.modalBanner`.
- Do not `await` the result before the code that hides the dialog: it completes only when the dialog is hidden.

## Hide a dialog and get a result

`show` returns an `EasyDialogHandle<T>`. It is a `Future<T?>` of the result and controls only this very show. Always pass the type of the result: `hide` of the handle checks it.

```dart
late final EasyDialogHandle<bool> handle;
handle = TextButton(
  onPressed: () => handle.hide(result: true),
  child: const Text('Delete'),
).fullScreen(androidWillPop: () => true).fadeBackground().show<bool>();

final isConfirmed = await handle ?? false;
```

The result is `null` if the dialog is hidden without a result, replaced or removed with its page.

| Call | What it hides |
|---|---|
| `handle.hide()` | this very show, does nothing if it is over |
| `dialog.hide()` | the last show of this very dialog, or the one with its `id` if it was never shown |
| `FlutterEasyDialogs.hide(id: ...)` | whatever is shown with this `id`, an assertion error if there is nothing |
| `FlutterEasyDialogs.hideWhere<PositionedDialog>((_) => true)` | all the matching dialogs |

Prefer the handle. Use the `id` if the code that hides the dialog did not show it.

```dart
final loader = const Center(child: CircularProgressIndicator())
    .fullScreen(id: 'loader')
    .fadeBackground()
    .show<void>();

try {
  await Future<void>.delayed(const Duration(seconds: 1));
} finally {
  loader.hide().ignore();
}
```

A dialog could be stored and shown again after it is hidden. It is an assertion error to show it while it is on the screen, check `dialog.isShown` first.

## The Android back button

A `fullScreen` dialog always takes the back button, so the page under it stays open.

| Dialog | What happens to it after the back button |
|---|---|
| has `tapOutside`, no `androidWillPop` | it is hidden, the same way as by a tap outside (since 6.0.0) |
| has neither of them | it stays on the screen |
| has `androidWillPop` | it is hidden if the callback returns `true`, otherwise it stays on the screen |

## Tooltips

Wrap the target, then use the same `targetId`:

```dart
Column(
  children: [
    EasyTooltipTarget(
      id: 'profile',
      child: IconButton(icon: const Icon(Icons.person), onPressed: () {}),
    ),
    TextButton(
      onPressed: () => const Text('Your profile')
          .tooltip(targetId: 'profile', alignment: .bottomCenter)
          .decorate(const TooltipShell.bubble())
          .tapOutside()
          .fade()
          .show(),
      child: const Text('Show'),
    ),
  ],
);
```

The target has to be mounted when the tooltip is shown.

## Dialogs of a page

`FlutterEasyDialogs.show` and `dialog.show()` always show above the whole application. To remove the dialogs together with a page, wrap the page and use the controller of the scope:

```dart
Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => FlutterEasyDialogs.scope(
      child: Builder(
        builder: (context) => TextButton(
          onPressed: () => FlutterEasyDialogs.of(context).show<void>(
            const Text('Saved').positioned(),
          ),
          child: const Text('Save'),
        ),
      ),
    ),
  ),
);
```

- The `context` has to be below the scope. Otherwise `of` returns the controller of the application.
- `FlutterEasyDialogs.builder()` is still needed.
- Without a `context`, e.g. in a view model, create an `EasyDialogsController`, pass it to `FlutterEasyDialogs.scope(controller: ...)` and dispose it yourself. `show` completes with an error until the scope is built.

## `Navigator` inside of a dialog

The dialogs of the application are above its `Navigator`. `DropdownButton`, `PopupMenuButton` and `showDialog` throw inside of them, `showDatePicker` does not open. Choose one:

- `DropdownMenu` and `MenuAnchor` work in any dialog.
- Wrap the page with `FlutterEasyDialogs.scope` and show the dialog with `FlutterEasyDialogs.of(context)`: it has the `Navigator` of the page.

## Tests

- In widget tests use the real package: add `FlutterEasyDialogs.builder()` to the tested `MaterialApp` and call `pumpAndSettle` after `show` and `hide`. A `positioned` dialog hides itself if the test pumps 3 seconds more.
- `pumpAndSettle` never ends while a loader, e.g. `CircularProgressIndicator`, is on the screen. Call `pump()` and then `pump(const Duration(seconds: 1))`.
- A tooltip is displayed one frame after `show`.
- A mock or a fake of `EasyDialogsController` returns `EasyDialogHandle.value(result)`. Pass it `completer.future` if the dialog has to stay open.

```dart
class FakeDialogsController extends Fake implements EasyDialogsController {
  @override
  EasyDialogHandle<T> show<T extends Object?>(EasyDialog dialog) =>
      EasyDialogHandle<T>.value();
}
```
