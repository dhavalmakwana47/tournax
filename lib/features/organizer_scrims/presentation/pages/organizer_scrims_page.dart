import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/organizer_scrim_entity.dart';
import '../controller/organizer_scrim_controller.dart';
import '../widgets/create_scrim_series_sheet.dart';
import '../widgets/scrim_ui_helpers.dart';

class OrganizerScrimsPage extends ConsumerStatefulWidget {
  const OrganizerScrimsPage({super.key, this.embedded = false});

  /// True when shown inside the HomePage tab shell so no duplicate AppBar is rendered.
  final bool embedded;

  @override
  ConsumerState<OrganizerScrimsPage> createState() =>
      _OrganizerScrimsPageState();
}

class _OrganizerScrimsPageState extends ConsumerState<OrganizerScrimsPage> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(organizerScrimControllerProvider.notifier)
          .fetchSeriesList(),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<OrgScrimSeriesEntity> _applySearch(List<OrgScrimSeriesEntity> list) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return list;
    return list.where((s) {
      if (s.name.toLowerCase().contains(q)) return true;
      if ((s.gameName ?? '').toLowerCase().contains(q)) return true;
      if (s.mode.toLowerCase().contains(q)) return true;
      if ((s.slug ?? '').toLowerCase().contains(q)) return true;
      if (s.slots.any((sl) => sl.label.toLowerCase().contains(q))) return true;
      return false;
    }).toList();
  }

  Future<void> _onCreateSeries() async {
    final res = await showCreateScrimSeriesSheet(context, ref: ref);
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onEditSeries(OrgScrimSeriesEntity series) async {
    final res =
        await showEditScrimSeriesSheet(context, ref: ref, series: series);
    if (!mounted || res == null) return;
    showScrimSnackBar(context, res.message, isError: !res.ok);
  }

  Future<void> _onSeriesMenuAction(
    String action,
    OrgScrimSeriesEntity series,
  ) async {
    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    switch (action) {
      case 'edit':
        await _onEditSeries(series);
      case 'generate':
        final res = await notifier.generateSessions(series.id);
        if (!mounted) return;
        showScrimSnackBar(context, res.message, isError: !res.ok);
      case 'activate':
        final res = await notifier.changeStatus(
          series.id,
          ApiConstants.organizerScrimsActivate,
          'activated',
        );
        if (!mounted) return;
        showScrimSnackBar(context, res.message, isError: !res.ok);
      case 'pause':
        final res = await notifier.changeStatus(
          series.id,
          ApiConstants.organizerScrimsPause,
          'paused',
        );
        if (!mounted) return;
        showScrimSnackBar(context, res.message, isError: !res.ok);
      case 'copy_slug':
        final slug = series.slug;
        if (slug == null || slug.isEmpty) return;
        await Clipboard.setData(ClipboardData(text: 'https://tournax.in/scrims/$slug'));
        if (!mounted) return;
        showScrimSnackBar(context, 'Public scrim link copied!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerScrimControllerProvider);
    final notifier = ref.read(organizerScrimControllerProvider.notifier);
    final filtered = _applySearch(state.seriesList);

    final totalCount = state.statusCounts['all'] ?? state.seriesList.length;
    final activeCount = state.statusCounts['active'] ?? 0;
    final draftCount = state.statusCounts['draft'] ?? 0;
    final pausedCount = state.statusCounts['paused'] ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0,
              titleSpacing: AppSpacing.sm,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Scrims Management',
                    style: AppTextStyles.titleMedium,
                  ),
                  Text(
                    '$totalCount total series • $activeCount live',
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  onPressed: state.isLoading
                      ? null
                      : () => notifier.fetchSeriesList(refresh: true),
                  tooltip: 'Refresh',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: state.isMutating ? null : _onCreateSeries,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Series', style: AppTextStyles.labelLarge),
      ),
      body: SafeArea(
        top: false,
        child: ResponsivePageBody(
          maxWidth: 1080,
          child: Column(
            children: [
              Container(
                color: AppColors.surface,
                padding: EdgeInsets.fromLTRB(
                  PortalBreakpoints.horizontalPadding(context),
                  AppSpacing.sm,
                  PortalBreakpoints.horizontalPadding(context),
                  AppSpacing.sm + 4,
                ),
                child: Column(
                  children: [
                    if (widget.embedded) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Scrims Management',
                                  style: AppTextStyles.titleMedium,
                                ),
                                Text(
                                  '$totalCount total series • $activeCount live',
                                  style: AppTextStyles.bodySmall
                                      .copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: state.isLoading
                                ? null
                                : () => notifier.fetchSeriesList(refresh: true),
                            tooltip: 'Refresh',
                            icon: const Icon(
                              Icons.refresh_rounded,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    // ── KPI Summary Row ──
                  Row(
                    children: [
                      Expanded(
                        child: _KpiTile(
                          label: 'Total',
                          count: totalCount,
                          color: AppColors.primary,
                          selected: state.statusFilter == 'all',
                          onTap: () => notifier.fetchSeriesList(status: 'all'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _KpiTile(
                          label: 'Active',
                          count: activeCount,
                          color: AppColors.success,
                          selected: state.statusFilter == 'active',
                          onTap: () =>
                              notifier.fetchSeriesList(status: 'active'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _KpiTile(
                          label: 'Draft',
                          count: draftCount,
                          color: AppColors.draftStatus,
                          selected: state.statusFilter == 'draft',
                          onTap: () =>
                              notifier.fetchSeriesList(status: 'draft'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _KpiTile(
                          label: 'Paused',
                          count: pausedCount,
                          color: AppColors.warning,
                          selected: state.statusFilter == 'paused',
                          onTap: () =>
                              notifier.fetchSeriesList(status: 'paused'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),

                  // ── Search Bar ──
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search series, game, mode, or lobby...',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),

                  // ── Status Filter Pills ──
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final s in const [
                          'all',
                          'active',
                          'draft',
                          'paused',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: _FilterPill(
                              label: s == 'all'
                                  ? 'All ($totalCount)'
                                  : '${s[0].toUpperCase()}${s.substring(1)} (${state.statusCounts[s] ?? 0})',
                              selected: state.statusFilter == s,
                              color: s == 'all'
                                  ? AppColors.primary
                                  : ScrimColors.seriesStatus(s),
                              onTap: () => notifier.fetchSeriesList(status: s),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.divider, height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => notifier.fetchSeriesList(refresh: true),
                color: AppColors.primary,
                backgroundColor: AppColors.cardBackground,
                child: _buildBody(state, notifier, filtered),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildBody(
    OrganizerScrimState state,
    OrganizerScrimController notifier,
    List<OrgScrimSeriesEntity> filtered,
  ) {
    if (state.isLoading && state.seriesList.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && state.seriesList.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: AppColors.error,
                  size: 46,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Could not load scrims',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  state.errorMessage!,
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton.icon(
                  onPressed: () => notifier.fetchSeriesList(refresh: true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry', style: AppTextStyles.labelLarge),
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (filtered.isEmpty) {
      final hasFilter =
          _searchQuery.trim().isNotEmpty || state.statusFilter != 'all';
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    hasFilter ? Icons.search_off_rounded : Icons.bolt_rounded,
                    size: 40,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  hasFilter
                      ? 'No matching scrim series'
                      : 'No scrim series yet',
                  style: AppTextStyles.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  hasFilter
                      ? 'Try clearing your search or switching the status filter.'
                      : 'Create daily or weekly scrims with automated lobbies, room credentials, and team approvals.',
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (hasFilter)
                  OutlinedButton.icon(
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                      notifier.fetchSeriesList(status: 'all');
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    icon: const Icon(
                      Icons.filter_alt_off_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: Text(
                      'Reset Filters',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: _onCreateSeries,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Create First Series',
                      style: AppTextStyles.labelLarge,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    final showFooter = state.hasMoreSeries || state.isLoadingMore;
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.pixels >= n.metrics.maxScrollExtent - 240) {
          notifier.loadMoreSeries();
        }
        return false;
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          96,
        ),
        itemCount: filtered.length + (showFooter ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= filtered.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(
                child: state.isLoadingMore
                    ? const CircularProgressIndicator(color: AppColors.primary)
                    : OutlinedButton.icon(
                        onPressed: notifier.loadMoreSeries,
                        icon: const Icon(Icons.expand_more_rounded, size: 18),
                        label: const Text('Load More Series'),
                      ),
              ),
            );
          }
          return _SeriesCard(
            series: filtered[i],
            onOpen: () => context.pushNamed(
              AppRoutes.organizerScrimDetail,
              extra: filtered[i].id,
            ),
            onMenuAction: (action) => _onSeriesMenuAction(action, filtered[i]),
          );
        },
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.count,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.14)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? color : AppColors.cardBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: selected ? color : AppColors.textPrimary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 10,
                color: selected ? color : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SeriesCard extends StatelessWidget {
  const _SeriesCard({
    required this.series,
    required this.onOpen,
    required this.onMenuAction,
  });

  final OrgScrimSeriesEntity series;
  final VoidCallback onOpen;
  final ValueChanged<String> onMenuAction;

  @override
  Widget build(BuildContext context) {
    final statusColor = ScrimColors.seriesStatus(series.status);
    final activeSlots = series.slots.where((s) => s.isActive).toList();
    final previewSlots = activeSlots.take(2).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top badges + Menu ──
                Row(
                  children: [
                    ScrimStatusPill(
                      label: series.status.toUpperCase(),
                      color: statusColor,
                      showDot: true,
                    ),
                    const SizedBox(width: 6),
                    if (series.gameName != null)
                      ScrimMetaChip(
                        icon: Icons.sports_esports_rounded,
                        label: series.gameName!,
                      ),
                    const SizedBox(width: 6),
                    ScrimMetaChip(
                      icon: Icons.groups_rounded,
                      label: series.mode.toUpperCase(),
                      color: AppColors.accent,
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        side: const BorderSide(color: AppColors.cardBorder),
                      ),
                      onSelected: onMenuAction,
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                      itemBuilder: (_) => [
                        if (!series.isClosed)
                          const PopupMenuItem(
                            value: 'edit',
                            child: _MenuRow(
                              icon: Icons.edit_rounded,
                              label: 'Edit Series',
                            ),
                          ),
                        if (!series.isClosed)
                          const PopupMenuItem(
                            value: 'generate',
                            child: _MenuRow(
                              icon: Icons.auto_awesome_rounded,
                              label: 'Generate 14d Lobbies',
                              color: AppColors.primary,
                            ),
                          ),
                        if (!series.isActive && !series.isClosed)
                          const PopupMenuItem(
                            value: 'activate',
                            child: _MenuRow(
                              icon: Icons.play_arrow_rounded,
                              label: 'Activate Series',
                              color: AppColors.success,
                            ),
                          ),
                        if (series.isActive)
                          const PopupMenuItem(
                            value: 'pause',
                            child: _MenuRow(
                              icon: Icons.pause_rounded,
                              label: 'Pause Series',
                              color: AppColors.warning,
                            ),
                          ),
                        if (series.slug != null && series.slug!.isNotEmpty)
                          const PopupMenuItem(
                            value: 'copy_slug',
                            child: _MenuRow(
                              icon: Icons.link_rounded,
                              label: 'Copy Public Link',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // ── Name & Description ──
                Text(
                  series.name,
                  style: AppTextStyles.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (series.description != null &&
                    series.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    series.description!,
                    style: AppTextStyles.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm + 2),

                // ── Metric Chips ──
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ScrimMetaChip(
                      icon: Icons.calendar_today_rounded,
                      label: ScrimFormatters.formatDaysSummary(
                        series.daysOfWeek,
                      ),
                    ),
                    ScrimMetaChip(
                      icon: Icons.sports_score_rounded,
                      label: '${series.matchesPerSession} matches',
                    ),
                    ScrimMetaChip(
                      icon: Icons.shield_outlined,
                      label: '${series.maxTeamsPerSlot} teams/lobby',
                    ),
                    ScrimMetaChip(
                      icon: series.autoConfirm
                          ? Icons.bolt_rounded
                          : Icons.how_to_reg_rounded,
                      label: series.autoConfirm ? 'Auto-confirm' : 'Manual',
                      color: series.autoConfirm
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ],
                ),

                // ── Time Slot Preview Strip ──
                if (previewSlots.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm + 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      children: [
                        ...previewSlots.map(
                          (sl) => Padding(
                            padding: EdgeInsets.only(
                              bottom: sl == previewSlots.last ? 0 : 4,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 13,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    sl.label,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  ScrimFormatters.formatTimeRange(
                                    sl.startTime,
                                    sl.endTime,
                                  ),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (activeSlots.length > 2) ...[
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '+${activeSlots.length - 2} more active lobby(ies)',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.sm + 2),
                const Divider(color: AppColors.divider, height: 1),
                const SizedBox(height: AppSpacing.sm),

                // ── Footer Row ──
                Row(
                  children: [
                    if (series.startDate != null || series.endDate != null)
                      Expanded(
                        child: Text(
                          '${series.startDate != null ? ScrimFormatters.formatShortDate(series.startDate) : 'Open'} → ${series.endDate != null ? ScrimFormatters.formatShortDate(series.endDate) : 'Ongoing'}',
                          style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    else
                      Expanded(
                        child: Text(
                          '${series.slots.length} lobby(ies) configured',
                          style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                        ),
                      ),
                    const Text(
                      'Manage',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.color,
  });

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textPrimary;
    return Row(
      children: [
        Icon(icon, size: 18, color: c),
        const SizedBox(width: 10),
        Text(
          label,
          style: AppTextStyles.bodyMedium.copyWith(
            color: c,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.18)
              : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: selected ? color : AppColors.cardBorder,
            width: selected ? 1.4 : 1,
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
