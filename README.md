<p align="center">  
<a href="https://opensource.org/licenses/MIT"><img src="https://img.shields.io/badge/license-MIT-purple.svg" alt="License: MIT"></a>
<a href="https://codecov.io/gh/feduke-nukem/flutter_easy_dialogs" > 
 <img src="https://codecov.io/gh/feduke-nukem/flutter_easy_dialogs/branch/main/graph/badge.svg?token=3CVX3JGPT4"/> 
</a>
</p>

<div style="display:flex; flex-wrap:wrap;">
    <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/aecc16a6-ddb7-4668-b9fc-57b07b9a742c" width="170"/>
    </a>
    <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/58d9c6b8-236e-492d-92ff-5a4588ffa1e0" width="170"/>
    </a>
    <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/a241b14a-764c-4c4d-b863-e146a0496f1b" width="170"/>
    </a>
     <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/a4854d7b-472f-4aeb-8a82-740f35b07679" width="170"/>
    </a>
    <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/f619a488-1226-47df-b49a-7ac3da36a4f7" width="170"/>
    </a>
    <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/42eee846-6507-47a4-9967-650095798702" width="170"/>
    </a>
    <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/8c2d2d76-aae9-4297-9c82-debac236af7d" width="170"/>
    </a>
     <a style="flex:1;">
        <img src="https://github.com/feduke-nukem/flutter_easy_dialogs/assets/72284940/b0912391-9a62-4eb3-aa75-3da8bc3d85ff" width="170"/>
    </a>
    <a style="flex:1;">
        <img src="https://github.com/user-attachments/assets/8712c5cf-e665-49ae-bcc9-e1a11957d529" width="170"/>
    </a>
</div>


#### What is `FlutterEasyDialogs` ?
It is an open-source package for the Flutter framework that provides easy-to-use and customizable dialogs based on [Overlay](https://api.flutter.dev/flutter/widgets/Overlay-class.html) for use in your application without `BuildContext` or inside of a single page. With this library, you can quickly create and display dialogs such as alerts, confirmation dialogs, info dialogs, and etc.
The library is designed to be lightweight, efficient, and easy to use, making it ideal for developers who want to add dialog functionality to their apps without having to write complex code.

## Quick start

```sh
flutter pub add flutter_easy_dialogs material_ui
```

Add the builder once:

```dart
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(
  MaterialApp(
    builder: FlutterEasyDialogs.builder(),
    home: const HomePage(),
  ),
);
```

The dialogs take the theme from [material_ui](https://pub.dev/packages/material_ui). If your application still imports `package:flutter/material.dart`, see the [migration guide](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%205.x%20to%206.x-topic.html).

Show a dialog from any place, no `BuildContext` is needed:

```dart
const Text('Saved')
    .positioned(position: EasyDialogPosition.bottom)
    .decorate(const PositionedShell.banner())
    .fade()
    .show();
```

Ask the user and wait for the answer:

```dart
Future<bool> confirmDelete() async {
  late final EasyDialogHandle<bool> handle;

  handle = TextButton(
    onPressed: () => handle.hide(result: true),
    child: const Text('Delete'),
  )
      .fullScreen()
      .decorate(
        const FullScreenShell.modalBanner(
          boxDecoration: BoxDecoration(color: Colors.white),
        ),
      )
      .tapOutside()
      .fadeBackground()
      .show<bool>();

  return await handle ?? false;
}
```

A `positioned` dialog hides itself after 3 seconds, a `fullScreen` one stays until it is hidden. To remove the dialogs together with a page, see [Dialogs of a page](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Getting%20started-topic.html).

## Documentation

- [Getting started](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Getting%20started-topic.html)
- [Dialogs](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Dialogs-topic.html)
- [Decorations](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Decorations-topic.html)
- [Migration guide from 5.x to 6.x](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%205.x%20to%206.x-topic.html)
- [Migration guide from 4.x to 5.x](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%204.x%20to%205.x-topic.html)
- [Migration guide from 2.x to 3.x](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/Migration%20guide%20from%202.x%20to%203.x-topic.html)
- [FAQ](https://pub.dev/documentation/flutter_easy_dialogs/latest/topics/FAQ-topic.html)

## Skills for AI agents

The package ships [skills](https://dart.dev/ai/package-skills) that teach AI agents to use it: usage, decorations and migration from 4.x and 5.x. Install them in your project:

```sh
dart run skills@ get -p flutter_easy_dialogs
```

If your agent is not detected, add `--agent claude` or [another one](https://pub.dev/packages/skills).
