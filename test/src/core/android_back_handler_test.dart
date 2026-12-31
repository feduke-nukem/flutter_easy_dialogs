import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easy_dialogs/src/core/core.dart';
import 'package:flutter_easy_dialogs/src/full_screen/full_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helper.dart';

Future<Object?> openLink(WidgetTester widgetTester, String location) =>
    sendFromPlatform(
      widgetTester,
      SystemChannels.navigation,
      MethodCall('pushRouteInformation', {'location': location, 'state': null}),
    );

class _Observer with WidgetsBindingObserver {
  final links = <String>[];
  int pops = 0;

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    links.add(routeInformation.uri.toString());

    return Future.value(true);
  }

  @override
  Future<bool> didPopRoute() {
    pops++;

    return Future.value(true);
  }
}

/// The pages follow the gesture with an animation.
final predictiveBackTheme = ThemeData(
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
  ),
);

final class _FailingDecoration extends EasyDialogDecoration<EasyDialog> {
  const _FailingDecoration();

  @override
  Widget call(EasyDialog dialog) => throw 'failed';
}

class _Overlay extends TestVSync implements IEasyOverlay {
  @override
  void insertDialog(EasyOverlayBoxInsertion insertion) {}

  @override
  void removeDialog(EasyOverlayBoxRemoval removal) {}
}

class _BackListener extends StatefulWidget {
  final VoidCallback onBack;
  final bool isRegistered;
  final Widget child;

  const _BackListener({
    required this.onBack,
    required this.child,
    this.isRegistered = true,
  });

  @override
  State<_BackListener> createState() => _BackListenerState();
}

class _BackListenerState extends State<_BackListener>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();

    if (!widget.isRegistered) {
      return;
    }

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Future<bool> didPopRoute() async {
    widget.onBack();

    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _RouterDelegate extends RouterDelegate<Object>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Object> {
  final List<Widget> pages;

  @override
  final navigatorKey = GlobalKey<NavigatorState>();

  _RouterDelegate({required this.pages});

  @override
  Future<void> setNewRoutePath(Object configuration) async {}

  @override
  Widget build(BuildContext context) => Navigator(
    key: navigatorKey,
    pages: [
      for (final page in pages) MaterialPage(key: ValueKey(page), child: page),
    ],
    onDidRemovePage: (page) =>
        pages.removeWhere((e) => ValueKey(e) == page.key),
  );
}

void main() {
  late _Observer observer;

  setUp(() => observer = _Observer());

  tearDown(() => TestWidgetsFlutterBinding.instance.removeObserver(observer));

  /// The [observer] stands for the code that is asked after the dialogs.
  Future<void> pumpApp(WidgetTester widgetTester, Widget app) async {
    await widgetTester.pumpWidget(app);
    TestWidgetsFlutterBinding.instance.addObserver(observer);
  }

  EasyDialog createDialog({VoidCallback? onBack, bool willPop = false}) =>
      EasyDialog.fullScreen(
        content: const SizedBox(key: dialogKey),
        androidWillPop: () {
          onBack?.call();

          return willPop;
        },
      );

  testWidgets('deep links reach the application during and after a dialog', (
    widgetTester,
  ) async {
    await pumpApp(widgetTester, app());

    easyOverlayState.controller.show(createDialog());
    await widgetTester.pumpAndSettle();
    expect(await openLink(widgetTester, '/during'), isTrue);
    expect(observer.links, ['/during']);

    easyOverlayState.controller.hide(id: FullScreenDialog.defaultId);
    await widgetTester.pumpAndSettle();
    expect(await openLink(widgetTester, '/after'), isTrue);
    expect(observer.links, ['/during', '/after']);
  });

  testWidgets('back is given only to the dialog while it is shown', (
    widgetTester,
  ) async {
    var backs = 0;
    await pumpApp(widgetTester, app());

    easyOverlayState.controller.show(createDialog(onBack: () => backs++));
    await widgetTester.pumpAndSettle();
    expect(await pressBack(widgetTester), isTrue);
    expect((backs, observer.pops), (1, 0));
    expect(find.byKey(dialogKey), findsOneWidget);

    easyOverlayState.controller.hide(id: FullScreenDialog.defaultId);
    await widgetTester.pumpAndSettle();
    await pressBack(widgetTester);
    expect((backs, observer.pops), (1, 1));
  });

  testWidgets('back is given to the last shown dialog', (widgetTester) async {
    final backs = <String>[];
    EasyDialog create(String id) => EasyDialog.fullScreen(
      id: id,
      content: Text(id),
      androidWillPop: () {
        backs.add(id);

        return true;
      },
    );
    await pumpApp(widgetTester, app());
    easyOverlayState.controller.show(create('first'));
    easyOverlayState.controller.show(create('last'));
    await widgetTester.pumpAndSettle();

    await pressBack(widgetTester);
    await widgetTester.pumpAndSettle();
    expect(find.text('first'), findsOneWidget);
    expect(find.text('last'), findsNothing);

    await pressBack(widgetTester);
    await widgetTester.pumpAndSettle();
    expect(backs, ['last', 'first']);
    expect(find.text('first'), findsNothing);
    expect(observer.pops, 0);
  });

  testWidgets(
    'back is given only to the dialog without an entrance animation',
    (widgetTester) async {
      var backs = 0;
      await pumpApp(widgetTester, app());
      easyOverlayState.controller.show(
        EasyDialog.fullScreen(
          content: const SizedBox(),
          animationConfiguration:
              const EasyDialogAnimationConfiguration.bounded(
                duration: Duration.zero,
              ),
          androidWillPop: () {
            backs++;

            return false;
          },
        ),
      );
      await widgetTester.pumpAndSettle();

      await pressBack(widgetTester);
      expect((backs, observer.pops), (1, 0));
    },
  );

  testWidgets('back is free if the dialog failed to be shown', (
    widgetTester,
  ) async {
    Object? error;
    await pumpApp(widgetTester, app());
    easyOverlayState.controller
        .show(
          EasyDialog.fullScreen(
            content: const SizedBox(),
            decoration: const _FailingDecoration(),
          ),
        )
        .then<void>(
          (_) {},
          onError: (Object e) {
            error = e;
          },
        );
    await widgetTester.pump();
    expect(error, 'failed');

    await pressBack(widgetTester);
    expect(observer.pops, 1);

    // The id is free as well.
    easyOverlayState.controller.show(createDialog());
    await widgetTester.pumpAndSettle();
    expect(find.byKey(dialogKey), findsOneWidget);
  });

  for (final isSettled in [false, true]) {
    testWidgets('back is free after the host is removed with a dialog, '
        'is settled: $isSettled', (widgetTester) async {
      var isHidden = false;
      await pumpApp(widgetTester, app());
      easyOverlayState.controller
          .show(createDialog())
          .then((_) => isHidden = true);
      await widgetTester.pump();

      if (isSettled) {
        await widgetTester.pumpAndSettle();
      }

      await widgetTester.pumpWidget(const SizedBox());
      await pressBack(widgetTester);

      expect(isHidden, isTrue);
      expect(observer.pops, 1);
    });
  }

  testWidgets('back closes the dialog', (widgetTester) async {
    var isHidden = false;
    await pumpApp(widgetTester, app());
    easyOverlayState.controller
        .show(createDialog(willPop: true))
        .then((_) => isHidden = true);
    await widgetTester.pumpAndSettle();

    await pressBack(widgetTester);
    await widgetTester.pumpAndSettle();

    expect(find.byKey(dialogKey), findsNothing);
    expect(isHidden, isTrue);
    expect(observer.pops, 0);
  });

  group('pages do not receive back under a dialog', () {
    late BuildContext page;

    Widget createPage(String name) => Builder(
      builder: (context) {
        page = context;

        return Scaffold(body: Text(name));
      },
    );
    Route<void> createRoute(Widget child) =>
        MaterialPageRoute(builder: (_) => child);

    final nestedNavigator = GlobalKey<NavigatorState>();
    final applications = {
      'a page': (createPage('first'), createPage('second')),
      'a form that asks before the closing': (
        createPage('first'),
        PopScope(
          canPop: false,
          onPopInvokedWithResult: (_, __) => fail('the form was asked'),
          child: createPage('second'),
        ),
      ),
      'a nested navigator': (
        NavigatorPopHandler(
          onPopWithResult: (_) => nestedNavigator.currentState!.pop(),
          child: Navigator(
            key: nestedNavigator,
            onGenerateRoute: (_) => createRoute(createPage('first')),
          ),
        ),
        createPage('second'),
      ),
    };
    final events = {
      'the button': pressBack,
      'the button of Android 14': pressBackAsGesture,
      'the gesture': (WidgetTester widgetTester) async {
        await startGesture(widgetTester);
        await updateGesture(widgetTester);
        await commitGesture(widgetTester);
      },
    };

    for (final MapEntry(key: application, value: (first, second))
        in applications.entries) {
      for (final MapEntry(key: event, value: sendBack) in events.entries) {
        testWidgets('$application, $event', (widgetTester) async {
          var backs = 0;
          var willPop = false;

          Future<void> checkBack({required String page}) async {
            final before = backs;
            await sendBack(widgetTester);
            await widgetTester.pumpAndSettle();
            expect(backs, before + 1);
            expect(find.text(page), findsOneWidget);
          }

          await pumpApp(
            widgetTester,
            app(theme: predictiveBackTheme, child: first),
          );
          Navigator.of(page).push(createRoute(second));
          await widgetTester.pumpAndSettle();
          easyOverlayState.controller.show(
            EasyDialog.fullScreen(
              content: const SizedBox(key: dialogKey),
              androidWillPop: () {
                backs++;

                return willPop;
              },
            ),
          );
          await widgetTester.pumpAndSettle();
          await checkBack(page: 'second');
          await checkBack(page: 'second');
          expect(find.byKey(dialogKey), findsOneWidget);

          Navigator.of(page).push(createRoute(createPage('third')));
          await widgetTester.pumpAndSettle();
          await checkBack(page: 'third');
          expect(find.byKey(dialogKey), findsOneWidget);

          willPop = true;
          await checkBack(page: 'third');
          expect(find.byKey(dialogKey), findsNothing);

          await sendBack(widgetTester);
          await widgetTester.pumpAndSettle();
          expect(find.text('third'), findsNothing);
          expect(observer.pops, 0);
        });
      }
    }
  });

  testWidgets('back is given to the dialog of a nested application', (
    widgetTester,
  ) async {
    var backs = 0;
    late BuildContext root;
    await widgetTester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            root = context;

            return const SizedBox();
          },
        ),
      ),
    );
    Navigator.of(root).push<void>(MaterialPageRoute(builder: (_) => app()));
    await widgetTester.pumpAndSettle();
    easyOverlayState.controller.show(createDialog(onBack: () => backs++));
    await widgetTester.pumpAndSettle();

    await pressBack(widgetTester);
    await widgetTester.pumpAndSettle();
    expect(backs, 1);
    expect(find.byKey(dialogKey), findsOneWidget);
  });

  group('back is given to the dialog before', () {
    var backs = 0;

    setUp(() => backs = 0);

    Future<void> checkBack(WidgetTester widgetTester) async {
      await widgetTester.pumpAndSettle();
      easyOverlayState.controller.show(createDialog(onBack: () => backs++));
      await widgetTester.pumpAndSettle();
      await pressBack(widgetTester);
      await widgetTester.pumpAndSettle();
      expect(backs, 1);
      expect(find.byKey(dialogKey), findsOneWidget);
    }

    for (final isInsidePage in [false, true]) {
      testWidgets('a router, the host is inside of a page: $isInsidePage', (
        widgetTester,
      ) async {
        Widget withHost(Widget child, {required bool isNeeded}) =>
            isNeeded ? createHost(child: child) : child;
        final router = _RouterDelegate(
          pages: [
            const Text('first'),
            withHost(const Text('second'), isNeeded: isInsidePage),
          ],
        );
        await widgetTester.pumpWidget(
          MaterialApp.router(
            routerDelegate: router,
            backButtonDispatcher: RootBackButtonDispatcher(),
            builder: (_, child) => withHost(child!, isNeeded: !isInsidePage),
          ),
        );
        await checkBack(widgetTester);
        expect(find.text('second'), findsOneWidget);

        easyOverlayState.controller.hide(id: FullScreenDialog.defaultId);
        await widgetTester.pumpAndSettle();
        await pressBack(widgetTester);
        await widgetTester.pumpAndSettle();
        expect(backs, 1);
        expect(find.text('second'), findsNothing);
      });
    }

    testWidgets('a widget above the application', (widgetTester) async {
      final log = <String>[];
      await widgetTester.pumpWidget(
        _BackListener(onBack: () => log.add('back'), child: app()),
      );
      await checkBack(widgetTester);
      expect(log, isEmpty);
    });
  });

  testWidgets('a widget that is not registered is not asked', (
    widgetTester,
  ) async {
    final log = <String>[];
    await pumpApp(
      widgetTester,
      _BackListener(
        onBack: () => log.add('back'),
        isRegistered: false,
        child: app(),
      ),
    );

    await pressBack(widgetTester);
    expect(log, isEmpty);
    expect(observer.pops, 1);
  });

  testWidgets('it is not registered after the removal', (widgetTester) async {
    final binding = widgetTester.binding;
    late BuildContext host;
    await widgetTester.pumpWidget(
      Builder(
        builder: (context) {
          host = context;

          return const SizedBox();
        },
      ),
    );
    final handler = AndroidBackHandler(
      controller: EasyDialogsController(_Overlay()),
      dispatch: (_) {},
    )..register(host);
    expect(binding.removeObserver(handler), isTrue);

    binding.addObserver(handler);
    handler.dispose();
    expect(binding.removeObserver(handler), isFalse);
  });

  testWidgets('the order of the application is kept', (widgetTester) async {
    late BuildContext root;
    final log = <String>[];
    await widgetTester.pumpWidget(
      MaterialApp(
        builder: (context, child) => _BackListener(
          onBack: () => log.add('back'),
          child: createHost(child: child!),
        ),
        home: Builder(
          builder: (context) {
            root = context;

            return const SizedBox();
          },
        ),
      ),
    );
    Navigator.of(root)
        .push<void>(MaterialPageRoute(builder: (_) => const Text('second')));
    await widgetTester.pumpAndSettle();

    await pressBack(widgetTester);
    await widgetTester.pumpAndSettle();
    expect(log, isEmpty);
    expect(find.text('second'), findsNothing);
  });

  testWidgets('back is given to the dialog after its host is replaced', (
    widgetTester,
  ) async {
    var backs = 0;

    for (final key in [const Key('old'), const Key('new')]) {
      await widgetTester.pumpWidget(KeyedSubtree(key: key, child: app()));
    }
    easyOverlayState.controller.show(createDialog(onBack: () => backs++));
    await widgetTester.pumpAndSettle();

    await pressBack(widgetTester);
    expect(backs, 1);
  });

  group('back gesture', () {
    final backs = <String>[];
    late BuildContext root;

    setUp(backs.clear);

    Future<void> openSecondPage(WidgetTester widgetTester) async {
      await pumpApp(
        widgetTester,
        app(
          theme: predictiveBackTheme,
          child: Builder(
            builder: (context) {
              root = context;

              return const Scaffold(body: Text('first page'));
            },
          ),
        ),
      );
      Navigator.of(root).push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('second page')),
        ),
      );
      await widgetTester.pumpAndSettle();
    }

    void show(String id, {bool willPop = true}) =>
        easyOverlayState.controller.show(
          EasyDialog.fullScreen(
            id: id,
            content: Text(id),
            androidWillPop: () {
              backs.add(id);

              return willPop;
            },
          ),
        );

    Future<void> swipe(WidgetTester widgetTester) async {
      await startGesture(widgetTester);
      await updateGesture(widgetTester);
      await commitGesture(widgetTester);
      await widgetTester.pumpAndSettle();
    }

    testWidgets('above a dialog is only for the dialog', (widgetTester) async {
      await openSecondPage(widgetTester);
      show('dialog');
      await widgetTester.pumpAndSettle();

      await swipe(widgetTester);
      expect(backs, ['dialog']);
      expect(find.text('dialog'), findsNothing);
      expect(find.text('second page'), findsOneWidget);

      await swipe(widgetTester);
      expect(backs, ['dialog']);
      expect(find.text('second page'), findsNothing);
    });

    testWidgets('does nothing when it is cancelled', (widgetTester) async {
      await openSecondPage(widgetTester);
      show('dialog');
      await widgetTester.pumpAndSettle();

      await startGesture(widgetTester);
      await updateGesture(widgetTester);
      await cancelGesture(widgetTester);
      await widgetTester.pumpAndSettle();

      expect(backs, isEmpty);
      expect(find.text('dialog'), findsOneWidget);
      expect(find.text('second page'), findsOneWidget);
    });

    testWidgets('is finished by the page if it was started before the dialog', (
      widgetTester,
    ) async {
      await openSecondPage(widgetTester);
      await startGesture(widgetTester);
      await updateGesture(widgetTester);
      show('dialog');
      await widgetTester.pump();
      await updateGesture(widgetTester);
      await commitGesture(widgetTester);
      await widgetTester.pumpAndSettle();

      expect(backs, isEmpty);
      expect(find.text('dialog'), findsOneWidget);
      expect(find.text('second page'), findsNothing);
      expect(Navigator.of(root).userGestureInProgress, isFalse);
    });

    testWidgets('does not reach the page if the dialog is hidden during it', (
      widgetTester,
    ) async {
      await openSecondPage(widgetTester);
      show('dialog');
      await widgetTester.pumpAndSettle();

      await startGesture(widgetTester);
      easyOverlayState.controller.hide(id: 'dialog', instantly: true);
      await widgetTester.pumpAndSettle();
      await commitGesture(widgetTester);
      await widgetTester.pumpAndSettle();
      expect(backs, isEmpty);
      expect(find.text('second page'), findsOneWidget);

      await swipe(widgetTester);
      expect(find.text('second page'), findsNothing);
    });

    testWidgets('is for the dialog above which it was started', (
      widgetTester,
    ) async {
      await openSecondPage(widgetTester);
      show('below');
      await widgetTester.pumpAndSettle();
      await startGesture(widgetTester);
      show('above');
      await widgetTester.pumpAndSettle();
      await commitGesture(widgetTester);
      await widgetTester.pumpAndSettle();

      expect(backs, ['below']);
      expect(find.text('above'), findsOneWidget);
    });

    testWidgets(
      'is a press of the button when it is committed without a start',
      (widgetTester) async {
        await openSecondPage(widgetTester);
        show('dialog');
        await widgetTester.pumpAndSettle();
        await commitGesture(widgetTester);
        await widgetTester.pumpAndSettle();

        expect(backs, ['dialog']);
        expect(find.text('second page'), findsOneWidget);
      },
    );

    testWidgets('does not ask a hiding dialog with a failed decoration', (
      widgetTester,
    ) async {
      await openSecondPage(widgetTester);
      easyOverlayState.controller.show(
        EasyDialog.fullScreen(
          content: const SizedBox(),
          androidWillPop: () {
            backs.add('dialog');

            return true;
          },
          decoration: EasyDialogDecoration.builder(
            (_, dialog) => dialog.content,
            onHide: () => throw 'failed',
          ),
        ),
      );
      await widgetTester.pumpAndSettle();

      await pressBack(widgetTester);
      await widgetTester.pump(const Duration(milliseconds: 50));
      expect(widgetTester.takeException(), 'failed');
      await pressBack(widgetTester);
      await widgetTester.pumpAndSettle();
      expect(backs, ['dialog']);
    });

    testWidgets('does not ask a dialog that is already hiding', (
      widgetTester,
    ) async {
      await openSecondPage(widgetTester);
      show('dialog');
      await widgetTester.pumpAndSettle();

      await pressBack(widgetTester);
      await widgetTester.pump(const Duration(milliseconds: 50));
      await pressBack(widgetTester);
      await widgetTester.pumpAndSettle();

      expect(backs, ['dialog']);
      expect(find.text('second page'), findsOneWidget);
    });
  });
}
