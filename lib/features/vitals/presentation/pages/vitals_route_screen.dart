import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:my_wellness/features/vitals/presentation/pages/vitals_screen.dart';

@RoutePage()
class VitalsRouteScreen extends StatelessWidget {
  final int initialTab;
  const VitalsRouteScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) => VitalsScreen(initialTab: initialTab);
}
