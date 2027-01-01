---
name: flutter-easy-dialogs-migration-5-to-6
description: >-
  Use when upgrading flutter_easy_dialogs from 5.x to 6.x, or when after the
  upgrade the dialogs lose the theme, a TextField in a dialog throws "No
  Material widget found", "FlutterEasyDialogs does not see the theme of the
  application" is reported, or createInsert, insertDialog or unbounded is not
  found.
metadata:
  install-from: package
---

# Migrate flutter_easy_dialogs from 5.x to 6.x

The package uses `material_ui` instead of `package:flutter/material.dart`. The way to show and hide dialogs is the same.

## Steps

1. Find what the application imports: `package:flutter/material.dart` or `package:material_ui/material_ui.dart`.
2. If it is `package:flutter/material.dart`, ask the user to choose one of the ways below. Do not migrate the whole application without the permission. If the user stays on 5.x, stop here.
3. Set `flutter_easy_dialogs: ^6.0.0` and run `flutter pub get`.
4. Run `flutter analyze` and fix the errors with the table.
5. Find every `tapOutside` of a `fullScreen` dialog. The compiler does not report the change of the back button, see below.
6. Run the tests.

## The application uses `package:flutter/material.dart`

The compiler does not report it. The dialogs lose the theme, and the widgets that need a `Material`, e.g. `TextField`, `ListTile` and `InkWell`, do not find it. In debug mode they throw "No Material widget found", and there is an error at the start.

| Way | What to do |
|---|---|
| Migrate the application | With Flutter 3.50 or higher run `dart fix --apply`, it changes the imports. If there is no dependency in `pubspec.yaml`, run `flutter pub add material_ui`. Then follow the [guide of Flutter](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui) about the ambiguous imports and the localizations |
| Migrate it later | Add `material_ui` to the dependencies and wrap `FlutterEasyDialogs` once, see the code |
| Do not migrate | Stay on `flutter_easy_dialogs: ^5.2.0` |

```dart
import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:material_ui/material_ui.dart' as material_ui;

MaterialApp(
  builder: (context, child) => Material(
    child: material_ui.Theme(
      data: material_ui.ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: Theme.of(context).brightness,
      ),
      child: FlutterEasyDialogs(
        // The pages keep the theme of the application.
        child: Theme(data: Theme.of(context), child: child!),
      ),
    ),
  ),
);
```

Take the colors from the theme of the application. Banners, bubbles and texts of the dialogs use this `material_ui.Theme`.

## The application uses `material_ui` and a package that does not

`FlutterEasyDialogs` is no longer a `Material` for the widgets of `package:flutter/material.dart`, e.g. an `InkWell` of another package in a dialog or on a page without a `Scaffold`. Add the previous one:

```dart
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:material_ui/material_ui.dart';

MaterialApp(
  builder: (context, child) => MaterialUiCompatibilityBridge(
    child: legacy.Material(
      child: FlutterEasyDialogs(child: child!),
    ),
  ),
);
```

If there are no such widgets, `MaterialUiCompatibilityBridge` and the previous `Material` are not needed for the dialogs any more.

## The compiler reports

| Before | After |
|---|---|
| `EasyDialogAnimationConfiguration.unbounded()` | `.bounded()`, or `.withController()` for a spring |
| `createInsert(decorated) => super.createInsert(widget)` of an own dialog | `Widget layout(Widget decorated) => widget` |
| `createRemove` of an own dialog | Remove it |
| `insertDialog` and `removeDialog` of an own `IEasyOverlay` | `void insert(OverlayEntry entry)`, it only inserts the entry into the `OverlayState`. The controller removes and disposes it |

## The back button of Android

A `fullScreen` dialog with `tapOutside` and without `androidWillPop` is hidden by the back button now, the same way as by a tap outside. In 5.x it stayed on the screen.

| The code | What to do |
|---|---|
| `androidWillPop` is set | Nothing, it works as before. Do not remove it |
| `.tap(onDismissed: () => true).tapOutside()` | The back button returns `true`, the same as a tap outside. Set the result of a cancellation: `.tapOutside(onDismissed: () => false)` |
| The dialog must not be closed with the back button | `androidWillPop: () => false` |
| There is no `tapOutside` | Nothing |
