import '../../domain/entities/player_match_entity.dart';

abstract final class PlayerMatchModel {
  static int _toInt(dynamic val, [int fallback = 0]) {
    if (val == null) return fallback;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim()) ?? fallback;
    return fallback;
  }

  static int? _toIntOrNull(dynamic val) {
    if (val == null) return null;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val.trim());
    return null;
  }

  static bool _toBool(dynamic val) {
    if (val is bool) return val;
    if (val is num) return val != 0;
    if (val is String) {
      final s = val.trim().toLowerCase();
      return s == 'true' || s == '1';
    }
    return false;
  }

  static String? _toStringOrNull(dynamic val) {
    if (val == null) return null;
    final s = val.toString().trim();
    return s.isEmpty ? null : s;
  }

  static Map<String, dynamic>? _asMap(dynamic val) =>
      val is Map<String, dynamic>
          ? val
          : (val is Map ? Map<String, dynamic>.from(val) : null);

  static List<Map<String, dynamic>> _asMapList(dynamic val) {
    if (val is! List) return const [];
    return val.map(_asMap).whereType<Map<String, dynamic>>().toList();
  }

  static MatchCenterPageEntity parsePage(Map<String, dynamic> data) {
    final summary = _asMap(data['summary']) ?? const <String, dynamic>{};
    final pagination = _asMap(data['pagination']) ?? const <String, dynamic>{};

    return MatchCenterPageEntity(
      summary: MatchCenterSummaryEntity(
        liveCount: _toInt(summary['live_count']),
        upcomingCount: _toInt(summary['upcoming_count']),
        completedCount: _toInt(summary['completed_count']),
        totalCount: _toInt(summary['total_count']),
      ),
      matches: _asMapList(data['matches']).map(parseMatch).toList(),
      currentPage: _toInt(pagination['current_page'], 1),
      lastPage: _toInt(pagination['last_page'], 1),
      total: _toInt(pagination['total']),
    );
  }

  static PlayerMatchEntity parseMatch(Map<String, dynamic> json) {
    final hierarchy = _asMap(json['hierarchy']);
    final team = _asMap(json['team']);
    final tournament = _asMap(json['tournament']);
    final room = _asMap(json['room_access']) ?? const <String, dynamic>{};
    final standing = _asMap(json['group_standing']);
    final scorecard = _asMap(json['scorecard']);
    final proof = _asMap(json['proof_submission']) ?? const <String, dynamic>{};

    return PlayerMatchEntity(
      id: _toInt(json['id']),
      name: _toStringOrNull(json['name']),
      matchNumber: _toIntOrNull(json['match_number']),
      map: _toStringOrNull(json['map']),
      status: _toStringOrNull(json['status']),
      isLive: _toBool(json['is_live']),
      isCompleted: _toBool(json['is_completed']),
      scheduledLabel: _toStringOrNull(json['scheduled_label']),
      relativeTime: _toStringOrNull(json['relative_time']),
      teamsCount: _toInt(json['teams_count']),
      stageName: _toStringOrNull(hierarchy?['stage']),
      roundName: _toStringOrNull(hierarchy?['round']),
      groupName: _toStringOrNull(hierarchy?['group']),
      teamId: _toIntOrNull(team?['id']),
      teamName: _toStringOrNull(team?['name']),
      teamShortName: _toStringOrNull(team?['short_name']),
      assignedSlot: _toStringOrNull(team?['slot']),
      assignedLane: _toStringOrNull(team?['lane']),
      tournamentId: _toIntOrNull(tournament?['id']),
      tournamentName: _toStringOrNull(tournament?['name']),
      tournamentGame: _toStringOrNull(tournament?['game']),
      tournamentMode: _toStringOrNull(tournament?['mode']),
      roomAccess: MatchRoomAccessEntity(
        checkInRequired: _toBool(room['check_in_required']),
        entryStatus: _toStringOrNull(room['entry_status']),
        isCheckedIn: _toBool(room['is_checked_in']),
        canCheckIn: _toBool(room['can_check_in']),
        roomPublished: _toBool(room['room_published']),
        canViewRoom: _toBool(room['can_view_room']),
        roomId: _toStringOrNull(room['room_id']),
        roomPassword: _toStringOrNull(room['room_password']),
        roomPublishedAt: _toStringOrNull(room['room_published_at']),
      ),
      groupStanding: standing != null
          ? MatchStandingEntity(
              rank: _toInt(standing['rank']),
              points: _toInt(standing['points']),
              kills: _toInt(standing['kills']),
              wins: _toInt(standing['wins']),
              matches: _toInt(standing['matches']),
            )
          : null,
      scorecard: scorecard != null
          ? MatchScorecardEntity(
              hasSummary: _toBool(scorecard['has_summary']),
              placement: _toIntOrNull(scorecard['placement']),
              kills: _toInt(scorecard['kills']),
              placementPoints: _toInt(scorecard['placement_points']),
              killPoints: _toInt(scorecard['kill_points']),
              bonusPoints: _toInt(scorecard['bonus_points']),
              penaltyPoints: _toInt(scorecard['penalty_points']),
              totalPoints: _toInt(scorecard['total_points']),
              players: _asMapList(scorecard['players'])
                  .map(
                    (p) => MatchScorecardPlayerEntity(
                      id: _toIntOrNull(p['id']),
                      name: _toStringOrNull(p['name']),
                      gameUid: _toStringOrNull(p['game_uid']),
                      role: _toStringOrNull(p['role']),
                      isCurrentUser: _toBool(p['is_current_user']),
                      kills: _toInt(p['kills']),
                      assists: _toInt(p['assists']),
                      damage: _toInt(p['damage']),
                      headshots: _toInt(p['headshots']),
                      revives: _toInt(p['revives']),
                    ),
                  )
                  .toList(),
            )
          : null,
      proofInfo: MatchProofInfoEntity(
        canSubmit: _toBool(proof['can_submit']),
        lockReason: _toStringOrNull(proof['lock_reason']),
        hasPendingDispute: _toBool(proof['has_pending_dispute']),
        maxImages: _toInt(proof['max_images'], 4),
        maxImageKb: _toInt(proof['max_image_kb'], 500),
        submissions: _asMapList(proof['submissions'])
            .map(
              (s) => MatchProofSubmissionItemEntity(
                id: _toIntOrNull(s['id']),
                type: _toStringOrNull(s['type']),
                status: _toStringOrNull(s['status']),
                claimedRank: _toIntOrNull(s['claimed_rank']),
                claimedKills: _toIntOrNull(s['claimed_kills']),
                reason: _toStringOrNull(s['reason']),
                organizerNote: _toStringOrNull(s['organizer_note']),
                submitterName: _toStringOrNull(s['submitter_name']),
                reviewerName: _toStringOrNull(s['reviewer_name']),
                createdAt: _toStringOrNull(s['created_at']),
                reviewedAt: _toStringOrNull(s['reviewed_at']),
                imageUrls: _asMapList(s['images'])
                    .map((img) => _toStringOrNull(img['url']))
                    .whereType<String>()
                    .toList(),
              ),
            )
            .toList(),
      ),
    );
  }
}
