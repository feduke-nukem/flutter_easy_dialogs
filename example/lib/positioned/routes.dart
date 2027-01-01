import 'package:example/widget/home_template.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/positioned_dialog_basic_usage.dart';
import 'screens/positioned_dialog_customization_screen.dart';
import 'screens/positioned_dialog_flutter_animate.dart';

enum PositionedDialogRoutes({required final String name}) {
  basicUsage(name: 'basic usage'),
  home(name: 'positioned dialog manager home'),
  flutterAnimmate(name: 'flutter animate'),
  customization(name: 'customization');

  Widget get screen {
    switch (this) {
      case .home:
        return HomeTemplate(
          title: 'Positioned Dialog Manager',
          destinations: {
            for (var element
                in PositionedDialogRoutes.values
                    .where((element) => element != PositionedDialogRoutes.home)
                    .toList())
              (element).name: () => (element).route,
          },
        );
      case .basicUsage:
        return const PositionedDialogManagerBasicUsageScreen();

      case .customization:
        return const PositionedDialogManagerCustomizationScreen();

      case .flutterAnimmate:
        return const PositionedDialogFlutterAnimate();
    }
  }

  Route get route => _buildRoute(screen);

  Route _buildRoute(Widget child) => MaterialPageRoute(builder: (_) => child);
}
