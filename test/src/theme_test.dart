// The previous libraries are used by the applications that are not migrated.
// ignore_for_file: deprecated_member_use

import 'package:flutter/cupertino.dart' show CupertinoApp;
import 'package:flutter/material.dart' as legacy;
import 'package:flutter/rendering.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _pageKey = ValueKey('page');
const _targetId = 'target';
const _iconTheme = IconThemeData(color: Color(0xFFFF0000), size: 40.0);

final _theme = ThemeData(
  colorScheme: const .dark(
    surface: Color(0xFF123456),
    onSurface: Color(0xFFABCDEF),
    inverseSurface: Color(0xFF0000FF),
    onInverseSurface: Color(0xFFFF00FF),
  ),
);

const _home = FlutterEasyDialogs.scope(
  child: Center(
    child: EasyTooltipTarget(
      id: _targetId,
      child: SizedBox.square(key: _pageKey, dimension: 50.0),
    ),
  ),
);

/// The wrapper of the migration guide for the widgets of the previous Material.
final _bridgedApp = MaterialApp(
  theme: _theme,
  builder: (context, child) => MaterialUiCompatibilityBridge(
    child: legacy.Material(child: FlutterEasyDialogs(child: child!)),
  ),
  home: _home,
);

/// The wrapper of the migration guide for an application on the previous
/// Material.
Widget _createLegacyApp(Brightness brightness) => legacy.MaterialApp(
  theme: legacy.ThemeData(
    colorSchemeSeed: Colors.teal,
    brightness: brightness,
    iconTheme: _iconTheme,
  ),
  builder: (context, child) => legacy.Material(
    child: Theme(
      data: ThemeData(
        colorSchemeSeed: Colors.teal,
        brightness: legacy.Theme.of(context).brightness,
      ),
      child: FlutterEasyDialogs(
        child: legacy.Theme(data: legacy.Theme.of(context), child: child!),
      ),
    ),
  ),
  home: _home,
);

void main() {
  for (final (name, theme, app, field) in [
    (
      'the application',
      _theme,
      MaterialApp(
        theme: _theme,
        builder: FlutterEasyDialogs.builder(),
        home: _home,
      ),
      const TextField(),
    ),
    (
      'the application with the previous widgets',
      _theme,
      _bridgedApp,
      const legacy.TextField(),
    ),
    for (final brightness in Brightness.values)
      (
        'the previous Material, ${brightness.name}',
        ThemeData(colorSchemeSeed: Colors.teal, brightness: brightness),
        _createLegacyApp(brightness),
        const legacy.TextField(),
      ),
  ]) {
    for (final isScope in [false, true]) {
      group('dialogs take the theme of $name, scope: $isScope:', () {
        Future<void> show(WidgetTester widgetTester, EasyDialog dialog) async {
          await widgetTester.pumpWidget(app);
          expect(widgetTester.takeException(), isNull);
          final page = widgetTester.element(find.byKey(_pageKey));
          final controller = isScope
              ? FlutterEasyDialogs.of(page)
              : FlutterEasyDialogs.controller;
          controller.show(dialog).ignore();
          await widgetTester.pumpAndSettle();
        }

        testWidgets('text', (widgetTester) async {
          await show(widgetTester, const Text('text').fullScreen());

          expect(widgetTester.colorOf('text'), theme.colorScheme.onSurface);
        });

        testWidgets('text field', (widgetTester) async {
          await show(widgetTester, Center(child: field).fullScreen());

          expect(widgetTester.takeException(), isNull);
          expect(
            widgetTester
                .widget<EditableText>(find.byType(EditableText))
                .style
                .color,
            theme.colorScheme.onSurface,
          );
        });

        testWidgets('banner', (widgetTester) async {
          await show(
            widgetTester,
            const Text('text')
                .positioned(autoHideDuration: null)
                .decorate(const PositionedShell.banner()),
          );

          expect(
            widgetTester.widget<ColoredBox>(_above<ColoredBox>('text')).color,
            theme.primaryColor,
          );
        });

        testWidgets('bubble', (widgetTester) async {
          await show(
            widgetTester,
            const Text('text')
                .tooltip(targetId: _targetId)
                .decorate(const TooltipShell.bubble()),
          );

          expect(
            widgetTester.colorOf('text'),
            theme.colorScheme.onInverseSurface,
          );
          expect(
            _above<CustomPaint>('text'),
            paints..path(color: theme.colorScheme.inverseSurface),
          );
        });
      });
    }
  }

  testWidgets('the pages of the previous Material keep their theme', (
    widgetTester,
  ) async {
    await widgetTester.pumpWidget(_createLegacyApp(.light));

    final iconTheme = IconTheme.of(widgetTester.element(find.byKey(_pageKey)));
    expect(iconTheme.color, _iconTheme.color);
    expect(iconTheme.size, _iconTheme.size);
  });

  testWidgets('there is a clear error in an application that is not migrated', (
    widgetTester,
  ) async {
    await widgetTester.pumpWidget(
      legacy.MaterialApp(
        builder: FlutterEasyDialogs.builder(),
        home: const SizedBox(),
      ),
    );

    expect(
      widgetTester.takeException(),
      isFlutterError.having(
        (error) => error.message,
        'message',
        contains('Migrate the application to material_ui'),
      ),
    );
  });

  for (final MapEntry(key: name, value: app) in {
    'CupertinoApp': CupertinoApp(
      builder: FlutterEasyDialogs.builder(),
      home: const SizedBox(),
    ),
    'WidgetsApp': WidgetsApp(
      color: Colors.teal,
      builder: FlutterEasyDialogs.builder(),
    ),
  }.entries) {
    testWidgets('there is no error about the theme in $name', (
      widgetTester,
    ) async {
      await widgetTester.pumpWidget(app);

      expect(widgetTester.takeException(), isNull);
    });
  }
}

Finder _above<T extends Widget>(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(T)).first;

extension on WidgetTester {
  Color? colorOf(String text) =>
      renderObject<RenderParagraph>(find.text(text)).text.style!.color;
}
