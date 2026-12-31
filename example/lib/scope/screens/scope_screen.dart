import 'package:flutter/material.dart';
import 'package:flutter_easy_dialogs/flutter_easy_dialogs.dart';

/// A page with its own dialogs.
class ScopeScreen extends StatelessWidget {
  const ScopeScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const FlutterEasyDialogs.scope(child: _ScopePage());
}

class _ScopePage extends StatelessWidget {
  const _ScopePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dialogs of a page')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () =>
                  FlutterEasyDialogs.of(context)
                      .show(_banner('Closed with the page')),
              child: const Text('Show in the page'),
            ),
            ElevatedButton(
              onPressed: () => FlutterEasyDialogs.of(context).show(_modal()),
              child: const Text('Show full screen in the page'),
            ),
            ElevatedButton(
              // The same id as the one of the page.
              onPressed: () =>
                  FlutterEasyDialogs.show(_banner('Above all the pages')),
              child: const Text('Show in the application'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const _NextPage())),
              child: const Text('Open the next page'),
            ),
          ],
        ),
      ),
    );
  }

  EasyDialog _banner(String text) => Text(text)
      .positioned(position: EasyDialogPosition.bottom, autoHideDuration: null)
      .decorate(
        PositionedShell.banner(
          backgroundColor: Colors.amber.shade200,
          padding: const EdgeInsets.all(20.0),
        ),
      )
      .slideVertical()
      .tap();

  EasyDialog _modal() =>
      const Text('Close with the back button')
          .fullScreen(androidWillPop: () => true)
          .decorate(
            const FullScreenShell.modalBanner(
              padding: EdgeInsets.all(20.0),
              boxDecoration: BoxDecoration(color: Colors.white),
            ),
          )
          .tap()
          .fadeBackground();
}

class _NextPage extends StatelessWidget {
  const _NextPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('The next page')),
    body: const Center(child: Text('It covers the dialogs of the page')),
  );
}
