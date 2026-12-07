import 'package:flutter/material.dart';

class ErdScreen extends StatelessWidget {
  const ErdScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CatStay ERD')),
    body: LayoutBuilder(
      builder: (context, constraints) => InteractiveViewer(
        minScale: 0.6,
        maxScale: 4,
        child: Image.asset(
          'docs/erd/catstay_erd.png',
          width: constraints.maxWidth,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Could not load the ERD image: $error'),
            ),
          ),
        ),
      ),
    ),
  );
}
