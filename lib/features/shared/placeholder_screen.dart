import 'package:flutter/material.dart';

/// Ecrã temporário. Substituir pelos ecrãs reais à medida que forem feitos.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen(this.title, {super.key, this.child});

  final String title;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(child: child ?? Text(title)),
      );
}
