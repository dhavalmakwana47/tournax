import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/portal_ui.dart';

class OrganizerSubscriptionPage extends ConsumerStatefulWidget {
  const OrganizerSubscriptionPage({super.key});

  @override
  ConsumerState<OrganizerSubscriptionPage> createState() =>
      _OrganizerSubscriptionPageState();
}

class _OrganizerSubscriptionPageState
    extends ConsumerState<OrganizerSubscriptionPage> {
  bool _loading = true;
  bool _openingWeb = false;
  bool _cancelling = false;
  String? _error;
  Map<String, dynamic>? _current;
  List<Map<String, dynamic>> _plans = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final results = await Future.wait([
        api.get(ApiConstants.organizerSubscriptionCurrent),
        api.get(ApiConstants.organizerSubscriptionPlans),
      ]);
      final currentData = results[0]['data'];
      final plansData = results[1]['data'];
      if (!mounted) return;
      setState(() {
        _current = currentData is Map
            ? Map<String, dynamic>.from(currentData)
            : null;
        _plans = plansData is List
            ? plansData
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : const [];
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
        _error = 'Could not load subscription plans.';
      });
    }
  }

  Future<void> _manageOnWeb() async {
    if (_openingWeb) return;
    setState(() => _openingWeb = true);
    try {
      final res =
          await ref.read(apiClientProvider).post(ApiConstants.webHandoff);
      final url = (res['data'] is Map) ? res['data']['url']?.toString() : null;
      if (url == null || url.isEmpty) {
        if (mounted) {
          showPortalSnackBar(
            context,
            'Could not open billing page.',
            isError: true,
          );
        }
        return;
      }
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        showPortalSnackBar(
          context,
          'Could not open browser.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _openingWeb = false);
    }
  }

  Future<void> _cancelSubscription() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Subscription?'),
        content: const Text(
          'Your active subscription will be cancelled and your account will move back to the Free plan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Plan'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Cancel Plan'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      final res = await ref
          .read(apiClientProvider)
          .post(ApiConstants.organizerSubscriptionCancel);
      if (!mounted) return;
      showPortalSnackBar(
        context,
        (res['message'] ?? 'Subscription cancelled.').toString(),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showPortalSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showPortalSnackBar(
        context,
        'Could not cancel subscription.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  String _str(dynamic v, [String fb = '']) =>
      v == null ? fb : v.toString().trim();

  @override
  Widget build(BuildContext context) {
    final hPad = PortalBreakpoints.horizontalPadding(context);
    final currentPlan = _current?['plan'] is Map
        ? Map<String, dynamic>.from(_current!['plan'] as Map)
        : null;
    final currentPlanId = currentPlan?['id'] ?? _current?['plan_id'];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Plan & Subscription'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _error != null
                ? PortalStateView.error(message: _error!, onRetry: _load)
                : RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.primary,
                    child: ResponsivePageBody(
                      maxWidth: 880,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.all(hPad),
                        children: [
                          PortalCard(
                            borderColor: AppColors.primary.withValues(alpha: 0.4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.sm + 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.workspace_premium_rounded,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _str(
                                              currentPlan?['name'] ??
                                                  _current?['plan_name'],
                                              'Free Plan',
                                            ),
                                            style: AppTextStyles.titleMedium,
                                          ),
                                          Text(
                                            _current != null
                                                ? 'Status: ${_str(_current!['status'], 'active').toUpperCase()}${_str(_current!['end_date'] ?? _current!['ends_at']).isNotEmpty ? ' • Ends ${_str(_current!['end_date'] ?? _current!['ends_at']).split('T').first}' : ''}'
                                                : 'Basic organizer access',
                                            style: AppTextStyles.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    PortalStatusBadge(
                                      label: _current != null
                                          ? _str(_current!['status'], 'ACTIVE')
                                              .toUpperCase()
                                          : 'FREE',
                                      color: _current != null
                                          ? AppColors.success
                                          : AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                SizedBox(
                                  width: double.infinity,
                                  height: 42,
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        _openingWeb ? null : _manageOnWeb,
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    icon: _openingWeb
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: AppColors.primary,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.open_in_new_rounded,
                                            size: 16,
                                            color: AppColors.primary,
                                          ),
                                    label: const Text(
                                      'Upgrade or Manage Billing on Web',
                                      style:
                                          TextStyle(color: AppColors.primary),
                                    ),
                                  ),
                                ),
                                if (_current != null) ...[
                                  const SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: _cancelling
                                          ? null
                                          : _cancelSubscription,
                                      icon: _cancelling
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: AppColors.error,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.cancel_outlined,
                                              size: 16,
                                              color: AppColors.error,
                                            ),
                                      label: const Text(
                                        'Cancel Subscription',
                                        style: TextStyle(
                                          color: AppColors.error,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const PortalSectionHeader(
                            title: 'Available Plans',
                            icon: Icons.layers_outlined,
                          ),
                          if (_plans.isEmpty)
                            const PortalStateView(
                              compact: true,
                              icon: Icons.credit_card_off_outlined,
                              title: 'No plans available right now',
                              message:
                                  'Check back soon or manage billing on tournax.in.',
                            )
                          else
                            ..._plans.map((p) {
                              final isCurrent = currentPlanId != null &&
                                  p['id'] == currentPlanId;
                              final price =
                                  p['price'] ?? p['monthly_price'] ?? 0;
                              final currency = _str(p['currency'], '₹');
                              final interval = _str(
                                p['billing_cycle'] ?? p['interval'],
                                'month',
                              );
                              final features = (p['features'] is List)
                                  ? (p['features'] as List)
                                  : const [];

                              return PortalCard(
                                margin: const EdgeInsets.only(
                                  bottom: AppSpacing.sm + 4,
                                ),
                                borderColor: isCurrent
                                    ? AppColors.success.withValues(alpha: 0.5)
                                    : AppColors.cardBorder,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _str(p['name'], 'Plan'),
                                            style: AppTextStyles.titleMedium,
                                          ),
                                        ),
                                        if (isCurrent)
                                          const PortalStatusBadge(
                                            label: 'CURRENT',
                                            color: AppColors.success,
                                          )
                                        else
                                          Text(
                                            '$currency$price/$interval',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (_str(p['description']).isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        _str(p['description']),
                                        style: AppTextStyles.bodySmall,
                                      ),
                                    ],
                                    if (p['max_tournaments'] != null ||
                                        p['max_teams'] != null) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          if (p['max_tournaments'] != null)
                                            PortalStatusBadge(
                                              label:
                                                  '${p['max_tournaments']} Tournaments',
                                              color: AppColors.upcomingStatus,
                                            ),
                                          if (p['max_teams'] != null)
                                            PortalStatusBadge(
                                              label:
                                                  '${p['max_teams']} Teams',
                                              color: AppColors.primary,
                                            ),
                                        ],
                                      ),
                                    ],
                                    if (features.isNotEmpty) ...[
                                      const Divider(
                                        color: AppColors.divider,
                                        height: 20,
                                      ),
                                      ...features.map((f) {
                                        final label = f is Map
                                            ? _str(
                                                f['label'] ??
                                                    f['name'] ??
                                                    f['key'],
                                              )
                                            : f.toString();
                                        final value = f is Map
                                            ? _str(f['value'])
                                            : '';
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 5,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.check_circle_rounded,
                                                size: 15,
                                                color: AppColors.success,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  value.isNotEmpty
                                                      ? '$label: $value'
                                                      : label,
                                                  style: AppTextStyles.bodySmall
                                                      .copyWith(
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ],
                                    if (!isCurrent) ...[
                                      const SizedBox(height: AppSpacing.sm),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 40,
                                        child: ElevatedButton(
                                          onPressed: _openingWeb
                                              ? null
                                              : _manageOnWeb,
                                          child: const Text(
                                            'Choose Plan on Web',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}
