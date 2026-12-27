import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_cached_network_image.dart';
import '../../domain/entities/player_squad_entity.dart';

/// Shared modal bottom sheet for searching actual registered TournaX players
/// via `POST /api/v1/player/players/search` (Player role authorized).
Future<SearchedPlayerEntity?> showRegisteredPlayerSearchSheet(
  BuildContext context, {
  int? gameId,
  String? gameName,
  Set<int> excludeUserIds = const {},
}) {
  return showModalBottomSheet<SearchedPlayerEntity>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _RegisteredPlayerSearchSheet(
      gameId: gameId,
      gameName: gameName,
      excludeUserIds: excludeUserIds,
    ),
  );
}

class _RegisteredPlayerSearchSheet extends ConsumerStatefulWidget {
  const _RegisteredPlayerSearchSheet({
    this.gameId,
    this.gameName,
    this.excludeUserIds = const {},
  });

  final int? gameId;
  final String? gameName;
  final Set<int> excludeUserIds;

  @override
  ConsumerState<_RegisteredPlayerSearchSheet> createState() =>
      _RegisteredPlayerSearchSheetState();
}

class _RegisteredPlayerSearchSheetState
    extends ConsumerState<_RegisteredPlayerSearchSheet> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<SearchedPlayerEntity> _results = const [];
  bool _loading = false;
  bool _hasSearched = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    final q = val.trim();
    if (q.length < 2) {
      setState(() {
        _results = const [];
        _loading = false;
        _hasSearched = false;
        _error = null;
      });
      return;
    }
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(q));
  }

  Future<void> _search(String q) async {
    setState(() {
      _loading = true;
      _error = null;
      _hasSearched = true;
    });
    try {
      final list =
          await ref.read(playerSquadRemoteDatasourceProvider).searchPlayers(q);
      if (!mounted) return;
      setState(() {
        _results = list;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Search failed. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.md;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        bottomPad,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.person_search_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Search Registered Player',
                    style: AppTextStyles.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            Text(
              'Search by name, @username, IGN, or Game UID${widget.gameName != null ? ' • autofills ${widget.gameName} UID' : ''}.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            TextField(
              controller: _ctrl,
              autofocus: true,
              onChanged: _onChanged,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Type at least 2 characters...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                suffixIcon: _loading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    : (_ctrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _ctrl.clear();
                              _onChanged('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null),
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  _error!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else if (!_hasSearched)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  'Find a verified TournaX player to link their account and auto-fill IGN & UID.',
                  style: AppTextStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
              )
            else if (!_loading && _results.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                child: Text(
                  'No registered players found.',
                  style: AppTextStyles.bodySmall,
                  textAlign: TextAlign.center,
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _results.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (_, i) {
                    final player = _results[i];
                    final alreadyAdded =
                        widget.excludeUserIds.contains(player.id);
                    final gp = player.profileForGame(widget.gameId);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      enabled: !alreadyAdded,
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.16),
                        child: player.avatar != null
                            ? ClipOval(
                                child: AppCachedNetworkImage(
                                  imageUrl: player.avatar!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => Text(
                                    player.name.isNotEmpty
                                        ? player.name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              )
                            : Text(
                                player.name.isNotEmpty
                                    ? player.name[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                      title: Text(
                        player.name,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: alreadyAdded
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (player.username.isNotEmpty)
                            Text(
                              '@${player.username}',
                              style: AppTextStyles.bodySmall,
                            ),
                          if (gp != null)
                            Text(
                              [
                                if (gp.inGameName?.isNotEmpty == true)
                                  gp.inGameName!,
                                if (gp.gameUid?.isNotEmpty == true)
                                  'UID ${gp.gameUid}',
                                if (gp.gameName?.isNotEmpty == true)
                                  gp.gameName!,
                              ].join(' • '),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.success,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (player.username.isNotEmpty)
                            IconButton(
                              tooltip: 'View Profile',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => context.pushNamed(
                                AppRoutes.publicPlayerProfile,
                                extra: player.username,
                              ),
                              icon: const Icon(
                                Icons.badge_outlined,
                                color: AppColors.accent,
                                size: 19,
                              ),
                            ),
                          if (alreadyAdded)
                            const Text(
                              'Added',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          else
                            const Icon(
                              Icons.add_circle_outline_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                        ],
                      ),
                      onTap: alreadyAdded
                          ? null
                          : () => Navigator.of(context).pop(player),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
