import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_cached_network_image.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../../profile/presentation/controller/profile_controller.dart';
import '../../domain/organizer_dashboard_entity.dart';
import '../controller/organizer_dashboard_controller.dart';
import 'organizer_requests_page.dart';

class OrganizerDashboardPage extends ConsumerStatefulWidget {
  const OrganizerDashboardPage({
    super.key,
    this.onViewRequests,
    this.onViewTournaments,
    this.onViewScrims,
  });

  final VoidCallback? onViewRequests;
  final VoidCallback? onViewTournaments;
  final VoidCallback? onViewScrims;

  @override
  ConsumerState<OrganizerDashboardPage> createState() =>
      _OrganizerDashboardPageState();
}

class _OrganizerDashboardPageState
    extends ConsumerState<OrganizerDashboardPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(organizerDashboardControllerProvider.notifier).fetch(),
    );
  }

  String? _resolveMediaUrl(String? raw) {
    final s = raw?.trim() ?? '';
    if (s.isEmpty) return null;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    final apiUri = Uri.tryParse(ApiConstants.baseUrl);
    if (apiUri == null || apiUri.host.isEmpty) return s;
    final origin = Uri(
      scheme: apiUri.scheme,
      host: apiUri.host,
      port: apiUri.hasPort ? apiUri.port : null,
    ).toString();
    return '$origin${s.startsWith('/') ? s : '/$s'}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(organizerDashboardControllerProvider);
    final isMutating = ref.watch(
      organizerRequestsControllerProvider.select((s) => s.isMutating),
    );
    final profileName = ref.watch(
      profileControllerProvider.select((s) => s.profile?.name),
    );
    final dashboard = state.dashboard;

    if (state.isLoading && dashboard == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.errorMessage != null && dashboard == null) {
      return PortalStateView.error(
        message: state.errorMessage!,
        onRetry: () => ref
            .read(organizerDashboardControllerProvider.notifier)
            .fetch(refresh: true),
      );
    }

    if (dashboard == null) return const SizedBox.shrink();

    final s = dashboard.stats;
    final m = s.matchStats;
    final org = dashboard.organization;
    final firstName = (profileName ?? 'Organizer').trim().split(' ').first;
    final hPad = PortalBreakpoints.horizontalPadding(context);
    final orgLogoUrl = _resolveMediaUrl(org.logoUrl);

    final kpiTiles = [
      _KpiTile(
        label: 'Tournaments',
        value: '${s.totalTournaments}',
        icon: Icons.emoji_events_rounded,
        color: AppColors.primary,
        onTap: widget.onViewTournaments,
      ),
      _KpiTile(
        label: 'Enrolled Teams',
        value: '${s.totalEnrolledTeams}',
        icon: Icons.groups_rounded,
        color: AppColors.upcomingStatus,
      ),
      _KpiTile(
        label: 'Pending Requests',
        value: '${s.pendingRequestsCount}',
        icon: Icons.assignment_outlined,
        color: AppColors.warning,
        onTap: widget.onViewRequests,
      ),
      _KpiTile(
        label: 'Open Regs',
        value: '${s.openRegistrationsCount}',
        icon: Icons.how_to_reg_rounded,
        color: AppColors.success,
      ),
    ];

    final quickActions = [
      _QuickActionTile(
        icon: Icons.bolt_rounded,
        color: AppColors.primary,
        title: 'Scrims Management',
        subtitle: 'Series, lobbies, bookings & rooms',
        onTap: widget.onViewScrims ??
            () => context.pushNamed(AppRoutes.organizerScrims),
      ),
      _QuickActionTile(
        icon: Icons.business_outlined,
        color: AppColors.upcomingStatus,
        title: 'Organization Profile',
        subtitle: 'Edit name, logo, bio & socials',
        onTap: () => context.pushNamed(AppRoutes.organizerOrganization),
      ),
      _QuickActionTile(
        icon: Icons.workspace_premium_outlined,
        color: AppColors.warning,
        title: 'My Plan & Billing',
        subtitle: 'View subscription & available plans',
        onTap: () => context.pushNamed(AppRoutes.organizerSubscription),
      ),
    ];

    return RefreshIndicator(
      onRefresh: () => ref
          .read(organizerDashboardControllerProvider.notifier)
          .fetch(refresh: true),
      color: AppColors.primary,
      backgroundColor: AppColors.cardBackground,
      child: ResponsivePageBody(
        maxWidth: 1040,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(hPad),
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () =>
                      context.pushNamed(AppRoutes.organizerOrganization),
                  child: Container(
                    width: 44,
                    height: 44,
                    margin: const EdgeInsets.only(right: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: orgLogoUrl != null
                        ? AppCachedNetworkImage(
                            imageUrl: orgLogoUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.shield_outlined,
                              color: AppColors.primary,
                              size: 22,
                            ),
                          )
                        : const Icon(
                            Icons.shield_outlined,
                            color: AppColors.primary,
                            size: 22,
                          ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey, $firstName',
                        style: AppTextStyles.headlineMedium.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        org.name ?? 'Organizer Command Center',
                        style: AppTextStyles.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () =>
                      context.pushNamed(AppRoutes.organizerOrganization),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ORG ${org.completionPercent}%',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.edit_outlined,
                          size: 12,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (org.completionPercent < 100) ...[
              const SizedBox(height: AppSpacing.md),
              _OrgCompletionBanner(
                org: org,
                onTap: () => context.pushNamed(AppRoutes.organizerOrganization),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 700) {
                  return Row(
                    children: [
                      for (var i = 0; i < kpiTiles.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(child: kpiTiles[i]),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: kpiTiles[0]),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(child: kpiTiles[1]),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm + 2),
                    Row(
                      children: [
                        Expanded(child: kpiTiles[2]),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(child: kpiTiles[3]),
                      ],
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            PortalCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Matches Overview',
                    style: AppTextStyles.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MatchMini('Live', '${m.live}', AppColors.liveStatus),
                      _MatchMini(
                        'Scheduled',
                        '${m.scheduled}',
                        AppColors.upcomingStatus,
                      ),
                      _MatchMini(
                        'Completed',
                        '${m.completed}',
                        AppColors.completedStatus,
                      ),
                      _MatchMini('Total', '${m.total}', AppColors.primary),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const PortalSectionHeader(
              title: 'Quick Access',
              icon: Icons.bolt_rounded,
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 700) {
                  return Row(
                    children: [
                      for (var i = 0; i < quickActions.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(child: quickActions[i]),
                      ],
                    ],
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < quickActions.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpacing.sm),
                      quickActions[i],
                    ],
                  ],
                );
              },
            ),
            if (dashboard.openRegistrations.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              PortalSectionHeader(
                title: 'Open Registrations (${s.openRegistrationsCount})',
                icon: Icons.how_to_reg_rounded,
              ),
              ...dashboard.openRegistrations.map(
                (t) => _OpenRegCard(
                  item: t,
                  onCopyLink: () {
                    final raw = t.publicRegisterUrl?.trim() ?? '';
                    final url = raw.isNotEmpty
                        ? (_resolveMediaUrl(raw) ?? raw)
                        : 'https://tournax.in/tournaments/${t.slug}/register';
                    Clipboard.setData(ClipboardData(text: url));
                    showPortalSnackBar(context, 'Registration link copied!');
                  },
                ),
              ),
            ],
            if (dashboard.actionableMatches.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              PortalSectionHeader(
                title: 'Matches Needing Action',
                icon: Icons.sports_esports_rounded,
                trailing: widget.onViewTournaments != null
                    ? TextButton(
                        onPressed: widget.onViewTournaments,
                        child: const Text('Events', style: AppTextStyles.link),
                      )
                    : null,
              ),
              ...dashboard.actionableMatches.map(
                (match) => _ActionableMatchCard(
                  match: match,
                  onTap: widget.onViewTournaments,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            PortalSectionHeader(
              title: 'Pending Requests (${s.pendingRequestsCount})',
              icon: Icons.pending_actions_rounded,
              trailing: widget.onViewRequests != null
                  ? TextButton(
                      onPressed: widget.onViewRequests,
                      child: const Text('View All', style: AppTextStyles.link),
                    )
                  : null,
            ),
            if (dashboard.pendingRequests.isEmpty)
              const PortalStateView(
                compact: true,
                icon: Icons.task_alt_rounded,
                title: 'All caught up',
                message: 'No pending team applications right now.',
              )
            else
              ...dashboard.pendingRequests.take(5).map(
                    (r) => OrganizerRequestCard(
                      request: r,
                      isMutating: isMutating,
                    ),
                  ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.sm + 2),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: AppTextStyles.headlineMedium.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.sm + 2),
              ),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.titleMedium.copyWith(fontSize: 14.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrgCompletionBanner extends StatelessWidget {
  const _OrgCompletionBanner({required this.org, required this.onTap});

  final OrganizerOrgSummaryEntity org;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final missing = <String>[
      if (!org.hasLogo) 'logo',
      if (!org.hasContactEmail) 'email',
      if (!org.hasBio) 'bio',
    ];
    final msg = missing.isEmpty
        ? 'Complete your organization details to build player trust.'
        : 'Missing: ${missing.join(', ')} • ${org.linksCount} link(s)';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.business_outlined,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Organization Profile ${org.completionPercent}% complete',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    msg,
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenRegCard extends StatelessWidget {
  const _OpenRegCard({required this.item, required this.onCopyLink});

  final OrganizerOpenRegTournamentEntity item;
  final VoidCallback onCopyLink;

  @override
  Widget build(BuildContext context) {
    final pct = item.maxTeams > 0
        ? (item.joinedTeamsCount / item.maxTeams).clamp(0.0, 1.0)
        : 0.0;
    return PortalCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: AppTextStyles.titleMedium.copyWith(fontSize: 14.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${item.joinedTeamsCount}/${item.maxTeams} teams • ${item.remainingSlots} slot(s) left',
                      style: AppTextStyles.bodySmall.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: onCopyLink,
                icon: const Icon(Icons.link_rounded, size: 14),
                label: const Text('Copy Link', style: TextStyle(fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  side: BorderSide(
                    color: AppColors.primary.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 5,
              backgroundColor: AppColors.inputFill,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionableMatchCard extends StatelessWidget {
  const _ActionableMatchCard({required this.match, this.onTap});

  final OrganizerActionableMatchEntity match;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isLive = match.status.toLowerCase() == 'live';
    final statusColor =
        isLive ? AppColors.liveStatus : AppColors.upcomingStatus;
    final subParts = [
      match.tournamentName,
      if (match.groupName != null) match.groupName!,
      if (match.map != null) match.map!,
      '${match.teamsCount} teams',
    ];
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: PortalCard(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Center(
                child: Text(
                  '#${match.matchNumber}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    match.name,
                    style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subParts.join(' • '),
                    style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            PortalStatusBadge(
              label: match.status.toUpperCase(),
              color: statusColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchMini extends StatelessWidget {
  const _MatchMini(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.titleMedium.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        Text(label, style: AppTextStyles.bodySmall.copyWith(fontSize: 10)),
      ],
    );
  }
}
