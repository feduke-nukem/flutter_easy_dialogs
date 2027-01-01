## 6.0.0
See the [migration guide](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%205.x%20to%206.x-topic.html).
* **BREAKING:** The package uses [material_ui](https://pub.dev/packages/material_ui) instead of `package:flutter/material.dart`, which is deprecated since Flutter 3.50. The dialogs take the theme of an application that uses `material_ui`. An application that uses `package:flutter/material.dart` still compiles, but the dialogs lose its theme. In debug mode there is an error about it, and the migration guide has a wrapper for such an application.
* **BREAKING:** `FlutterEasyDialogs` and its scope are a `Material` only for the widgets of `material_ui`. The widgets of `package:flutter/material.dart` that need it, e.g. `TextField`, `ListTile` and `InkWell` of another package, throw "No Material widget found" in a dialog or on a page without a `Scaffold`. Add the previous `Material`, see the migration guide.
* **BREAKING:** Without `androidWillPop` the back button and the back gesture of Android do the same as a tap outside and the Escape key: they dismiss a `FullScreenDialog` with `tapOutside`. Previously it stayed on the screen. To keep it, return `false` from `androidWillPop`. If `tapOutside` has no `onDismissed`, the result is taken from the previous gesture, as for a tap outside.
* **BREAKING:** Removed `EasyDialog.createInsert` and `EasyDialog.createRemove`. Override `EasyDialog.layout` to place your own dialog.
* **BREAKING:** `IEasyOverlay` has a single method `insert` instead of `insertDialog` and `removeDialog`. The controller removes and disposes the entries itself.
* **BREAKING:** Removed `EasyOverlayBoxMutation`, `EasyOverlayBoxInsertion`, `EasyOverlayBoxRemoval`, `DefaultEasyOverlayBoxInsertion`, `DefaultEasyOverlayBoxRemoval`, `EasyOverlayEntry` and `EasyDialogsOverlayEntry`.
* **BREAKING:** Removed `EasyDialogAnimationConfiguration.unbounded`. Its value became infinite right after the start, so an animation could not use it. Use `.bounded()`, or `.withController()` for a spring.
* **FIX:** The `OverlayEntry` of a dialog is disposed after the dialog is hidden.
* **FEAT:** Added a skill for AI agents to migrate from 5.x.

## 5.2.0
The public API is the same. A dialog with a background works with the focus the same way as `showDialog`, see [Focus](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Decorations-topic.html).
* **FIX:** `autofocus` works inside of a dialog, the keyboard is opened for it. Previously the field did not receive the focus if the page had it.
* **FIX:** A dialog with `fadeBackground` or `blurBackground` takes the focus from the page under it, if there is something to focus in the dialog. Enter no longer presses a button of the page, Tab and the arrows stay in the dialog. The keyboard of the page is closed and opened again after the dialog, also if the user has hidden it before. If a loader is replaced with a form, the dialog takes the focus at this moment, unless something above it has the focus.
* **FIX:** `tapOutside` no longer dismisses a dialog when a menu that it has opened is tapped, e.g. `DropdownMenu`, `MenuAnchor`, `Autocomplete` or the menu of a text field.
* **FIX:** `tapOutside` no longer dismisses a dialog when another dialog or a page above it is tapped.
* **FIX:** `tapOutside` that is applied after `fadeBackground` or `blurBackground` dismisses a dialog on a tap on the background. Previously it worked only before them.
* **FEAT:** The Escape key dismisses a dialog with `tapOutside` the same way as a tap outside if the focus is in the dialog.
* **FEAT:** If the builder is not added, `FlutterEasyDialogs.controller` and the static methods that use it, e.g. `show` and `hide`, throw a `FlutterError` that explains what to do.
* **REFACTOR:** `FocusScope.of(context)` inside of a dialog is about this dialog, not about the page or the application. If it was used to control a field of the page, use `node.requestFocus()` and `FocusManager.instance.primaryFocus?.unfocus()`.
* **REFACTOR:** A screen reader reads the texts of a dialog one by one, the same way as with `showDialog`. Previously the texts of all the dialogs were a single piece.
* **DOCS:** Added a quick start to the README, tables to choose a dialog and a way to hide it, the order of decorations, tests and `Navigator` inside of a dialog. The examples that wait for a result no longer hide themselves after 3 seconds.

## 5.1.0
* **CHORE:** Minimum Flutter version is now 3.47.0, minimum Dart version is 3.13.0. The public API and the behavior are the same as in 5.0.0.
* **DOCS:** The examples and the skills for AI agents use dot shorthands (`sdk: ^3.10.0` in the application) and primary constructors (`sdk: ^3.13.0`).

## 5.0.0
See the [migration guide](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%204.x%20to%205.x-topic.html).
* **BREAKING:** `show` of `FlutterEasyDialogs`, `EasyDialogsController` and `EasyDialog` returns `EasyDialogHandle`. It is a `Future` of the result, so `await` works as before, and it hides only its own dialog. A mock of the controller has to return `EasyDialogHandle.value`.
* **BREAKING:** `EasyDialog.hide` and `EasyDialog.isShown` are about the last show of this very dialog, not about any dialog with the same id. They look for the id only if the dialog was never shown.
* **BREAKING:** Removed `EasyDialogContext.dispose`, it was deprecated in 4.2.0.
* **FEAT:** Added skills for AI agents: usage, decorations and migration from 4.x. Run `dart run skills@ get` to install them.
* **FEAT:** The same `EasyDialog` could be shown again after it is hidden.
* **REFACTOR:** `EasyDialog.decorate` of a dialog that is shown or hidden returns a dialog that was never shown. Previously it could not be shown.

## 4.5.0
* **FEAT:** Added `FlutterEasyDialogs.scope`: separate dialogs of a page or its part. They are removed with it, covered by the pages above and could have the same ids as the dialogs of the application.
* **FEAT:** Added `FlutterEasyDialogs.of` and `FlutterEasyDialogs.maybeOf` to get the controller of the closest scope or of the application.
* **FEAT:** `EasyDialogsController` could be created without an overlay and passed to `FlutterEasyDialogs.scope` to show the dialogs of a page without `BuildContext`.
* **REFACTOR:** `EasyDialog.hide` and `EasyDialog.isShown` look for the id where the dialog was shown. Nothing changes for the dialogs of the application.
* **REFACTOR:** `draggable` uses the available space instead of the screen size. It matters only if `FlutterEasyDialogs` or a decoration around the dialog is smaller than the screen.

## 4.4.0
* **FEAT:** Added `EasyDialogDecoration.avoidKeyboard` (and the `avoidKeyboard()` shortcut) to keep a dialog above the keyboard. It can be applied at any place among the other decorations. Without it nothing changes ([issue 36](https://github.com/feduke-nukem/flutter_easy_dialogs/issues/36))

## 4.3.0
* **FEAT:** `TooltipDialog` that does not fit above or below the target is shown on the opposite side if it fits there, its `offset` is mirrored vertically. If your own decoration draws an arrow, take the side from the new `TooltipDialog.alignmentOf` instead of `alignment`.
* **REFACTOR:** `TooltipDialog` is displayed one frame after `show`: its place is chosen when the whole application is laid out. If a widget test taps the tooltip right after `show`, it needs one more `pump()`.
* **FIX:** `TooltipDialog` is shown in the right place if its target is scrolled, moved, replaced or mounted in the same frame, e.g. by `setState` right before `show`. If there is no target, the error is reported at the end of the frame.
* **FIX:** `TooltipDialog` no longer throws if its content is resized, e.g. by `expansion`, while the target is unmounted or scrolled away and kept alive.
* **FIX:** A tooltip whose target is inside of another tooltip is centered on it.
* **FIX:** A tooltip stays at the target if a decoration calls `TooltipDialog.follow` inside of a `Padding` or another widget that moves it.
* **FIX:** `TooltipDialog` no longer throws if `follow` was called before `show` and the target is unmounted.
* **FIX:** Tooltips that are made of the same `TooltipDialog` no longer share their state. The next one could stay on the screen without its target or be shown away from it.
* **FIX:** Several full screen backgrounds of a `TooltipDialog` cover the whole screen.
* **FIX:** `TooltipDialog` no longer throws if `slideHorizontal`, `slideVertical` or `bounce` is applied after a full screen background. The tooltip itself does not move then, `bounce` only fades it. Apply them before the background to animate the tooltip.

## 4.2.0
* **REFACTOR:** `FullScreenDialog` receives the back button with `WidgetsBindingObserver`, the same way as the application does. It is asked before all the widgets above `FlutterEasyDialogs`, but after the other observers that were registered earlier. It no longer works if the application creates `EasyDialogsController` itself or adds `FlutterEasyDialogs` above a `Router` that is already shown.
* **REFACTOR:** Every `show` has a single owner of its animation, timer and result.
* **REFACTOR:** All the gestures and the back button dismiss a dialog the same way: `willDismiss` or `androidWillPop` is asked, then `onDismissed` is called and the dialog is hidden.
* **FIX:** Deep links are no longer lost after the first `FullScreenDialog`.
* **FIX:** `show` and `hide` always complete, also when a dialog is hidden twice, replaced or hidden from its own callback, e.g. with `await hide` in `onDismissed`. With `withController` they still wait for the application if `willReverse` is `false` or if something else drives the controller during the hiding.
* **REFACTOR:** `hide` completes when the dialog is removed and no longer waits for an async result, only `show` does.
* **FIX:** A dialog that is hidden before it is displayed, e.g. from its `onInit`, is never displayed.
* **FIX:** `EasyDialog.state` is already updated in the callbacks of the decorations and stays correct if they fail.
* **FIX:** If several dialogs with the same id are requested in a row, only the last one is shown, `show` of the skipped ones completes at once. `hide` and `hideWhere` also cancel the one that is waiting.
* **REFACTOR:** When a dialog is replaced, `show` of the previous one completes after the new one is displayed, not before it.
* **REFACTOR:** `EasyDialog.context` stays available after the dialog is hidden, it used to throw.
* **FIX:** The first result that is not `null` is returned instead of the last one.
* **FIX:** A result of a wrong type no longer leaves the dialog on the screen, `show` completes with an error.
* **FIX:** `hide` no longer completes with an error of an async result, `show` does. The error stays unhandled if an earlier result is returned instead.
* **FIX:** An error in a decoration callback is reported to `FlutterError.onError` and no longer breaks the dialog. An error in `onInit` or in the decoration itself still completes `show` if there is no result yet, the dialog is removed.
* **FIX:** `willDismiss` and `androidWillPop` are not asked again until they answer. `onDismissed` is called only once.
* **FIX:** A late answer of `willDismiss` or `androidWillPop` is ignored if the dialog is already removed.
* **FIX:** `EasyDialogDismiss.swipe` returns the dialog to its place if `willDismiss` fails, it used to stay off the screen.
* **FIX:** `EasyDialogDismiss.swipe` asks `willDismiss` once instead of twice and takes it from the previous dismiss if it has none.
* **FIX:** An error in `onDismissed` no longer leaves the dialog on the screen, `show` completes with it.
* **FIX:** `FullScreenDialog` takes the back button and the back gesture when predictive back is enabled (Android 13+). They no longer close the page below or the application.
* **FIX:** Only the last shown `FullScreenDialog` receives the back button.
* **FIX:** `show` completes when `FlutterEasyDialogs` is removed from the tree, `onHidden` and `onDispose` of its dialogs are called.
* **FIX:** All the animations work with curves that go beyond 0..1 (e.g. `Curves.elasticOut`), with such a `tweenSequence` and with a spring in `withController`.
* **FIX:** An animation with `interval`, `reversed` or `tweenSequence` receives its lifecycle callbacks and is available with `EasyDialogDecoration.of`.
* **FIX:** The animations no longer leave listeners in the controller of `withController`.
* **FIX:** If several dialogs use the same controller of `withController`, it is disposed with the last one of them, not with the first one.
* **CHORE:** Deprecated `EasyDialogContext.dispose`, it is not needed.

## 4.1.0
* **FEAT:** Added `TooltipDialog`: a tooltip shown next to an `EasyTooltipTarget` by its id. It follows the target (e.g. while scrolling), stays within the screen, and is hidden when the target is unmounted. Supports all existing animations and dismisses.
* **FEAT:** Added `TooltipShell.bubble`: a ready to use tooltip bubble with an arrow pointing at the target.
* **FEAT:** Added `EasyDialogDismiss.tapOutside` (and the `tapOutside()` shortcut) to dismiss a dialog on tap outside of it.
* **FIX:** `EasyDialogAnimation.expansion` keeps the content width instead of taking all available width.
* **CHORE:** Minimum Flutter version is now 3.29.0.

## 4.0.6
* **FIX:** Removed `final` modifier from `EasyDialogsController` class to enable mocking ([issue 45](https://github.com/feduke-nukem/flutter_easy_dialogs/issues/45))

## 4.0.5
* **FEAT:** https://github.com/feduke-nukem/flutter_easy_dialogs/issues/40
* **FEAT:** Made `FlutterEasyDialogs.controller` public API by removing `@visibleForTesting` annotation ([issue 42](https://github.com/feduke-nukem/flutter_easy_dialogs/issues/42))

## 4.0.4
* **FIX:** Fixed https://github.com/feduke-nukem/flutter_easy_dialogs/issues/37
* **FIX:** Fixed https://github.com/feduke-nukem/flutter_easy_dialogs/issues/38

## 4.0.3
* **FIX:** Adds necessary fields to clone methods.

## 4.0.2
* **FIX:** Fixed https://github.com/feduke-nukem/flutter_easy_dialogs/issues/33

## 4.0.1
* **FIX:** Fixed https://github.com/feduke-nukem/flutter_easy_dialogs/issues/29

## 4.0.0
* **BREAKING:** Every dialog now has it's own id and could be shown with more control ([issue 27](https://github.com/feduke-nukem/flutter_easy_dialogs/issues/27))
* **BREAKING** The default curve for all animations are now `Curves.linear` ([issue 25](https://github.com/feduke-nukem/flutter_easy_dialogs/issues/25))

## 3.2.0
* **FEATURE:** Added draggable ability for the dialogs ([issue 23](https://github.com/feduke-nukem/flutter_easy_dialogs/issues/23))

## 3.1.2
* **FIX:** Fixed "Concurrent modification during iteration" in `hideWhere` #20
* **FIX:** Fixed the inability to await the result from the `show` method due to awaiting the animation controller's `forward` method when the dialog was hidden before the animation is completed.

## 3.1.1+2
* **DOC:** Added FAQ

## 3.1.1+1
* **DOC:** Improved documentation

## 3.1.1
* **FIX:** Fixed default slideHorizontal direction to leftToRight
* **FIX:** Fixed androidPop method dismiss select from context
* **FIX:** Removed FullScreenDismiss due to useless existence since introducing extensions

## 3.1.0
* **FEAT:** Added extensions syntax style
* **FEAT:** All animations and dismisses are common to use

## 3.0.0+2
* **DOC:** Improved documentation

## 3.0.0+1
* **DOC:** Improved documentation

## 3.0.0
* Major release

## 3.0.0-dev.4+1
* **DOC:** Improved documentation

## 3.0.0-dev.4
* **DOC:** Improved documentation
* **FEAT:** More flexible animations

## 3.0.0-dev.3+1
* **DOC:** Improved documentation

## 3.0.0-dev.3
* **DOC:** Improved documentation

## 3.0.0-dev.2
* **DOC:** Improved documentation
* **FIX:** Removed collection dependency

## 3.0.0-dev.1

* **BREAKING:** 
The package conception has been completely redesigned, focusing solely on dialogs (eliminating any managers). 
There are no longer `Decorators`, but rather `Decoration`, providing a more efficient and flexible way to describe dialog behavior. 
Separation of packages is no longer necessary as everything is now contained within this single package. 
The minimum required Dart version has been increased to `3.0.0`.
* **DOC:** The documentation and examples have been completely reworked.
* **FEAT:** Dialogs can now return result values.showing
## 2.0.8+6

* Improved documentation
## 2.0.8+5

* Fixed dart doc topics
## 2.0.8+4

* Updated dart doc topics and readme
## 2.0.8+3

* Added dart doc topics
## 2.0.8+2

* Updated README.MD

## 2.0.8+1

* Updated README.MD

## 2.0.8

* Fixed FlutterEasyDialogs export

## 2.0.7+3

* Fixed repository link

## 2.0.7+2

* Updated readme 

## 2.0.7+1

* Fixed readme typos 

## 2.0.7

* Fixed readme typos 

## 2.0.6

* Fixed readme typos 
## 2.0.5
* Provider is now public as there is no opportunity to make static extension methods in Dart.

* Readme updated.
## 2.0.4

* Readme updated.

* `IEasyDialogManagerController` replaced with `IEasyDialogsManagerProvider` as it makes more sense now.

* The controller property of FlutterEasyDialogs has been removed, and replaced with a simple use method.

* Renamed `IEasyDialogsManagerRegistrar` to `IEasyDialogsManagerRegistry`.

## 2.0.3

* Readme update

## 2.0.2

* Readme changes

## 2.0.0

* Major release

## 2.0.1-alpha-2

* Reworked animators, shells, dismissibles.
* Moved managers to separated packages.
* Reworked usage/register api.

## 2.0.1-alpha

* Updated README.md 

## 2.0.0-alpha (Breaking changes)

* Completely redesigned API and project structure
* BREAKING: `showModalBanner`, `hideModalBanner`, `hideAllBanners`, `hideBanner`, `showBanner` are deprecated now and will be removed in 2.1.0
* BREAKING: Removed theming
* BREAKING: New providing animations approach. Previous will be removed in 2.1.0
* Covered with tests 
* `EasyAnimationSettings` renamed to `EasyAnimationConfiguration` and extended. Provided `FullScreenDialogManager` and `PositionedDialogManager` usage of this
* Increased test coverage
* BREAKING: Removed unnecessary factories 

## 1.1.0

* Fixed typos
* Refactored project structure
* `Agents` renamed to `Managers`
* Added `BlockAndroidBackButtonMixin` and `SingleAutoDisposalControllerMixin` with tests
* Reworked inserting/removing dialogs in overlay
* Provided tests on insert/remove strategies

## 1.0.8

* Fixed typos
* Removed auto opacity apply to provided color (FullScreenBlur)
* FullScreen renamed to EasyFullScreen and is public now
* Transitions are public now
* Removed default modal banner color
* BREAKING: Reworked `CustomAgents` API

## 1.0.7

* Fixed case, when overlay entry was not removed
## 1.0.6

* Fixed modal banner decoration and some typos

## 1.0.5

* Removed pointless assert for dismissible callback

## 1.0.4

* Updated description

## 1.0.3

* Fixed not specified showBanner params (padding, margin, backgroundColor, borderRadius)

## 1.0.2

* Removed typo in folder name. Updated readme
## 1.0.1

* Updated readme

## 1.0.0

* BREAKING: FlutterEasyDialogs.of(context) method for getting dialogsController replaced with static get method based on GlobalKey. EasyDialogsController is now available in any place of the app.
## 0.0.2

* Description changed

## 0.0.1

* Initial release
