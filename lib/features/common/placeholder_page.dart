import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';

class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Text(AppStrings.comingSoon)),
    );
  }
}
