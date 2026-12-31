part of 'easy_dialogs_controller.dart';

/// A dialog that takes the back button and the back gesture of Android.
abstract interface class AndroidBackTarget {
  /// Will be called when Android back button is pressed.
  void onAndroidPop();
}

/// The dialogs of a [FlutterEasyDialogs.scope].
class AndroidBackScope {
  final EasyDialogsController controller;

  /// Whether the scope is on the current page and in the visible tab.
  final ValueGetter<bool> isReachable;

  const AndroidBackScope({required this.controller, required this.isReachable});

  AndroidBackTarget? get _target {
    final target = controller._backTarget.value;
    final isAsked = target != null && isReachable();

    return isAsked ? target : null;
  }
}

/// Gives the back button and the back gesture to the last shown dialog.
///
/// It receives them the same way as [WidgetsApp] does for its [Navigator].
///
/// The dialogs of the application are asked first, they are above the scopes.
/// Then the scopes are asked in the order they were created.
class AndroidBackHandler with WidgetsBindingObserver {
  final EasyDialogsController controller;

  /// Sends the notification to the application above the dialogs.
  final ValueChanged<NavigationNotification> dispatch;

  /// The dialog above which the gesture was started.
  AndroidBackTarget? _gestureTarget;

  /// The last one from the application, it is sent again after the dialog.
  var _notification = const NavigationNotification(canHandlePop: false);

  /// The outer ones are first.
  final _scopes = <AndroidBackScope>[];

  /// Whether Android was told that the back button is taken by a dialog.
  var _isTakenSent = false;

  AndroidBackHandler({required this.controller, required this.dispatch});

  AndroidBackTarget? get _target =>
      controller._backTarget.value ??
      _scopes.map((scope) => scope._target).nonNulls.firstOrNull;

  bool get _isBackTaken => _target != null;

  /// Observers are asked in the order of their registration, so the ones above
  /// the [host] are moved after this one. The order between them is kept.
  void register(BuildContext host) {
    controller._backTarget.addListener(_notifyAndroid);
    final binding = WidgetsBinding.instance..addObserver(this);

    for (final observer in _findObservers(host)) {
      if (!binding.removeObserver(observer)) {
        continue;
      }

      binding.addObserver(observer);
    }
  }

  void dispose() {
    controller._backTarget.removeListener(_notifyAndroid);
    WidgetsBinding.instance.removeObserver(this);
  }

  void addScope(AndroidBackScope scope) {
    _scopes.add(scope);
    scope.controller._backTarget.addListener(_notifyAndroid);
  }

  void removeScope(AndroidBackScope scope) {
    scope.controller._backTarget.removeListener(_notifyAndroid);
    _scopes.remove(scope);
    refresh();
  }

  /// Has to be called when a scope is shown or covered, e.g. with its tab.
  void refresh() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _sendIfChanged());

  /// Has to listen to the application below the dialogs.
  bool onApplicationNotification(NavigationNotification notification) {
    _notification = notification;

    return false;
  }

  /// Has to listen to everything inside of the host.
  bool onNotification(NavigationNotification notification) => _isBackTaken;

  @override
  Future<bool> didPopRoute() async {
    final target = _target;
    target?.onAndroidPop();

    return target != null;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    _gestureTarget = _target;

    if (_gestureTarget == null) {
      return false;
    }

    _PageGestureBlock().start();

    return true;
  }

  @override
  void handleCommitBackGesture() => _gestureTarget?.onAndroidPop();

  // Android forgets it with the activity.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || !_isBackTaken) {
      return;
    }

    // [WidgetsApp] ignores it until it receives the state as well.
    scheduleMicrotask(_notifyAndroid);
  }

  /// From the outer one to the nearest one.
  static Iterable<WidgetsBindingObserver> _findObservers(BuildContext host) {
    final observers = <WidgetsBindingObserver>[];

    host.visitAncestorElements((element) {
      if (_observerOf(element) case final observer?) {
        observers.add(observer);
      }

      return true;
    });

    return observers.reversed;
  }

  static WidgetsBindingObserver? _observerOf(Element element) =>
      switch (element) {
        StatefulElement(state: final WidgetsBindingObserver state) => state,
        Element(
          widget: Router(
            backButtonDispatcher: final WidgetsBindingObserver dispatcher,
          ),
        ) =>
          dispatcher,
        _ => null,
      };

  void _sendIfChanged() {
    if (_isTakenSent == _isBackTaken) {
      return;
    }

    _notifyAndroid();
  }

  /// Without it Android closes the application when there is nothing to pop.
  void _notifyAndroid() {
    _isTakenSent = _isBackTaken;
    final notification = _isTakenSent
        ? const NavigationNotification(canHandlePop: true)
        : _notification;

    dispatch(notification);
  }
}

// TODO(https://github.com/flutter/flutter/issues/152323): remove after the fix.
/// Keeps the pages from taking the gesture that a dialog has taken.
///
/// Only the first observer has to receive it, but Flutter gives it to all of
/// them.
class _PageGestureBlock extends PopEntry<Object?> {
  @override
  final ValueNotifier<bool> canPopNotifier = ValueNotifier(false);

  /// The pages are asked during the same event, so it ends right after it.
  void start() {
    final pages = _findPages();

    for (final page in pages) {
      page.registerPopEntry(this);
    }

    scheduleMicrotask(() => _end(pages));
  }

  void _end(List<ModalRoute<Object?>> pages) {
    for (final page in pages) {
      page.unregisterPopEntry(this);
    }

    canPopNotifier.dispose();
  }

  /// The current page of every navigator.
  static List<ModalRoute<Object?>> _findPages() {
    final pages = <ModalRoute<Object?>>[];

    void visit(Element element) {
      if (element case StatefulElement(state: final NavigatorState navigator)) {
        _addCurrentPage(navigator, pages);
      }

      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);

    return pages;
  }

  static void _addCurrentPage(
    NavigatorState navigator,
    List<ModalRoute<Object?>> pages,
  ) {
    // Does not pop anything, there is no other way to get the current page.
    navigator.popUntil((route) {
      if (route is ModalRoute) {
        pages.add(route);
      }

      return true;
    });
  }
}
