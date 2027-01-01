---
name: flutter-easy-dialogs-decorations
description: >-
  Use when animating, styling or dismissing dialogs of flutter_easy_dialogs 6.x,
  when choosing the order of decorations, when writing a custom
  EasyDialogDecoration, when passing an own AnimationController, when the
  keyboard covers a dialog, or when the focus, the Tab or the Escape key matters.
metadata:
  install-from: package
---

# Decorations of flutter_easy_dialogs

Look at `sdk` in the `pubspec.yaml` of the application. Dot shorthands need `^3.10.0`, with a lower one write `EasyDialogPosition.bottom` instead of `.bottom`. Primary constructors need `^3.13.0`, with a lower one declare the constructor in the body of the class.

`decoration: .fade()` and `.decorate(.banner())` do not compile: `fade`, `swipe` and `banner` belong to `EasyDialogAnimation`, `EasyDialogDismiss` and `PositionedShell`, not to `EasyDialogDecoration`.

A decoration wraps the content of a dialog. Every next one wraps the result of the previous ones, so the order matters.

## Order

Apply them from the content to the screen:

1. Shell: `PositionedShell.banner`, `FullScreenShell.modalBanner`, `TooltipShell.bubble`
2. Dismiss: `tapOutside`, `tap`, `animatedTap`, `swipe`
3. Animation of the dialog: `fade`, `slideVertical`, `slideHorizontal`, `bounce`, `expansion`
4. Background: `fadeBackground`, `blurBackground`

```dart
final result = await const Text('Dialog')
    .positioned(position: .bottom, autoHideDuration: null)
    .decorate(const PositionedShell.banner())
    .tapOutside(onDismissed: () => 0)
    .swipe(onDismissed: () => 1, instantly: false)
    .slideVertical()
    .fadeBackground()
    .show<int>();
```

- Apply `tapOutside` after a shell, otherwise a tap on the shell is outside. Before or after a background does not matter since 5.2.0, in the earlier versions only before it works.
- Apply animations of a tooltip before a background, otherwise the tooltip itself does not move.
- `avoidKeyboard()` works at any place.

`EasyDialogDecoration.combine([...])` and `first.chained(second)` are the same without the shortcuts:

```dart
EasyDialog.fullScreen(
  content: const Text('Dialog'),
  decoration: const .combine([
    FullScreenShell.modalBanner(),
    EasyDialogAnimation.bounce(),
    EasyDialogAnimation.fadeBackground(),
  ]),
);
```

`decorate` and the shortcuts return another dialog. Use the returned one, the original is not changed.

## Dismiss

- `willDismiss` is asked first, the dialog stays if it returns `false`. It could be async.
- `onDismissed` returns the result of `show`. If it is not set, it is taken from the previous dismiss decoration.
- A gesture hides the dialog itself, do not call `hide` from `onDismissed`.
- `tapOutside` does not consume the tap, the widgets below still receive it.
- What is above the dialog is not outside: a menu that it has opened or a later dialog (since 5.2.0).
- Only `tapOutside` handles the Escape key, the same way as a tap (since 5.2.0). The focus has to be in the dialog.
- The back button of Android does the same as a tap outside in a `fullScreen` dialog without `androidWillPop` (since 6.0.0).
- `swipe` hides instantly by default. Pass `instantly: false` to play the hiding animation.

## Custom decoration

Use `EasyDialogDecoration.builder` for a single place:

```dart
EasyDialog.positioned(
  content: const Text('Dialog'),
  decoration: .builder(
    (context, dialog) => ScaleTransition(
      scale: dialog.context.animation,
      child: dialog.content,
    ),
  ),
);
```

Extend the class to reuse it. It has to be `final` or `base`:

```dart
final class const RotationDecoration()
    extends EasyDialogDecoration<EasyDialog> {
  @override
  Widget call(EasyDialog dialog) => RotationTransition(
        turns: dialog.context.animation,
        child: dialog.content,
      );
}
```

- Always put `dialog.content` into the result.
- Take the animation from `dialog.context.animation`, do not create another one.
- `dialog.context` is not available before the dialog is shown.
- The same decoration could be used by several dialogs and shows. Create resources in `init` or `onInit`, release them in `dispose` or `onDispose`.
- An arrow of a tooltip takes the side from `TooltipDialog.alignmentOf(context)`, not from `alignment`.

## Own AnimationController

`withController` does not drive the controller by default:

| Flag | `false`, the default | `true` |
|---|---|---|
| `willForward` | the application starts the animation | `show` starts it |
| `willReverse` | `hide` waits until the application reverses it, there is no auto hide | `hide` reverses it |
| `willDispose` | the application disposes the controller | the last dialog that uses it does |

Pass `willForward: true, willReverse: true` unless the application drives the animation, e.g. with `flutter_animate`:

```dart
EasyDialog slowBanner(AnimationController controller) =>
    const Text('Dialog').positioned(
      animationConfiguration: .withController(
        controller,
        willForward: true,
        willReverse: true,
      ),
    );
```

- Do not set `willDispose: true` for a dialog that is shown again.
- Do not share a controller between dialogs that are shown at the same time: hiding one hides the others.
- To change only the duration, use `EasyDialogAnimationConfiguration.bounded(duration: ..., reverseDuration: ...)`.

## Focus

Since 5.2.0:

| Dialog | Focus |
|---|---|
| with `fadeBackground` or `blurBackground` | takes it from the page and returns it when hidden, Tab stays inside. With nothing to focus, e.g. a loader, does not take it |
| without a background | does not take it, Tab goes through it to the page |
| a field with `autofocus: true` | takes it in any dialog |

- Do not add your own `FocusScope` or `FocusTrap` for this.
- `FocusScope.of(context)` inside of a dialog is about the dialog. Control a field of the page with its `FocusNode`, close the keyboard with `FocusManager.instance.primaryFocus?.unfocus()`.

## Keyboard

```dart
const SingleChildScrollView(child: TextField())
    .positioned(position: .bottom, autoHideDuration: null)
    .decorate(const PositionedShell.banner())
    .fadeBackground()
    .avoidKeyboard()
    .show<String>();
```

The content that is higher than the space above the keyboard has to be scrollable. A tooltip is not lifted, it follows its target.
