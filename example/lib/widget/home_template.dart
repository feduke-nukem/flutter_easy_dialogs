import 'package:flutter/material.dart';

class const HomeTemplate({
  required final Map<String, Route Function()> destinations,
  required final String title,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: destinations.entries
                .map(
                  (e) => ElevatedButton(
                    onPressed: () => Navigator.of(context).push(e.value()),
                    child: Text(e.key),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}
