import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../../core/api/api_constants.dart';
import '../../../../../core/api/api_exception.dart';
import '../../../../../core/di/providers.dart';
import '../../../../../core/routes/app_router.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/utils/whatsapp_helper.dart';
import '../../../../../core/widgets/app_cached_network_image.dart';
import '../../../../../core/widgets/portal_ui.dart';
import '../../../../player_requests/presentation/controller/participation_request_controller.dart';
import '../../../../player_requests/presentation/widgets/tournament_lookup_sheet.dart';
import '../../../domain/entities/player_tournament_detail_entity.dart';
import '../../../domain/entities/tournament_entity.dart';
import '../../controller/player_tournament_controller.dart';
import '../../widgets/tournament_badge.dart';

class PlayerTournamentDetailPage extends ConsumerStatefulWidget {
  const PlayerTournamentDetailPage({
    super.key,
    required this.tournament,
  });

  final TournamentEntity tournament;

  @override
  ConsumerState<PlayerTournamentDetailPage> createState() =>
      _PlayerTournamentDetailPageState();
}

class _PlayerTournamentDetailPageState
    extends ConsumerState<PlayerTournamentDetailPage> {
  PlayerTournamentFullDetail? _detail;
  bool _isLoading = true;
  bool _isBusy = false;
  String? _error;
  final Map<int, Set<int>> _selectedPollOptions = {};
  final Set<int> _votingPollIds = {};
  String _selectedStandingScope = 'tournament';

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  String _publicUrl(String slug) => 'https://tournax.in/tournaments/$slug';

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _isLoading = _detail == null;
      _error = null;
    });
    try {
      final result = await ref
          .read(playerTournamentRemoteDatasourceProvider)
          .getFullDetail(
            tournamentId: widget.tournament.id > 0 ? widget.tournament.id : null,
            slug: widget.tournament.slug.isNotEmpty
                ? widget.tournament.slug
                : null,
          );
      if (!mounted) return;
      setState(() {
        _detail = result;
        _isLoading = false;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Failed to load tournament details.';
      });
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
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

  Future<void> _copyText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    _snack('$label copied');
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _snack('Invalid URL', isError: true);
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _snack('Could not open link.', isError: true);
    } catch (_) {
      _snack('Could not open link.', isError: true);
    }
  }

  Future<void> _handleCheckIn(PlayerMyTeamStatus team) async {
    setState(() => _isBusy = true);
    final (ok, msg) = await ref
        .read(playerTournamentControllerProvider.notifier)
        .checkInTournament(
          tournamentId: _detail!.tournament.id,
          teamId: team.teamId,
        );
    if (!mounted) return;
    setState(() => _isBusy = false);
    _snack(msg, isError: !ok);
    if (ok) await _load();
  }

  Future<void> _handleWithdraw(PlayerMyRegistration myReg) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: const Text('Withdraw Application?',
            style: AppTextStyles.titleMedium),
        content: Text(
          'Withdraw "${myReg.teamName}" (${myReg.referenceCode}) from ${_detail!.tournament.name}?',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(
              'Withdraw',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isBusy = true);
    final (ok, msg) = await ref
        .read(participationRequestControllerProvider.notifier)
        .cancelRequest(myReg.id);
    if (!mounted) return;
    setState(() => _isBusy = false);
    _snack(msg, isError: !ok);
    if (ok) await _load();
  }

  Future<void> _handleLeave(PlayerMyTeamStatus team) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        title: const Text('Leave Tournament?', style: AppTextStyles.titleMedium),
        content: Text(
          'Remove "${team.teamName}" from ${_detail!.tournament.name}? You will need to re-register if slots remain.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text(
              'Leave',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    final (ok, msg) = await ref
        .read(playerTournamentControllerProvider.notifier)
        .leaveTournamentWithMessage(
          tournamentId: _detail!.tournament.id,
          teamId: team.teamId,
        );
    if (!mounted) return;
    setState(() => _isBusy = false);
    _snack(msg, isError: !ok);
    if (ok) await _load();
  }

  Future<void> _votePoll(PlayerTournamentPoll poll) async {
    final chosen = _selectedPollOptions[poll.id];
    if (chosen == null || chosen.isEmpty) {
      _snack('Select at least one option first.', isError: true);
      return;
    }

    setState(() => _votingPollIds.add(poll.id));
    try {
      final updated = await ref
          .read(playerTournamentRemoteDatasourceProvider)
          .votePoll(
            tournamentId: _detail!.tournament.id,
            pollId: poll.id,
            optionIds: chosen.toList(),
          );
      if (!mounted) return;
      setState(() {
        _detail = _detail!.copyWithPoll(updated);
        _votingPollIds.remove(poll.id);
        _selectedPollOptions.remove(poll.id);
      });
      _snack('Your vote has been recorded!');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _votingPollIds.remove(poll.id));
      _snack(e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _votingPollIds.remove(poll.id));
      _snack('Failed to submit vote.', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _detail?.tournament.name ?? widget.tournament.name;
    final slug = _detail?.tournament.slug ?? widget.tournament.slug;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Text(
          title,
          style: AppTextStyles.titleMedium,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (slug.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.share_rounded,
                color: AppColors.textPrimary,
                size: 20,
              ),
              color: AppColors.surface,
              onSelected: (value) {
                final url = _publicUrl(slug);
                if (value == 'copy') {
                  _copyText(url, 'Tournament link');
                } else if (value == 'open') {
                  _openUrl(url);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'copy',
                  child: Row(
                    children: [
                      Icon(Icons.copy_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Copy Public Link'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'open',
                  child: Row(
                    children: [
                      Icon(Icons.open_in_new_rounded, size: 18),
                      SizedBox(width: 8),
                      Text('Open in Browser'),
                    ],
                  ),
                ),
              ],
            ),
          IconButton(
            onPressed: _load,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.textPrimary),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _detail == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_error != null && _detail == null) {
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
                _error!,
                style: AppTextStyles.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: _load,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                label: const Text('Retry', style: AppTextStyles.labelLarge),
              ),
            ],
          ),
        ),
      );
    }

    final d = _detail!;
    final t = d.tournament;

    return DefaultTabController(
      length: 5,
      child: ResponsivePageBody(
        maxWidth: 1040,
        child: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs + 2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildCompactHeader(d),
                  const SizedBox(height: AppSpacing.xs + 2),
                  _buildParticipationStrip(d),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyTabBarDelegate(
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorColor: AppColors.primary,
                indicatorWeight: 2.5,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
                tabs: [
                  const Tab(text: 'Overview'),
                  Tab(text: 'Format (${d.stages.length})'),
                  Tab(text: 'Teams (${d.participants.length})'),
                  Tab(text: 'Standings (${d.tournamentStandings.length})'),
                  Tab(text: 'Polls (${d.polls.length})'),
                ],
              ),
            ),
          ),
          if (_error != null)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  0,
                ),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.error,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _error!,
                        style: AppTextStyles.bodySmall
                            .copyWith(color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
        body: TabBarView(
          children: [
            _buildOverviewTab(d, t),
            _buildFormatTab(d),
            _buildTeamsTab(d),
            _buildStandingsTab(d),
            _buildPollsTab(d),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildCompactHeader(PlayerTournamentFullDetail d) {
    final t = d.tournament;
    final reg = d.registration;
    final regOpen = reg?.isOpen ?? false;
    final regColor = regOpen ? AppColors.success : AppColors.textSecondary;
    final joined = d.registeredTeamsCount > 0
        ? d.registeredTeamsCount
        : (reg?.joinedTeamsCount ?? 0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TournamentBadge(status: t.status),
              if (reg != null)
                _Pill(
                  label:
                      (reg.publicLabel ?? (regOpen ? 'Reg Open' : 'Reg Closed'))
                          .toUpperCase(),
                  color: regColor,
                ),
              if (t.gameName != null)
                _Pill(label: t.gameName!.toUpperCase(), color: AppColors.primary),
              if (t.checkInEnabled)
                const _Pill(label: 'CHECK-IN', color: AppColors.warning),
              if (t.allowSubstitute)
                const _Pill(label: 'SUBS', color: AppColors.upcomingStatus),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            t.name,
            style: AppTextStyles.titleMedium.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _InlineMeta(
                icon: Icons.groups_rounded,
                text: '$joined/${t.maxTeams > 0 ? t.maxTeams : '∞'} teams',
                color: AppColors.primary,
              ),
              _InlineMeta(
                icon: Icons.person_outline_rounded,
                text: '${t.maxPlayersPerTeam}/team',
              ),
              _InlineMeta(
                icon: Icons.account_tree_rounded,
                text: '${d.stagesCount} stage${d.stagesCount == 1 ? '' : 's'}',
              ),
              if (t.startDate != null)
                _InlineMeta(
                  icon: Icons.calendar_today_rounded,
                  text: _fmtShort(t.startDate) +
                      (t.endDate != null ? '–${_fmtShort(t.endDate)}' : ''),
                  color: AppColors.warning,
                ),
              if (d.organizer != null)
                _InlineMeta(
                  icon: Icons.shield_outlined,
                  text: d.organizer!.displayName,
                ),
            ],
          ),
          if (d.whatsappNumber != null && d.whatsappNumber!.isNotEmpty) ...[
            const SizedBox(height: 10),
            WhatsAppSupportButton(
              height: 40,
              label: 'Chat with Organizer on WhatsApp',
              onTap: () => WhatsAppHelper.openChat(
                context,
                whatsappDigits: d.whatsappNumber!,
                message: WhatsAppHelper.buildInquiryMessage(
                  eventType: 'tournament',
                  eventName: t.name,
                  slug: t.slug,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildParticipationStrip(PlayerTournamentFullDetail d) {
    final t = d.tournament;
    final regOpen = d.registration?.isOpen ?? false;
    final myTeam = d.myTeam;
    final myReg = d.myRegistration;
    final myRegStatus = myReg?.status.toLowerCase();

    Color stripColor = AppColors.primary;
    IconData stripIcon = Icons.how_to_reg_rounded;
    String statusText = regOpen ? 'Registration Open' : 'Registration Closed';
    String? subText = (t.registrationEnd != null && regOpen)
        ? 'Closes ${_fmtShort(t.registrationEnd)}'
        : null;

    if (myTeam != null) {
      stripColor = myTeam.isCheckedIn ? AppColors.success : AppColors.primary;
      stripIcon = myTeam.isCheckedIn
          ? Icons.verified_rounded
          : Icons.groups_rounded;
      statusText =
          '${myTeam.teamName}${myTeam.seed != null ? ' (#${myTeam.seed})' : ''}';
      subText = myTeam.status.replaceAll('_', ' ').toUpperCase();
    } else if (myReg != null) {
      stripColor = switch (myRegStatus) {
        'approved' => AppColors.success,
        'rejected' => AppColors.error,
        _ => AppColors.warning,
      };
      stripIcon = Icons.assignment_turned_in_rounded;
      statusText =
          '${(myReg.statusLabel ?? myReg.status).toUpperCase()} • ${myReg.teamName}';
      subText = myReg.rejectionReason ?? myReg.referenceCode;
    }

    VoidCallback? primaryTap;
    String? primaryLabel;
    Color primaryBg = AppColors.primary;

    if (myTeam != null && myTeam.canCheckIn) {
      primaryLabel = 'Check In';
      primaryBg = AppColors.success;
      primaryTap = _isBusy ? null : () => _handleCheckIn(myTeam);
    } else if (myTeam != null) {
      primaryLabel = 'Matches';
      primaryTap = () => context.pushNamed(
            AppRoutes.playerMatches,
            extra: PlayerMatchesArgs(
              tournamentId: t.id,
              tournamentName: t.name,
            ),
          );
    } else if (myRegStatus == 'rejected' && regOpen) {
      primaryLabel = 'Re-apply';
      primaryTap = () async {
        await context.pushNamed(
          AppRoutes.playerTournamentApply,
          extra: TournamentApplyArgs(
            tournamentId: t.id,
            tournamentName: t.name,
          ),
        );
        if (mounted) _load();
      };
    } else if (myRegStatus == 'pending') {
      primaryLabel = 'Track';
      primaryBg = AppColors.warning;
      primaryTap = () => context.pushNamed(AppRoutes.playerRequests);
    } else if (regOpen) {
      primaryLabel = 'Participate';
      primaryTap = () async {
        await context.pushNamed(
          AppRoutes.playerTournamentApply,
          extra: TournamentApplyArgs(
            tournamentId: t.id,
            tournamentName: t.name,
          ),
        );
        if (mounted) _load();
      };
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: stripColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: stripColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(stripIcon, color: stripColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: myReg != null
                  ? () => _copyText(myReg.referenceCode, 'Reference code')
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: stripColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subText != null)
                    Text(
                      subText,
                      style: AppTextStyles.bodySmall.copyWith(fontSize: 10.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
          ),
          if (primaryLabel != null) ...[
            const SizedBox(width: 6),
            SizedBox(
              height: 32,
              child: ElevatedButton(
                onPressed: primaryTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBg,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                ),
                child: Text(
                  primaryLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => showTournamentLookupSheet(
              context,
              ref,
              tournamentId: t.id,
              tournamentName: t.name,
            ),
            tooltip: 'Lookup code',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
            padding: EdgeInsets.zero,
            icon: const Icon(
              Icons.qr_code_scanner_rounded,
              size: 17,
              color: AppColors.textPrimary,
            ),
          ),
          if (myTeam == null && myReg != null && myRegStatus == 'pending')
            IconButton(
              onPressed: _isBusy ? null : () => _handleWithdraw(myReg),
              tooltip: 'Withdraw application',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.cancel_outlined,
                size: 17,
                color: AppColors.error,
              ),
            ),
          if (myTeam != null && myTeam.canLeave)
            IconButton(
              onPressed: _isBusy ? null : () => _handleLeave(myTeam),
              tooltip: 'Leave tournament',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.exit_to_app_rounded,
                size: 17,
                color: AppColors.error,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(PlayerTournamentFullDetail d, TournamentEntity t) {
    final org = d.organizer;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (d.awards.isNotEmpty) ...[
          _SectionCard(
            title: 'Awards & Winners',
            icon: Icons.workspace_premium_rounded,
            child: Column(
              children: d.awards
                  .map(
                    (a) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            size: 18,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.displayLabel,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.warning,
                                  ),
                                ),
                                Text(
                                  a.playerName ??
                                      a.teamName ??
                                      'Winner TBA',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (a.value != null)
                            Text(
                              a.value!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (t.description != null && t.description!.isNotEmpty) ...[
          _SectionCard(
            title: 'About Tournament',
            icon: Icons.info_outline_rounded,
            child: Text(
              t.description!,
              style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (t.rules != null && t.rules!.isNotEmpty) ...[
          _SectionCard(
            title: 'Rules & Format Guidelines',
            icon: Icons.gavel_rounded,
            child: Text(
              t.rules!,
              style: AppTextStyles.bodyMedium.copyWith(height: 1.5),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (org != null)
          _SectionCard(
            title: 'Organizer',
            icon: Icons.verified_user_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (org.logoUrl != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AppCachedNetworkImage(
                          imageUrl: org.logoUrl!,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => _orgFallbackAvatar(),
                        ),
                      )
                    else
                      _orgFallbackAvatar(),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            org.displayName,
                            style: AppTextStyles.titleMedium,
                          ),
                          if (org.contactEmail != null)
                            Text(
                              org.contactEmail!,
                              style: AppTextStyles.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (org.description != null && org.description!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(org.description!, style: AppTextStyles.bodySmall),
                ],
                if (org.links.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm + 2),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: org.links
                        .map(
                          (link) => ActionChip(
                            avatar: const Icon(
                              Icons.open_in_new_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              link.title,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.cardBorder),
                            onPressed: () => _openUrl(link.url),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        if (d.awards.isEmpty &&
            (t.description == null || t.description!.isEmpty) &&
            (t.rules == null || t.rules!.isEmpty) &&
            org == null)
          const _EmptyTabState(
            icon: Icons.info_outline_rounded,
            title: 'No additional overview details yet',
            subtitle: 'Check the Format, Teams, and Standings tabs.',
          ),
      ],
    );
  }

  Widget _orgFallbackAvatar() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.shield_rounded, color: AppColors.primary),
    );
  }

  Widget _buildFormatTab(PlayerTournamentFullDetail d) {
    if (d.stages.isEmpty) {
      return const _EmptyTabState(
        icon: Icons.account_tree_outlined,
        title: 'Stages not published yet',
        subtitle: 'Check back once the organizer builds the bracket & schedule.',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ...d.stages.map(
          (stage) => Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: ExpansionTile(
              initiallyExpanded: stage == d.stages.first,
              shape: const Border(),
              collapsedShape: const Border(),
              iconColor: AppColors.primary,
              collapsedIconColor: AppColors.textSecondary,
              title: Text(stage.name, style: AppTextStyles.titleMedium),
              subtitle: Text(
                '${(stage.stageType ?? 'stage').replaceAll('_', ' ').toUpperCase()} • ${(stage.status ?? 'upcoming').toUpperCase()} • ${stage.rounds.length} round(s)',
                style: AppTextStyles.bodySmall,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              children: [
                if (stage.qualificationRules.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: stage.qualificationRules
                          .map(
                            (r) => Text(
                              '• ${r.summary}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
                ...stage.rounds.map(
                  (round) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          round.displayName,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...round.groups.map(
                          (group) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.all(AppSpacing.sm + 2),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        group.name,
                                        style: AppTextStyles.bodyMedium
                                            .copyWith(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${group.teamsCount} teams',
                                      style: AppTextStyles.bodySmall,
                                    ),
                                  ],
                                ),
                                if (group.matches.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  ...group.matches.map(
                                    (m) => Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.sports_esports_rounded,
                                            size: 13,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              '${m.displayName}${m.map != null ? ' • ${m.map}' : ''}',
                                              style: AppTextStyles.bodySmall
                                                  .copyWith(
                                                color: AppColors.textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (m.scheduledAt != null)
                                            Text(
                                              _fmtShort(m.scheduledAt),
                                              style: AppTextStyles.bodySmall
                                                  .copyWith(fontSize: 10),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                                if (group.pointSystem != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Scoring: ${group.pointSystem!.killPoint} pt/kill${group.pointSystem!.rules.isNotEmpty ? ' • #1 = ${group.pointSystem!.rules.first.placementPoints} pts' : ''}',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.warning,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTeamsTab(PlayerTournamentFullDetail d) {
    if (d.participants.isEmpty) {
      return const _EmptyTabState(
        icon: Icons.groups_outlined,
        title: 'No approved teams yet',
        subtitle: 'Teams will appear here once approved by the organizer.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: d.participants.length,
      itemBuilder: (_, idx) {
        final team = d.participants[idx];
        return Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: ExpansionTile(
            shape: const Border(),
            collapsedShape: const Border(),
            iconColor: AppColors.primary,
            collapsedIconColor: AppColors.textSecondary,
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            leading: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                team.seed != null ? '#${team.seed}' : '${idx + 1}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
            title: Text(
              team.shortName != null
                  ? '${team.name} (${team.shortName})'
                  : team.name,
              style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${team.players.length} players${team.country != null ? ' • ${team.country}' : ''}',
              style: AppTextStyles.bodySmall.copyWith(fontSize: 11),
            ),
            trailing: team.status != null
                ? _Pill(
                    label: team.status!.replaceAll('_', ' ').toUpperCase(),
                    color: team.status == 'checked_in'
                        ? AppColors.success
                        : AppColors.upcomingStatus,
                  )
                : null,
            children: team.players.isEmpty
                ? [
                    const Text(
                      'Roster not published yet.',
                      style: AppTextStyles.bodySmall,
                    ),
                  ]
                : [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: team.players
                          .map(
                            (pl) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Text(
                                pl.role != null
                                    ? '${pl.name} • ${pl.role!.toUpperCase()}'
                                    : pl.name,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textPrimary,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
          ),
        );
      },
    );
  }

  Widget _buildStandingsTab(PlayerTournamentFullDetail d) {
    final scopes = <({String key, String label, List<PlayerTournamentStandingRow> rows})>[
      if (d.tournamentStandings.isNotEmpty)
        (key: 'tournament', label: 'Overall', rows: d.tournamentStandings),
      for (final stage in d.stages) ...[
        if ((d.stageStandings['${stage.id}'] ?? const []).isNotEmpty)
          (
            key: 'stage:${stage.id}',
            label: stage.name,
            rows: d.stageStandings['${stage.id}']!,
          ),
        for (final round in stage.rounds) ...[
          if ((d.roundStandings['${round.id}'] ?? const []).isNotEmpty)
            (
              key: 'round:${round.id}',
              label: '${stage.name} · ${round.displayName}',
              rows: d.roundStandings['${round.id}']!,
            ),
          for (final group in round.groups) ...[
            if ((d.groupStandings['${group.id}'] ?? const []).isNotEmpty)
              (
                key: 'group:${group.id}',
                label: '${round.displayName} · ${group.name}',
                rows: d.groupStandings['${group.id}']!,
              ),
            for (final m in group.matches)
              if ((d.matchStandings['${m.id}'] ?? const []).isNotEmpty)
                (
                  key: 'match:${m.id}',
                  label: '${group.name} · ${m.displayName}',
                  rows: d.matchStandings['${m.id}']!,
                ),
          ],
        ],
      ],
    ];

    if (scopes.isEmpty) {
      return const _EmptyTabState(
        icon: Icons.emoji_events_outlined,
        title: 'Standings not available yet',
        subtitle: 'Leaderboard updates live once match results are published.',
      );
    }

    final active = scopes.firstWhere(
      (s) => s.key == _selectedStandingScope,
      orElse: () => scopes.first,
    );
    final rows = active.rows;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (scopes.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: scopes.map((s) {
                final sel = s.key == active.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(
                      s.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                    selected: sel,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.cardBackground,
                    side: BorderSide(
                      color: sel ? AppColors.primary : AppColors.cardBorder,
                    ),
                    onSelected: (_) =>
                        setState(() => _selectedStandingScope = s.key),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                color: AppColors.surface,
                child: const Row(
                  children: [
                    SizedBox(width: 30, child: Text('#', style: _lbHead)),
                    Expanded(child: Text('TEAM', style: _lbHead)),
                    SizedBox(width: 28, child: Text('M', style: _lbHead, textAlign: TextAlign.center)),
                    SizedBox(width: 28, child: Text('W', style: _lbHead, textAlign: TextAlign.center)),
                    SizedBox(width: 34, child: Text('K', style: _lbHead, textAlign: TextAlign.center)),
                    SizedBox(width: 42, child: Text('PTS', style: _lbHead, textAlign: TextAlign.right)),
                  ],
                ),
              ),
              ...rows.asMap().entries.map((entry) {
                final i = entry.key;
                final r = entry.value;
                final isMyTeam =
                    d.myTeam != null && r.teamId == d.myTeam!.teamId;
                final isLast = i == rows.length - 1;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isMyTeam
                        ? AppColors.primary.withValues(alpha: 0.14)
                        : AppColors.cardBackground,
                    border: isLast
                        ? null
                        : const Border(
                            bottom: BorderSide(color: AppColors.divider),
                          ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${r.rank}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: r.rank <= 3
                                ? AppColors.warning
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    r.teamName,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isMyTeam) ...[
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'YOU',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Text(
                              'POS ${r.placementPoints} • KP ${r.killPoints}',
                              style:
                                  AppTextStyles.bodySmall.copyWith(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${r.matches}',
                          style: AppTextStyles.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${r.wins}',
                          style: AppTextStyles.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text(
                          '${r.kills}',
                          style: AppTextStyles.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '${r.points}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPollsTab(PlayerTournamentFullDetail d) {
    if (d.polls.isEmpty) {
      return const _EmptyTabState(
        icon: Icons.poll_outlined,
        title: 'No polls posted yet',
        subtitle: 'Community & participant polls will show up here.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: d.polls.length,
      itemBuilder: (_, idx) {
        final poll = d.polls[idx];
        final isVoting = _votingPollIds.contains(poll.id);
        final selected = _selectedPollOptions[poll.id] ?? <int>{};

        return Container(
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
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (poll.scopeLabel != null)
                    _Pill(label: poll.scopeLabel!, color: AppColors.primary),
                  _Pill(
                    label: poll.isOpen ? 'OPEN' : 'CLOSED',
                    color: poll.isOpen ? AppColors.success : AppColors.textSecondary,
                  ),
                  Text(
                    poll.totalVotes == 0
                        ? 'No votes yet'
                        : '${poll.totalVotes} ${poll.totalVotes == 1 ? 'vote' : 'votes'}',
                    style: AppTextStyles.bodySmall,
                  ),
                  if (poll.allowMultiple && poll.canVote)
                    Text(
                      poll.maxSelections != null
                          ? '• Pick up to ${poll.maxSelections}'
                          : '• Multi-select',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(poll.title, style: AppTextStyles.titleMedium),
              if (poll.description != null && poll.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(poll.description!, style: AppTextStyles.bodySmall),
              ],
              const SizedBox(height: AppSpacing.sm + 2),
              ...poll.options.map((opt) {
                final voted = poll.userVotedOptionIds.contains(opt.id);
                final picked = selected.contains(opt.id);
                final frac = (opt.percentage / 100.0).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: !poll.canVote || isVoting
                        ? null
                        : () {
                            setState(() {
                              final current = _selectedPollOptions.putIfAbsent(
                                poll.id,
                                () => <int>{},
                              );
                              if (poll.allowMultiple) {
                                if (!current.remove(opt.id)) {
                                  if (poll.maxSelections == null ||
                                      current.length < poll.maxSelections!) {
                                    current.add(opt.id);
                                  }
                                }
                              } else {
                                current
                                  ..clear()
                                  ..add(opt.id);
                              }
                            });
                          },
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: voted || picked
                              ? AppColors.primary
                              : AppColors.cardBorder,
                          width: voted || picked ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opt.teamTag != null
                                      ? '${opt.label} (${opt.teamTag})'
                                      : opt.label,
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (voted)
                                const Padding(
                                  padding: EdgeInsets.only(right: 6),
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                ),
                              Text(
                                '${opt.percentage.toStringAsFixed(0)}%',
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: frac,
                              minHeight: 5,
                              backgroundColor: AppColors.cardBorder.withValues(alpha: 0.6),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                voted ? AppColors.success : AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              if (poll.canVote) ...[
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: ElevatedButton(
                    onPressed:
                        isVoting || selected.isEmpty ? null : () => _votePoll(poll),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                    ),
                    child: isVoting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Submit Vote',
                            style: AppTextStyles.labelLarge,
                          ),
                  ),
                ),
              ] else if (poll.cannotVoteReason != null) ...[
                const SizedBox(height: 4),
                Text(
                  poll.cannotVoteReason!,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _fmtShort(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }
}

const TextStyle _lbHead = TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w800,
  color: AppColors.textSecondary,
);

class _StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  _StickyTabBarDelegate(this.tabBar);
  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.surface,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyTabBarDelegate oldDelegate) =>
      oldDelegate.tabBar != tabBar;
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _InlineMeta extends StatelessWidget {
  const _InlineMeta({
    required this.icon,
    required this.text,
    this.color,
  });

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: c),
        const SizedBox(width: 4),
        Text(
          text,
          style: AppTextStyles.bodySmall.copyWith(
            fontSize: 11,
            color: AppColors.textPrimary.withValues(alpha: 0.9),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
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
              Icon(icon, size: 17, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(title, style: AppTextStyles.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

class _EmptyTabState extends StatelessWidget {
  const _EmptyTabState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        const SizedBox(height: AppSpacing.xl),
        Icon(icon, size: 48, color: AppColors.textSecondary),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          style: AppTextStyles.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: AppTextStyles.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
