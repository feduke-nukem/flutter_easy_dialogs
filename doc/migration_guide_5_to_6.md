## Migration from 5.x to 6.x

The package uses [material_ui](https://pub.dev/packages/material_ui) instead of `package:flutter/material.dart`, which is deprecated since Flutter 3.50. The way to show and hide dialogs is the same.

AI agents can do the migration with the `flutter-easy-dialogs-migration-5-to-6` skill, `dart run skills@ get` installs it.

#### What to change

| Before | After |
|---|---|
| The application imports `package:flutter/material.dart` | Migrate it to `material_ui` or wrap the package, see below |
| The application uses `material_ui` | Nothing, unless it shows widgets of `package:flutter/material.dart`, see below |
| It wraps the package with `MaterialUiCompatibilityBridge` and the previous `Material` for the dialogs | Remove the wrapper if there are no such widgets |
| A `fullScreen` dialog with `tapOutside()` must not be closed with the back button of Android | `androidWillPop: () => false` |
| `EasyDialogAnimationConfiguration.unbounded()` | `.bounded()`, or `.withController()` for a spring |
| Your own class of a dialog overrides `createInsert` and `createRemove` | `layout` |
| Your own class implements `IEasyOverlay` | `insert` instead of `insertDialog` and `removeDialog` |

#### The application uses `package:flutter/material.dart`

It compiles, but the dialogs do not see its theme, and the widgets that need a `Material`, e.g. `TextField`, `ListTile` and `InkWell`, do not find it. In debug mode they throw "No Material widget found", and there is an error at the start:

```text
FlutterEasyDialogs does not see the theme of the application.
```

Choose one:

- Migrate the application to `material_ui`. With Flutter 3.50 or higher `dart fix --apply` changes the imports. If it does not add the dependency, run `flutter pub add material_ui`. Read the [guide of Flutter](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui) first, also about the localizations.
- Stay on `flutter_easy_dialogs: ^5.2.0`.
- Update the package now and the application later. Add `material_ui` to the dependencies and wrap `FlutterEasyDialogs` once:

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

`PositionedShell.banner()`, `TooltipShell.bubble()` and the texts take the colors from this `material_ui.Theme`.

#### The application uses `material_ui` and a package that does not

Previously `FlutterEasyDialogs` was a `Material` for the widgets of `package:flutter/material.dart`, e.g. an `InkWell` of another package in a dialog or on a page without a `Scaffold`. Now it is a `Material` only for the widgets of `material_ui`. Add the previous one:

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

#### The back button of Android

Without `androidWillPop` it does the same as a tap outside and the Escape key:

```dart
menu.fullScreen().tapOutside().show(); // 5.x stays on the screen, 6.x is hidden.
```

- `willDismiss`, `onDismissed` and `instantly` of `tapOutside` are used.
- If `tapOutside` has no `onDismissed`, it is taken from the previous gesture, the same way as for a tap outside. `.tap(onDismissed: () => true).tapOutside()` returns `true`, so set the result of a cancellation: `.tapOutside(onDismissed: () => false)`.
- A dialog without `tapOutside` stays on the screen, as before.
- A dialog with `androidWillPop` works as before.

#### Your own class of a dialog

One method places the dialog instead of two:

```dart
// 5.x
@override
EasyOverlayBoxInsertion createInsert(Widget decorated) =>
    super.createInsert(Align(child: decorated));

// 6.x
@override
Widget layout(Widget decorated) => Align(child: decorated);
```

It is the outermost widget of the dialog, so it could be a `Positioned`.

Removed: `EasyOverlayBoxMutation`, `EasyOverlayBoxInsertion`, `EasyOverlayBoxRemoval`, `DefaultEasyOverlayBoxInsertion`, `DefaultEasyOverlayBoxRemoval`, `EasyOverlayEntry` and `EasyDialogsOverlayEntry`.

#### Your own `IEasyOverlay`

It inserts the entry, the controller removes and disposes it. A fake in the tests has to insert it as well:

```dart
@override
void insert(OverlayEntry entry) => overlayKey.currentState!.insert(entry);
```
