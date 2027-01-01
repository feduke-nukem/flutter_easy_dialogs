## Getting started
## Installation
In the `pubspec.yaml` of your flutter project, add the following dependency:

```yaml
dependencies:
  flutter_easy_dialogs: <latest_version>
  material_ui: <latest_version>
```

**Since version 6.0.0** the dialogs take the theme from [material_ui](https://pub.dev/packages/material_ui). If your application still imports `package:flutter/material.dart`, see the [migration guide](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%205.x%20to%206.x-topic.html).

The examples use primary constructors and dot shorthands, set `sdk: ^3.13.0` in the `pubspec.yaml` of your application. Dot shorthands alone need `^3.10.0`.

In your library add the following imports:

```dart
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:material_ui/material_ui.dart';
```

## Setup and usage
 
Wrap your MaterialApp with [FlutterEasyDialogs.builder()](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/FlutterEasyDialogs/builder-constant.html) and you are ready to go.

```dart
class const MyApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      builder: FlutterEasyDialogs.builder(),
    );
  }
}
```

Now you are able to call show methods from [FlutterEasyDialogs](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/FlutterEasyDialogs-class.html) like so:
```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    decoration: const EasyDialogAnimation.fade(),
    content: Container(
      height: 150.0,
      color: Colors.blue[900],
      alignment: .center,
      child: const Text(
        'Dialog',
        style: TextStyle(
          color: Colors.white,
          fontSize: 30.0,
        ),
      ),
    ),
  ),
);
```

Or:

```dart
Container(
  height: 150.0,
  color: Colors.blue[900],
  alignment: .center,
  child: const Text(
    'Dialog',
    style: TextStyle(
      color: Colors.white,
      fontSize: 30.0,
    ),
  ),
).positioned().fade().show();
```

![ezgif-1-c274042f92](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/2d632324-cb62-40b2-a757-bd9e96b8af4e)

Or to hide with the help of specific dialog `id`:

```dart
FlutterEasyDialogs.hide(id: EasyDialogPosition.top);
```

**Since version 5.0.0** `show` returns an [EasyDialogHandle](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogHandle-class.html). It hides this very dialog, even if another one with the same `id` is shown later, and it is a `Future` of the result:

```dart
final handle = FlutterEasyDialogs.show<int>(
  EasyDialog.positioned(
    content: Container(
      height: 150.0,
      color: Colors.amber[900],
      alignment: .center,
      child: const Text('Dialog'),
    ),
    position: .bottom,
    autoHideDuration: null,
  ),
);

// Somewhere else, e.g. when a button of the dialog is pressed.
handle.hide(result: 5);

final result = await handle; // 5
```

- It completes only when the dialog is hidden, so do not await it before calling `hide`.
- A `positioned` dialog hides itself after 3 seconds, then the result is `null`. Pass `autoHideDuration: null` if it has to wait for the user.

If there is no handle at hand, use the `id`:

```dart
final future = Container(
  height: 150.0,
  color: Colors.amber[900],
  alignment: .center,
  child: const Text('Dialog'),
).positioned(position: .bottom, autoHideDuration: null).show<int>();

// Somewhere else, e.g. when a button of the dialog is pressed.
FlutterEasyDialogs.hide(
  id: EasyDialogPosition.bottom,
  result: 5,
);

final result = await future; // 5
```

If needed, there is an option to hide multiple dialogs at once.

```dart
FlutterEasyDialogs.hideWhere<PositionedDialog>(
  (dialog) =>
      dialog.position == .bottom ||
      dialog.position == .top,
);
```

What to choose:

| Call | What it hides |
|---|---|
| `handle.hide()` | this very show, does nothing if it is over |
| `dialog.hide()` | the last show of this very dialog, or the one with its `id` if it was never shown |
| `FlutterEasyDialogs.hide(id: ...)` | whatever is shown with this `id`, an assertion error if there is nothing |
| `FlutterEasyDialogs.hideWhere<PositionedDialog>((_) => true)` | all the matching dialogs |

Prefer the handle. Use the `id` if the code that hides the dialog did not show it.

The user can hide a dialog with a gesture, see [Decorations](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Decorations-topic.html), and a `fullScreen` one with the back button of Android if `androidWillPop` returns `true`. Without `androidWillPop` the back button does the same as a tap outside, see [Dialogs](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Dialogs-topic.html).

#### Dialogs of a page

**Since version 4.5.0** a page or its part can have its own dialogs. Wrap it with [FlutterEasyDialogs.scope](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/FlutterEasyDialogs/FlutterEasyDialogs.scope.html), `FlutterEasyDialogs.builder()` is still needed:

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => const FlutterEasyDialogs.scope(child: ProfileScreen()),
  ),
);
```

Then show the dialogs with the controller of the closest scope:

```dart
FlutterEasyDialogs.of(context).show(
  const Text('Dialog').positioned().fade(),
);
```

- The dialogs are removed with the page, `show` completes with `null` if they have no result yet. After that `show` and `hide` of its controller do nothing.
- The pages that are opened above cover them.
- The same `id` could be used in different scopes.
- If there is no scope above the `context`, it is the controller of the whole application.
- The scope takes all the available space. If its child is smaller, set the size outside: `SizedBox(height: 200, child: FlutterEasyDialogs.scope(...))`.
- The back button of Android closes only the dialogs of the current page and of the visible tab. The kept alive pages of a `TabBarView` or a `PageView` are not hidden for it, so hide their dialogs when the page is changed.

`FlutterEasyDialogs.show` and `dialog.show()` always show the dialog above the whole application, also when they are called inside of a scope.

The `context` has to be below the scope: use a `Builder` or the `context` of `ProfileScreen`, not of the widget that creates the scope.

If there is no such `context`, e.g. in a view model or in the widget that creates the scope, create your own controller and pass it to the scope:

```dart
class _ProfilePageState extends State<ProfilePage> {
  final _dialogsController = EasyDialogsController();

  @override
  void dispose() {
    _dialogsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FlutterEasyDialogs.scope(
        controller: _dialogsController,
        child: ProfileScreen(
          onSaved: () => _dialogsController.show(
            const Text('Saved').positioned(),
          ),
        ),
      );
}
```

- The one who created the controller has to dispose it, the scope only removes its dialogs.
- `show` throws an error until the scope is built, so do not call it from `initState`.
- Only one scope could use the controller at the same time.
- In the tests of the page pass a real `EasyDialogsController` to the scope, a mock of it can not show dialogs.

The pages that are pushed from `ProfileScreen` to the same `Navigator` are not a part of its scope. To share a scope between several pages, wrap their own `Navigator`, e.g. with `ShellRoute` of `go_router`:

```dart
ShellRoute(
  builder: (_, __, child) => FlutterEasyDialogs.scope(child: child),
  routes: [...],
);
```

#### Extension

There is an [extension](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogsX.html) that provides alternative ways to show and hide dialogs.

```dart
final dialog = Container(
  height: 150.0,
  color: Colors.blue[900],
  alignment: .center,
  child: Text(
    'bottom',
    style: const TextStyle(
      color: Colors.white,
      fontSize: 30.0,
    ),
  ),
)
    .positioned(position: .bottom, autoHideDuration: null)
    .fade()
    .swipe(instantly: false)
    .animatedTap()
    .slideHorizontal()
    .slideVertical()
    .blurBackground(backgroundColor: Colors.red.withOpacity(0.5));

final future = dialog.show<int>();

// Somewhere else, e.g. when a button of the dialog is pressed.
dialog.hide(result: 5);

final result = await future; // 5
```

`dialog.hide()` and `dialog.isShown` are about the last show of this very dialog. If it was never shown, they look for its `id` among the dialogs of the application.

The same dialog could be shown again after it is hidden.

![ezgif-5-c6586e94c5](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/5969da40-0d3f-4cb0-8aa3-e166bbe11b6d)

#### Tests

In a widget test use the real package, only add the builder to the tested application:

```dart
testWidgets('shows a banner', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: FlutterEasyDialogs.builder(),
      home: const SizedBox(),
    ),
  );

  final handle = const Text('Saved').positioned().fade().show();
  await tester.pumpAndSettle();
  expect(find.text('Saved'), findsOneWidget);

  handle.hide();
  await tester.pumpAndSettle();
  expect(find.text('Saved'), findsNothing);
});
```

- `pumpAndSettle` never ends while something is animated endlessly, e.g. `CircularProgressIndicator` of a loader. Use `pump()` and then `pump(const Duration(seconds: 1))` instead.
- A tooltip is displayed one frame after `show`.
- In a unit test a mock of [EasyDialogsController](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogsController-class.html) returns `EasyDialogHandle.value(5)` from `show`.
