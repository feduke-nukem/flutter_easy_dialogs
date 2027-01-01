The examples use primary constructors and dot shorthands, set `sdk: ^3.13.0` in the `pubspec.yaml` of your application. Dot shorthands alone need `^3.10.0`.

**Q:** Why do the dialogs have wrong colors, and a `TextField` or a `ListTile` inside of them throws "No Material widget found"?

**A:** The application, or the package with this widget, uses `package:flutter/material.dart`. The dialogs use [material_ui](https://pub.dev/packages/material_ui) since version 6.0.0. See the [migration guide](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%205.x%20to%206.x-topic.html).

**Q:** What can I do if I already have some builders in my `MaterialApp`?

**A:** `FlutterEasyDialogs.builder()` returns a function, so you may simply call it:

```dart
MaterialApp.router(
  builder: (context, child) {
    final mediaQueryData = MediaQuery.of(context);
    final easyDialogsBuilder = FlutterEasyDialogs.builder();
    return MediaQuery(
      data: mediaQueryData.copyWith(textScaleFactor: 1.0),
      child: easyDialogsBuilder(context, child),
    );
  },
);
```

**Q:** I didn't see an option like: 'autoHide'. How to make a dialog to stay until I hide it manually besides setting autoHideDuration: const Duration(days: 999)?

**A:** Each dialog has a property named `autoHideDuration`, and if you pass `null`, it won't automatically hide the dialog. You can then hide the dialog manually later:

```dart
Container(
  color: Colors.blueAccent,
  width: double.infinity,
  height: 200.0,
  child: const Text('Hello World'),
).positioned(autoHideDuration: null).show();

// or
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    autoHideDuration: null,
    content: Container(
      color: Colors.blueAccent,
      width: double.infinity,
      height: 200.0,
      child: const Text('Hello World'),
    ),
  ),
);
```

**Q:** The keyboard covers my dialog. How to keep the dialog above it?

**A:** Add `avoidKeyboard()` to the dialog, see [Decorations](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Decorations-topic.html):

```dart
content.fullScreen().avoidKeyboard().show();
```

**Q:** How to close a dialog together with the page?

**A:** Wrap the page with `FlutterEasyDialogs.scope` and show the dialog with `FlutterEasyDialogs.of(context)`, see [Getting started](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Getting%20started-topic.html):

```dart
FlutterEasyDialogs.of(context).show(content.positioned());
```

**Q:** Why do `DropdownButton`, `PopupMenuButton` and `showDialog` throw an error inside of my dialog, and `showDatePicker` does not open?

**A:** They need a `Navigator`, but the dialogs of the application are above it. Wrap the page with `FlutterEasyDialogs.scope` and show the dialog with `FlutterEasyDialogs.of(context)`, then the `Navigator` of the page is available:

```dart
class const CountryPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FlutterEasyDialogs.scope(
    child: Builder(
      builder: (context) => TextButton(
        onPressed: () => FlutterEasyDialogs.of(context).show(
          DropdownButton<String>(
            hint: const Text('Country'),
            items: const [
              DropdownMenuItem(value: 'nl', child: Text('Netherlands')),
              DropdownMenuItem(value: 'rs', child: Text('Serbia')),
            ],
            onChanged: (country) => debugPrint(country),
          )
              .positioned(position: .center, autoHideDuration: null)
              .tapOutside()
              .fadeBackground(),
        ),
        child: const Text('Choose'),
      ),
    ),
  );
}
```

`DropdownMenu` and `MenuAnchor` do not need a `Navigator`, they work in any dialog.
