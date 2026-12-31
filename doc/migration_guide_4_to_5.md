## Migration from 4.x to 5.x

Every `show` returns an [EasyDialogHandle](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogHandle-class.html): the one of `FlutterEasyDialogs`, of `EasyDialogsController` and of the dialog itself. It is still a `Future` of the result, so `await` works as before.

```dart
final handle = FlutterEasyDialogs.show<int>(dialog);

handle.isShown; // Only about this very dialog.
handle.hide(result: 5); // Hides only this very dialog.

final result = await handle; // 5
```

`handle.hide` checks the type of the result: after `show<int>` it takes `int?` or a `Future` of it, anything else is a compile error. `dialog.hide` and `FlutterEasyDialogs.hide` still take any `Object?`, a wrong type is an error of the `Future` that `show` returned.

If you only call `show`, `FlutterEasyDialogs.hide(id: ...)` and `await`, there is nothing to change.

AI agents can do the migration with the `flutter-easy-dialogs-migration-4-to-5` skill, `dart run skills@ get` installs it.

#### What to change

| Before | After |
|---|---|
| A mock of the controller returns a `Future`: `thenAnswer((_) async => 5)` | `thenAnswer((_) => EasyDialogHandle.value(5))` |
| The mock returns the `Future` of a `Completer` or an error | `EasyDialogHandle.value(completer.future)`, `EasyDialogHandle.value(Future.error(...))` |
| Your own class overrides `Future<T?> show<T>(...)` of `EasyDialogsController` | `EasyDialogHandle<T> show<T>(...)` |
| `var future = dialog.show<int>()` is assigned another `Future` later | `Future<int?> future = dialog.show<int>()` |
| `dialog.hide()` hides any dialog with the same `id` | `FlutterEasyDialogs.hide(id: dialog.id)`, or `hide` of the controller of the scope |
| `dialog.isShown` is about any dialog with the same `id` | `FlutterEasyDialogs.isShown(id: dialog.id)`, or `isShown` of the controller of the scope |
| `dialog.hide()` calls `hide` of your own class that extends `EasyDialogsController` | Call `hide(id: dialog.id)` of your controller |
| `dialog.context.dispose()` | Remove it, it is not needed |

#### `dialog.hide()` and `dialog.isShown`

They are about the last show of this very dialog. Previously they looked for its `id` and could hide another dialog:

```dart
final first = const Text('first').positioned();
final second = const Text('second').positioned(); // The same id.

first.show();
second.show(); // Replaces the first one.

first.hide(); // 4.x hides the second one, 5.x does nothing.
```

- `dialog.hide()` of a dialog that is already removed does nothing. `FlutterEasyDialogs.hide(id: ...)` still throws an assertion error if there is no dialog with this `id`.
- `dialog.isShown` is `true` until the dialog is removed, also while it waits for the previous one with the same `id`.
- A dialog that was never shown still looks for its `id` among the dialogs of the application. So it is fine to create the dialog again to hide the shown one.

#### The same dialog could be shown again

Previously it was an assertion error, now a dialog could be stored and shown again after it is hidden:

```dart
final dialog = const Text('Saved').positioned().fade();

await dialog.show();
await dialog.show();
```

- Wait until it is hidden, e.g. with `await dialog.hide()`. It is still an assertion error to show a dialog that is on the screen.
- `decorate` and its shortcuts, e.g. `fade()`, return another dialog that was never shown.
- With `EasyDialogAnimationConfiguration.withController` do not set `willDispose: true`: the controller is disposed after the first show.
