## Decorations

This class is intended to add specific look or behavior to the dialog content.

The examples use dot shorthands, they need `sdk: ^3.10.0` or higher in the `pubspec.yaml` of your application.

There are several approaches to applying decoration to the dialog:

- **[Combine](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogDecoration/EasyDialogDecoration.combine.html)**
- **[Chain](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogDecoration/EasyDialogDecoration.chain.html)**
- **[Builder](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogDecoration/EasyDialogDecoration.builder.html)**
- **Single**

There is no limit to the quantity of decorations.

#### Order
Every next decoration wraps the result of the previous ones. Apply them from the content to the screen:

1. Shell: `PositionedShell.banner`, `FullScreenShell.modalBanner`, `TooltipShell.bubble`
2. Dismiss: `tapOutside`, `tap`, `animatedTap`, `swipe`
3. Animation of the dialog: `fade`, `slideVertical`, `slideHorizontal`, `bounce`, `expansion`
4. Background: `fadeBackground`, `blurBackground`

```dart
const Text('Dialog')
    .positioned(position: .bottom, autoHideDuration: null)
    .decorate(const PositionedShell.banner())
    .tapOutside()
    .slideVertical()
    .fadeBackground()
    .show();
```

- `tapOutside` before a shell takes a tap on the shell for a tap outside.
- An animation after a background is applied to the background too, e.g. `slideVertical` moves it with the dialog.
- `tapOutside` works both before and after a background (**since version 5.2.0**), `avoidKeyboard` works at any place.

#### Combine
It always happens that there are multiple decorations intended to be applied to a dialog. Easy enough, provided list will be applied in a sequential way:

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    decoration: const .combine([
      EasyDialogAnimation.fade(),
      EasyDialogAnimation.expansion(),
      EasyDialogDismiss.animatedTap(),
    ]),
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
or:
```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    decoration: const EasyDialogAnimation.fade().combined([
      const EasyDialogAnimation.expansion(),
      const EasyDialogDismiss.animatedTap(),
    ]),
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
The result will be the same:

![ezgif-2-89b886cfea](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/7b019125-64b1-4a7d-909a-2040d467a585)

#### Chain
You can chain two decorations one after another:

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    decoration: const .chain(
      EasyDialogAnimation.fade(),
      EasyDialogDismiss.swipe(),
    ),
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

![ezgif-2-bcdedfeb8f](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/ff70ba46-0339-4062-a938-8473f9f05562)


Or chain multiple. In fact, this will provide the same output as `combine` but using a different syntax:

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    decoration: const EasyDialogAnimation.fade()
        .chained(const EasyDialogAnimation.expansion())
        .chained(const EasyDialogDismiss.animatedTap()),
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

![ezgif-2-89b886cfea](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/7b019125-64b1-4a7d-909a-2040d467a585)

#### Builder
You are able to define your custom decoration using `builder` constructor:

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    decoration: .builder(
      (context, dialog) => ScaleTransition(
        scale: dialog.context.animation,
        child: dialog.content,
      ),
    ),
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

![ezgif-4-622106eb6e](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/7a816a8e-6b8c-4227-b331-1d58a5ed0d9c)


You can achieve cool behaviors with this one. For example, you can use other packages such as [flutter_animate](https://pub.dev/packages/flutter_animate) to create impressive effects.

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    animationConfiguration: .withController(
      _controller,
      willReverse: true,
    ),
    decoration: .builder(
      (context, dialog) => dialog.content
          .animate(controller: _controller)
          .scale(curve: Curves.fastOutSlowIn)
          .shake()
          .elevation()
          .slide()
          .fadeIn(),
    ),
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

![ezgif-2-6ee2f2df2f](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/d3b96e2a-c86e-41ed-b1c8-c5a6ece7cd8c)

Here is a more complex example:

```dart
FlutterEasyDialogs.show(
  EasyDialog.fullScreen(
    autoHideDuration: const Duration(seconds: 1),
    animationConfiguration: .withController(
      _controller,
      willReverse: true,
    ),
    decoration: .builder(
      (context, dialog) => AnimatedBuilder(
        animation: dialog.context.animation,
        builder: (context, child) => ColoredBox(
          color: Colors.yellow.withOpacity(
            dialog.context.animation.value.clamp(0.0, 0.5),
          ),
          child: child,
        ),
        child: Center(
          child: dialog.content
              .animate(controller: _controller)
              .fade()
              .rotate()
              .scale()
              .blur(
                begin: const Offset(20.0, 20.0),
                end: const Offset(0.0, 0.0),
              ),
        ),
      ),
    ),
    content: Container(
      height: 150.0,
      width: 150.0,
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

![ezgif-4-6b864d08f9](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/2d4cc2a9-8b4b-46de-b77f-ffa810e38452)

#### Single decoration
That's it, you can provide only a single decoration.

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    position: .bottom,
    decoration: const EasyDialogAnimation.bounce(),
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

![ezgif-4-afefdbe946](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/661b90ca-61a4-4bd7-adb5-d546347909cf)

#### Animation
Just need to mention that there is specific type of decoration that is used to provide animation to dialog.

Blur background and slide from top:

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    autoHideDuration: const Duration(milliseconds: 500),
    decoration: .combine([
      const EasyDialogAnimation.slideVertical(),
      const EasyDialogAnimation.fade(),
      EasyDialogAnimation.blurBackground(
        backgroundColor: Colors.black.withOpacity(0.2),
      )
    ]),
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

![ezgif-4-6738b05ec0](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/2efdf13d-3ab8-48fe-83a3-b71ba9e4d2a1)

Full screen fade background and bounce:

```dart
FlutterEasyDialogs.show(
  EasyDialog.fullScreen(
    autoHideDuration: const Duration(milliseconds: 500),
    decoration: .combine([
      const EasyDialogAnimation.bounce(),
      EasyDialogAnimation.fadeBackground(
        backgroundColor: Colors.black.withOpacity(0.2),
      ),
    ]),
    content: Center(
      child: Container(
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
  ),
);
```

![ezgif-4-18231c2ada](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/92778c4d-9f42-4a61-8102-f0ffb01a662b)

There are some helpful extension methods:

* `reversed` - will reverse the decided animation.
* `interval` - will play the animation within the provided interval.
* `tween sequence` - will apply the provided `TweenSequence` to the animation.

A bit of fun:

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    autoHideDuration: const Duration(milliseconds: 500),
    decoration: .combine([
      const EasyDialogAnimation.fade().interval(0.0, 0.5),
      const EasyDialogAnimation.expansion().reversed(),
      EasyDialogAnimation.fadeBackground(
        backgroundColor: Colors.black.withOpacity(0.6),
      ).tweenSequence(
        TweenSequence([
          TweenSequenceItem(
              tween: Tween(begin: 0.0, end: 0.5), weight: 100),
        ]),
      ),
    ]),
```

![ezgif-4-2a9bea6cda](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/29ddebc3-cee8-4c60-9c7f-9332a2ba0ccd)

#### Dismiss
Generally, it is the way to dismiss dialogs with provided callback which returns some result.

There are a few important things you need to know:
- [OnEasyDismissed](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/OnEasyDismissed.html): a callback that fires when the dialog is dismissed. You can provide some data to be returned as a result of showing the dialog.
- [EasyWillDismiss](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyWillDismiss.html): a callback that fires when the dialog is about to be dismissed. You can decide whether it should be dismissed or not. It is quite similar to [WillPopCallback](https://api.flutter.dev/flutter/widgets/WillPopCallback.html).

```dart 
final res = await FlutterEasyDialogs.show<int>(
  EasyDialog.positioned(
    autoHideDuration: null,
    decoration: const EasyDialogAnimation.fade().chained(
      EasyDialogDismiss.swipe(
        onDismissed: () => 5,
        direction: .vertical,
      ),
    ),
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
final content = Container(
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
);

final res = await content
    .positioned(autoHideDuration: null)
    .fade()
    .swipe(
      direction: .vertical,
      onDismissed: () => 5,
    )
    .show<int>();
```

![ezgif-4-2c10546796](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/06c272be-ae67-40c9-ae95-f57533effe33)

To dismiss a dialog on tap outside of it, use [EasyDialogDismiss.tapOutside](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogDismiss/EasyDialogDismiss.tapOutside.html). The tap is not consumed, so widgets below still receive it. Drags (e.g. scrolling) are not treated as taps.

```dart
const Text('Tooltip')
    .tooltip(targetId: 'profile')
    .decorate(const TooltipShell.bubble())
    .tapOutside(onDismissed: () => 5)
    .show<int>();
```

**Since version 5.2.0** what is shown above the dialog is not outside: a choice in a menu that the dialog has opened, e.g. `DropdownMenu` or the menu of a text field, or a tap on a later dialog does not dismiss it. The Escape key does the same as a tap outside if the focus is in the dialog.

**Since version 6.0.0** the back button of Android does the same as a tap outside in a `fullScreen` dialog without `androidWillPop`.

#### Imagination

You can achieve fascinating results; you are only limited by your imagination!

```dart
FlutterEasyDialogs.show(
  EasyDialog.positioned(
    decoration: .combine([
      const EasyDialogAnimation.fade(),
      const EasyDialogAnimation.expansion(),
      const EasyDialogDismiss.animatedTap(),
      const EasyDialogDismiss.swipe(instantly: false),
      EasyDialogAnimation.fadeBackground(
        backgroundColor: Colors.black.withOpacity(0.6),
      ),
    ]),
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
final content = Container(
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
);

content
    .positioned()
    .fade()
    .expansion()
    .animatedTap()
    .swipe(instantly: false)
    .fadeBackground(
      backgroundColor: Colors.black.withOpacity(0.6),
    )
    .show();
```

![ezgif-4-5450049742](https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/b0912391-9a62-4eb3-aa75-3da8bc3d85ff)

#### Focus

**Since version 5.2.0** a dialog with `fadeBackground` or `blurBackground` takes the focus from the page under it, the same way as `showDialog`:

- the keyboard of the page is closed, the Tab key and the arrows stay in the dialog;
- the focus returns when the dialog is hidden;
- if there is nothing to focus in the dialog, e.g. in a loader, the focus stays where it was. The dialog takes it when a button or a field appears, unless something above the dialog has the focus.

A dialog without a background does not take the focus. If its text field has to receive it at once, set `autofocus: true`.

Inside of a dialog `FocusScope.of(context)` is about this dialog, not about the page. To control a field of the page, use its `FocusNode`, to close the keyboard - `FocusManager.instance.primaryFocus?.unfocus()`.

#### Keyboard

**Since version 4.4.0** you can keep a dialog above the keyboard with [EasyDialogDecoration.avoidKeyboard](https://pub.dev/documentation/flutter_easy_dialogs/latest/flutter_easy_dialogs/EasyDialogDecoration/EasyDialogDecoration.avoidKeyboard.html), e.g. if there is a text field in it:

```dart
final name = await TextField(
  onSubmitted: (text) => FlutterEasyDialogs.hide(id: 'name', result: text),
)
    .positioned(
      id: 'name',
      position: .bottom,
      autoHideDuration: null,
    )
    .decorate(const PositionedShell.banner())
    .fadeBackground()
    .avoidKeyboard()
    .show<String>();
```

Its place among the other decorations does not matter: the dialog is lifted with its shell, `blurBackground` and `fadeBackground` still cover the whole screen.

The dialog takes only the space above the keyboard, so wrap the content that can be higher with a `SingleChildScrollView`. `TooltipDialog` is not lifted, it follows its target.

If your own decoration covers the whole screen, `avoidKeyboard` would cut it at the keyboard. Lift only the content in this decoration instead:

```dart
EasyDialogDecoration.builder(
  (context, dialog) => Stack(
    children: [
      const Positioned.fill(child: ColoredBox(color: Colors.black54)),
      Align(
        alignment: .bottomCenter,
        child: Padding(
          padding: MediaQuery.viewInsetsOf(context),
          // Otherwise a Scaffold inside of the dialog is lifted twice.
          child: MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: dialog.content,
          ),
        ),
      ),
    ],
  ),
);
```


