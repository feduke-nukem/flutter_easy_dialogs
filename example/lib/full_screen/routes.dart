import 'package:example/full_screen/screens/full_screen_dialog_customization_screen.dart';
import 'package:example/widget/home_template.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/screens.dart';

enum FullScreenDialogRoutes({required final String name}) {
  basicUsage(name: 'basic usage'),
  home(name: 'full screen dialog manager home'),
  customization(name: 'customization');

  Widget get screen {
    switch (this) {
      case .home:
        return HomeTemplate(
          title: 'Full Screen Dialog Manager',
          destinations: {
            for (var element
                in FullScreenDialogRoutes.values
                    .where((element) => element != FullScreenDialogRoutes.home)
                    .toList())
              (element).name: () => (element).route,
          },
        );
      case .basicUsage:
        return const FullScreenDialogManagerBasicUsageScreen();

      case .customization:
        return const FullScreenDialogCustomizationScreen();
    }
  }

  Route get route => _buildRoute(screen);

  Route _buildRoute(Widget child) => MaterialPageRoute(builder: (_) => child);
}
