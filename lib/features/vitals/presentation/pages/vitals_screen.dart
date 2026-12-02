import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/constants/hero.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_tab_bar.dart';
import 'package:my_wellness/common/widgets/appbar/custom_app_bar.dart';
import 'package:my_wellness/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:my_wellness/features/vitals/presentation/bloc/vitals_capture_bloc.dart';
import 'package:my_wellness/features/vitals/presentation/pages/tabs/bp_tab.dart';
import 'package:my_wellness/features/vitals/presentation/pages/tabs/bs_tab.dart';
import 'package:my_wellness/features/vitals/presentation/widgets/vitals_toast_listener.dart';

@RoutePage()
class VitalsScreen extends StatefulWidget {
  final int initialTab;
  const VitalsScreen({super.key, this.initialTab = 0});

  @override
  State<VitalsScreen> createState() => _VitalsScreenState();
}

class _VitalsScreenState extends State<VitalsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _waitingForAccess = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
    context.read<VitalsCaptureBloc>().add(const LoadVitalsAccessEvent());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VitalsCaptureBloc, VitalsCaptureState>(
      listenWhen: (previous, current) =>
          previous.accessLoading && !current.accessLoading,
      listener: (context, state) {
        final access = state.access;
        if (access?.requiresMonitoring == true) {
          context.router.replace(PricingRoute(initialServiceId: 'monitor'));
          return;
        }
        setState(() => _waitingForAccess = false);
        if (access != null) {
          context.read<VitalsBloc>().add(const LoadVitalsEvent());
        }
      },
      builder: (context, state) {
        if (_waitingForAccess ||
            state.accessLoading ||
            state.access?.requiresMonitoring == true) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator.adaptive()),
          );
        }
        if (state.access == null) {
          return Scaffold(
            appBar: AppBar(
              title: Text(AppLocalizations.t(context, 'vitals.title')),
            ),
            body: Center(
              child: TextButton(
                onPressed: () => context.read<VitalsCaptureBloc>().add(
                  const LoadVitalsAccessEvent(),
                ),
                child: Text(AppLocalizations.t(context, 'common.retry')),
              ),
            ),
          );
        }
        return _buildVitals(context);
      },
    );
  }

  Widget _buildVitals(BuildContext context) {
    return VitalsToastListener(
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (_, _) => [
            CustomAppBar(
              title: AppLocalizations.getString(context, 'vitals.title'),
              titleHeroTag: HeroTags.homeVitals,
              isHome: false,
              bottom: AppTabBar(
                controller: _tabs,
                tabs: [
                  AppLocalizations.getString(context, 'vitals.bloodPressure'),
                  AppLocalizations.getString(context, 'vitals.bloodSugar'),
                ],
                heroTags: [HeroTags.homeBloodPressure, HeroTags.homeBloodSugar],
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabs,
            children: const [BpTab(), BsTab()],
          ),
        ),
      ),
    );
  }
}
