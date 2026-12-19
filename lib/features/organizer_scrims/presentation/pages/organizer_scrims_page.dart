import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import '../widgets/create_scrim_series_sheet.dart';

class OrganizerScrimsPage extends ConsumerStatefulWidget {
  const OrganizerScrimsPage({super.key});

  @override
  ConsumerState<OrganizerScrimsPage> createState() =>
      _OrganizerScrimsPageState();
}

class _OrganizerScrimsPageState extends ConsumerState<OrganizerScrimsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchSeriesList(),
    );
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textPrimary),
        ),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _statusColor(String status) => switch (status.toLowerCase()) {
        'active' => AppColors.success,
        'paused' => AppColors.warning,
        'closed' => AppColors.completedStatus,
        _ => AppColors.draftStatus,
      };

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerScrimControllerProvider);
    final notifier = ref.read(organizerScrimControllerProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Scrims Management', style: AppTextStyles.titleMedium),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final res = await showCreateScrimSeriesSheet(context, ref: ref);
          if (!mounted || res == null) return;
          _snack(res.$2, isError: !res.$1);
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: AppColors.textPrimary),
        label: const Text('New Series', style: AppTextStyles.labelLarge),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm + 4,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final s in ['all', 'active', 'draft', 'paused', 'closed'])
                      Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.sm),
                        child: _FilterPill(
                          label: s == 'all'
                              ? 'All (${state.statusCounts['all'] ?? state.seriesList.length})'
                              : '${s[0].toUpperCase()}${s.substring(1)} (${state.statusCounts[s] ?? 0})',
                          selected: state.statusFilter == s,
                          color: s == 'all'
                              ? AppColors.primary
                              : _statusColor(s),
                          onTap: () => notifier.fetchSeriesList(status: s),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => notifier.fetchSeriesList(refresh: true),
                color: AppColors.primary,
                backgroundColor: AppColors.cardBackground,
                child: _buildBody(state, notifier),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    OrganizerScrimState state,
    OrganizerScrimController notifier,
  ) {
    if (state.isLoading && state.seriesList.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && state.seriesList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 48,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                state.errorMessage!,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: () => notifier.fetchSeriesList(refresh: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Retry', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ),
      );
    }

    if (state.seriesList.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const SizedBox(height: AppSpacing.xxl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: const Column(
              children: [
                Icon(Icons.bolt_rounded, size: 48, color: AppColors.primary),
                SizedBox(height: AppSpacing.md),
                Text('No scrim series yet', style: AppTextStyles.titleMedium),
                SizedBox(height: AppSpacing.xs),
                Text(
                  'Tap "+ New Series" to create daily or weekly scrims with automated time slots.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        96,
      ),
      itemCount: state.seriesList.length,
      itemBuilder: (_, i) => _SeriesCard(
        series: state.seriesList[i],
        statusColor: _statusColor(state.seriesList[i].status),
      ),
    );
  }
}

class _SeriesCard extends StatelessWidget {
  const _SeriesCard({required this.series, required this.statusColor});

  final OrgScrimSeriesEntity series;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.pushNamed(
        AppRoutes.organizerScrimDetail,
        extra: series.id,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(series.name, style: AppTextStyles.titleMedium),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border:
                        Border.all(color: statusColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(
                    series.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (series.gameName != null) series.gameName!,
                series.mode.toUpperCase(),
                '${series.matchesPerSession} matches',
                '${series.slots.length} slot(s)',
              ].join(' • '),
              style: AppTextStyles.bodySmall,
            ),
            if (series.daysOfWeek.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                series.daysOfWeek.map((d) => d.toUpperCase()).join(' · '),
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? color : AppColors.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            color: selected ? color : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
