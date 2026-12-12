import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';

void main() => runApp(const MediAlertApp());

class MediAlertApp extends StatelessWidget {
  const MediAlertApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediAlert Senior',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const Scaffold(
        body: Center(child: Text('MediAlert Senior')),
      ),
    );
  }
}
