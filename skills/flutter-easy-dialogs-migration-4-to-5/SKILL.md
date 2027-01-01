---
name: flutter-easy-dialogs-migration-4-to-5
description: >-
  Use when upgrading flutter_easy_dialogs from 4.x to 5.x, or when code does not
  compile or behaves differently after the upgrade, e.g. a mocked show returns
  Future or dialog.hide() no longer hides a dialog with the same id.
metadata:
  install-from: package
---

# Migrate flutter_easy_dialogs from 4.x to 5.x

`show` returns an `EasyDialogHandle<T>` instead of a `Future<T?>`. The handle is a `Future<T?>` as well, so do not change `await`, `then` and `FlutterEasyDialogs.hide(id: ...)`.

## Steps

1. Set `flutter_easy_dialogs: ^5.0.0` and run `flutter pub get`.
2. Run `flutter analyze` and fix the errors with the first table.
3. Find every `.hide(` and `.isShown` that is called on a dialog. The compiler does not report them, check them with the second table.
4. Run the tests.

## The compiler reports

| Before | After |
|---|---|
| `thenAnswer((_) async => 5)` for a mocked `show` | `thenAnswer((_) => EasyDialogHandle.value(5))` |
| The mock returns `completer.future` | `EasyDialogHandle.value(completer.future)` |
| The mock returns an error | `EasyDialogHandle.value(Future.error(error))` |
| An override `Future<T?> show<T extends Object?>(EasyDialog dialog)` | `EasyDialogHandle<T> show<T extends Object?>(EasyDialog dialog)` |
| `var future = dialog.show<int>()` that is assigned another `Future` later | `Future<int?> future = dialog.show<int>()` |
| `dialog.context.dispose()` | Remove the call |

`EasyDialogHandle.value` is only for tests.

## The compiler does not report

`dialog.hide()` and `dialog.isShown` are about the last show of this very dialog. In 4.x they looked for any dialog with the same `id`.

| The code | What to do |
|---|---|
| Hides the same object that was shown | Nothing |
| Hides a new object with the same `id` that was never shown | Nothing, it still looks for the `id` in the application |
| Hides or checks an object that was shown before, to affect another dialog with the same `id` | `FlutterEasyDialogs.hide(id: dialog.id)` and `FlutterEasyDialogs.isShown(id: dialog.id)`, or the same methods of the controller of the scope |
| Expects `dialog.hide()` to call `hide` of an own class that extends `EasyDialogsController` | Call `hide(id: dialog.id)` of this controller |
| Expects an assertion error from the second `dialog.hide()` | It does nothing now |

Since 5.2.0 `FocusScope.of(context)` inside of a dialog is about this dialog, not about the page. If the code controls a field of the page with it, use `node.requestFocus()` and `FocusManager.instance.primaryFocus?.unfocus()`.

## Optional

Do these only if the user asks for more than the upgrade.

- Hide with the handle instead of the `id` where the same code shows the dialog:

```dart
final handle = dialog.show<int>();

handle.hide(result: 5).ignore();
final result = await handle;
```

- Store a dialog and show it again after it is hidden. In 4.x it was an assertion error.
