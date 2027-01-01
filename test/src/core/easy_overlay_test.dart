import 'package:flutter/foundation.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helper.dart';

const _content = Center(child: SizedBox(key: dialogKey));

class _Overlay extends TestVSync implements IEasyOverlay {
  final key = GlobalKey<OverlayState>();
  final entries = <OverlayEntry>[];

  @override
  void insert(OverlayEntry entry) {
    entries.add(entry);
    key.currentState!.insert(entry);
  }
}

final class _CornerDialog({required super.content}) extends EasyDialog {
  this : super(id: 'corner');

  @override
  Widget layout(Widget decorated) =>
      Positioned(left: 10.0, top: 20.0, child: decorated);

  @override
  EasyDialog clone() => _CornerDialog(content: content);
}

class const _ShowDuringBuild({required final VoidCallback onBuild})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    onBuild();

    return const SizedBox();
  }
}

/// The entries of the package hosts are not reachable from the tests.
List<OverlayEntry> _trackDisposedEntries() {
  final entries = <OverlayEntry>[];

  void onEvent(ObjectEvent event) {
    final object = event.object;

    if (event is! ObjectDisposed || object is! OverlayEntry) {
      return;
    }

    entries.add(object);
  }

  FlutterMemoryAllocations.instance.addListener(onEvent);
  addTearDown(() => FlutterMemoryAllocations.instance.removeListener(onEvent));

  return entries;
}

void main() {
  group('entry of a dialog', () {
    late _Overlay overlay;
    late EasyDialogsController controller;

    Future<void> pumpOverlay(WidgetTester widgetTester) async {
      overlay = _Overlay();
      controller = EasyDialogsController(overlay);
      await widgetTester.pumpWidget(
        MaterialApp(home: Overlay(key: overlay.key)),
      );
    }

    void expectDisposed(OverlayEntry entry) {
      expect(entry.mounted, isFalse);
      expect(() => entry.addListener(() {}), throwsAssertionError);
    }

    testWidgets('is removed and disposed after hiding', (widgetTester) async {
      await pumpOverlay(widgetTester);
      controller.show(_content.fullScreen()).ignore();
      await widgetTester.pumpAndSettle();
      expect(find.byKey(dialogKey), findsOneWidget);

      controller.hide(id: FullScreenDialog.defaultId);
      await widgetTester.pumpAndSettle();

      expect(find.byKey(dialogKey), findsNothing);
      expectDisposed(overlay.entries.single);
    });

    testWidgets('is removed and disposed after the replacement', (
      widgetTester,
    ) async {
      await pumpOverlay(widgetTester);
      controller.show(const Text('first').fullScreen()).ignore();
      await widgetTester.pumpAndSettle();

      controller.show(const Text('second').fullScreen()).ignore();
      await widgetTester.pumpAndSettle();

      expect(find.text('first'), findsNothing);
      expect(find.text('second'), findsOneWidget);
      expect(overlay.entries, hasLength(2));
      expectDisposed(overlay.entries.first);
      expect(overlay.entries.last.mounted, isTrue);
    });

    testWidgets('is removed and disposed with the controller', (
      widgetTester,
    ) async {
      await pumpOverlay(widgetTester);
      controller.show(_content.fullScreen()).ignore();
      await widgetTester.pumpAndSettle();

      controller.dispose();
      await widgetTester.pumpAndSettle();

      expect(find.byKey(dialogKey), findsNothing);
      expectDisposed(overlay.entries.single);
    });
  });

  testWidgets('entry of a dialog is disposed with its scope', (
    widgetTester,
  ) async {
    Widget application({required Widget home}) =>
        MaterialApp(builder: FlutterEasyDialogs.builder(), home: home);
    const page = SizedBox(key: ValueKey('page'));
    await widgetTester.pumpWidget(
      application(home: const FlutterEasyDialogs.scope(child: page)),
    );
    FlutterEasyDialogs.of(widgetTester.element(find.byWidget(page)))
        .show(_content.fullScreen())
        .ignore();
    await widgetTester.pumpAndSettle();
    expect(find.byKey(dialogKey), findsOneWidget);
    final disposed = _trackDisposedEntries();

    await widgetTester.pumpWidget(application(home: page));
    await widgetTester.pumpAndSettle();

    expect(find.byKey(dialogKey), findsNothing);
    expect(disposed, hasLength(1));
  });

  testWidgets('layout could position the dialog', (widgetTester) async {
    await widgetTester.pumpWidget(app());

    easyOverlayState.controller
        .show(
          _CornerDialog(
            content: const SizedBox.square(key: dialogKey, dimension: 50.0),
          ),
        )
        .ignore();
    await widgetTester.pumpAndSettle();

    expect(
      widgetTester.getRect(find.byKey(dialogKey)),
      const Rect.fromLTWH(10.0, 20.0, 50.0, 50.0),
    );
  });

  testWidgets('a dialog that fails to be shown does not stay in the overlay', (
    widgetTester,
  ) async {
    Widget application({Widget? home}) => MaterialApp(
      builder: FlutterEasyDialogs.builder(),
      home: home ?? const SizedBox(),
    );
    Object? error;
    await widgetTester.pumpWidget(application());
    final disposed = _trackDisposedEntries();
    await widgetTester.pumpWidget(
      application(
        home: _ShowDuringBuild(
          onBuild: () => _content.fullScreen().show().then(
            (_) {},
            onError: (Object value) {
              error = value;
            },
          ),
        ),
      ),
    );
    expect(error, isFlutterError);
    expect(disposed, hasLength(1));

    const Text('other').fullScreen(id: 'other').show().ignore();
    await widgetTester.pumpAndSettle();

    expect(find.text('other'), findsOneWidget);
    expect(find.byKey(dialogKey), findsNothing);
    expect(FlutterEasyDialogs.isShown(id: FullScreenDialog.defaultId), isFalse);
  });
}
