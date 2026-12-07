import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/constants/hero.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_tab_bar.dart';
import 'package:my_wellness/common/widgets/appbar/custom_app_bar.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/health_profile/presentation/bloc/health_history_bloc.dart';
import 'package:my_wellness/features/health_profile/presentation/widgets/connection_card.dart';
import 'package:my_wellness/features/health_profile/presentation/widgets/history_sections.dart';

@RoutePage()
class MyHealthScreen extends StatelessWidget {
  const MyHealthScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: getIt<HealthHistoryBloc>(),
    child: const _HealthHistoryView(),
  );
}

class _HealthHistoryView extends StatefulWidget {
  const _HealthHistoryView();

  @override
  State<_HealthHistoryView> createState() => _HealthHistoryViewState();
}

class _HealthHistoryViewState extends State<_HealthHistoryView>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);

  @override
  void initState() {
    super.initState();
    final bloc = context.read<HealthHistoryBloc>();
    if (bloc.state.status == HealthHistoryStatus.initial) {
      bloc.add(const LoadHealthHistoryEvent());
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final bloc = context.read<HealthHistoryBloc>();
    final finished = bloc.stream.firstWhere(
      (state) =>
          state.status != HealthHistoryStatus.loading && !state.refreshing,
    );
    bloc.add(const LoadHealthHistoryEvent(silent: true));
    await finished;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<HealthHistoryBloc, HealthHistoryState>(
      builder: (context, state) {
        final history = state.history;
        return NestedScrollView(
          headerSliverBuilder: (context, _) => [
            CustomAppBar(
              title: AppLocalizations.t(context, 'healthHistory.title'),
              titleHeroTag: HeroTags.homeMyHealth,
              bottom: AppTabBar(
                controller: _tabs,
                isScrollable: true,
                tabs: [
                  AppLocalizations.t(context, 'healthHistory.measurementsTab'),
                  AppLocalizations.t(context, 'healthHistory.clinicalTab'),
                  AppLocalizations.t(context, 'healthHistory.careRecordsTab'),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: ConnectionCard(onHistoryRefresh: _refresh),
              ),
            ),
            if (history != null && state.errorMessage != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    AppLocalizations.t(context, 'healthHistory.refreshFailed'),
                  ),
                ),
              ),
          ],
          body: history == null
              ? state.status == HealthHistoryStatus.error
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AppLocalizations.t(
                                context,
                                'healthHistory.loadFailedTitle',
                              ),
                            ),
                            TextButton(
                              onPressed: _refresh,
                              child: Text(
                                AppLocalizations.t(context, 'common.retry'),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const Center(child: CircularProgressIndicator.adaptive())
              : TabBarView(
                  controller: _tabs,
                  children: [
                    RefreshIndicator.adaptive(
                      onRefresh: _refresh,
                      child: MeasurementsSection(history: history),
                    ),
                    RefreshIndicator.adaptive(
                      onRefresh: _refresh,
                      child: ClinicalSection(history: history),
                    ),
                    RefreshIndicator.adaptive(
                      onRefresh: _refresh,
                      child: CareRecordsSection(history: history),
                    ),
                  ],
                ),
        );
      },
    ),
  );
}
