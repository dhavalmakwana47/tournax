import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/app_state_reset.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/entities/profile_entity.dart';
import '../controller/profile_controller.dart';
import '../widgets/delete_account_dialogs.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(profileControllerProvider.notifier).fetch(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileControllerProvider);

    return switch (state.status) {
      ProfileStatus.initial || ProfileStatus.loading => const _LoadingView(),
      ProfileStatus.error => _ErrorView(
          message: state.errorMessage ?? 'Something went wrong.',
          onRetry: () => ref.read(profileControllerProvider.notifier).fetch(),
        ),
      ProfileStatus.success => state.profile != null
          ? _ProfileContent(profile: state.profile!)
          : const _LoadingView(),
    };
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return PortalStateView.error(
      message: message,
      onRetry: onRetry,
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({required this.profile});

  final ProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    final hPad = PortalBreakpoints.horizontalPadding(context);

    return ResponsivePageBody(
      maxWidth: 720,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(hPad, AppSpacing.md, hPad, AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProfileHeader(profile: profile),
            const SizedBox(height: AppSpacing.lg),
            PortalSectionHeader(
              title: 'Account Details',
              icon: Icons.person_outline_rounded,
              trailing: TextButton.icon(
                onPressed: () => context.pushNamed(
                  AppRoutes.editProfile,
                  extra: profile,
                ),
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: const Text('Edit', style: AppTextStyles.link),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
            _InfoCard(profile: profile),
            const SizedBox(height: AppSpacing.lg),
            const PortalSectionHeader(
              title: 'Settings & Support',
              icon: Icons.tune_rounded,
            ),
            _QuickLinksCard(
              isOrganizer: profile.role.toLowerCase().contains('organizer') ||
                  profile.role.toLowerCase().contains('organiser'),
            ),
            const SizedBox(height: AppSpacing.lg),
            const _LogoutSection(),
            const SizedBox(height: AppSpacing.sm + 4),
            _DeleteAccountSection(email: profile.email),
          ],
        ),
      ),
    );
  }
}

class _QuickLinksCard extends StatelessWidget {
  const _QuickLinksCard({required this.isOrganizer});

  final bool isOrganizer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          if (isOrganizer) ...[
            _QuickLinkTile(
              icon: Icons.business_outlined,
              color: AppColors.primary,
              title: 'Organization Profile',
              subtitle: 'Name, bio, logo & social links',
              onTap: () => context.pushNamed(AppRoutes.organizerOrganization),
            ),
            const Divider(color: AppColors.divider, height: 1),
            _QuickLinkTile(
              icon: Icons.workspace_premium_outlined,
              color: AppColors.warning,
              title: 'My Plan & Billing',
              subtitle: 'View current subscription & plans',
              onTap: () => context.pushNamed(AppRoutes.organizerSubscription),
            ),
            const Divider(color: AppColors.divider, height: 1),
          ],
          _QuickLinkTile(
            icon: Icons.settings_outlined,
            color: AppColors.primary,
            title: 'Settings',
            subtitle: 'Preferences, language & account',
            onTap: () => context.pushNamed(AppRoutes.settings),
          ),
          const Divider(color: AppColors.divider, height: 1),
          _QuickLinkTile(
            icon: Icons.lock_outline_rounded,
            color: AppColors.draftStatus,
            title: 'Change Password',
            subtitle: 'Update your login password',
            onTap: () => context.pushNamed(AppRoutes.changePassword),
          ),
          const Divider(color: AppColors.divider, height: 1),
          _QuickLinkTile(
            icon: Icons.help_outline_rounded,
            color: AppColors.info,
            title: 'Help & Support',
            subtitle: 'FAQs and contact support',
            onTap: () => context.pushNamed(AppRoutes.helpSupport),
          ),
          const Divider(color: AppColors.divider, height: 1),
          _QuickLinkTile(
            icon: Icons.info_outline_rounded,
            color: AppColors.textSecondary,
            title: 'About TournaX',
            subtitle: 'Version 1.0.0 & legal links',
            onTap: () => context.pushNamed(AppRoutes.aboutTournax),
          ),
        ],
      ),
    );
  }
}

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({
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
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 2,
      ),
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        title,
        style: AppTextStyles.titleMedium.copyWith(fontSize: 14.5),
      ),
      subtitle: Text(subtitle, style: AppTextStyles.bodySmall),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary,
        size: 20,
      ),
    );
  }
}

class _DeleteAccountSection extends ConsumerWidget {
  const _DeleteAccountSection({required this.email});

  final String email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Delete My Account',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Permanently remove account & data',
                  style: AppTextStyles.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ElevatedButton(
            onPressed: () => showDeleteAccountFlow(context, ref, email),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm + 2),
              ),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final ProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            child: Text(
              profile.name.isNotEmpty ? profile.name[0].toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(profile.name, style: AppTextStyles.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          if (profile.username != null)
            Text('@${profile.username}', style: AppTextStyles.bodyMedium),
          const SizedBox(height: AppSpacing.sm),
          _RoleBadge(role: profile.role),
          if (profile.username?.isNotEmpty == true &&
              !profile.role.toLowerCase().contains('organizer')) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => context.pushNamed(
                AppRoutes.publicPlayerProfile,
                extra: profile.username!,
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.55),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
              icon: const Icon(
                Icons.badge_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              label: const Text(
                'View My Public Profile',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Text(
        role,
        style: AppTextStyles.bodySmall.copyWith(
          color: AppColors.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.profile});

  final ProfileEntity profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: profile.email,
            trailing: profile.isEmailVerified
                ? const Icon(Icons.verified_rounded, color: AppColors.success, size: 16)
                : const Icon(Icons.cancel_outlined, color: AppColors.error, size: 16),
          ),
          const Divider(color: AppColors.divider, height: 1),
          _InfoRow(
            icon: Icons.security_rounded,
            label: 'Role',
            value: profile.role,
          ),
          if (profile.username != null) ...[
            const Divider(color: AppColors.divider, height: 1),
            _InfoRow(
              icon: Icons.person_outline_rounded,
              label: 'Username',
              value: profile.username!,
            ),
          ],

          if (profile.lastLoginAt != null) ...[
            const Divider(color: AppColors.divider, height: 1),
            _InfoRow(
              icon: Icons.access_time_rounded,
              label: 'Last Login',
              value: _formatDate(profile.lastLoginAt!),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor ?? AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.bodySmall),
                const SizedBox(height: 2),
                Text(value, style: AppTextStyles.titleMedium),
              ],
            ),
          ),
          if (trailing case final t?) t,
        ],
      ),
    );
  }
}

class _LogoutSection extends ConsumerWidget {
  const _LogoutSection();

  Future<void> _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => const _LogoutDialog(),
        ) ??
        false;

    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(logoutUseCaseProvider).call();
    } catch (e) {
      appLogger.e('Logout error', error: e);
    } finally {
      resetUserStateFromWidget(ref);
      authNotifier.setToken(null);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: () => _handleLogout(context, ref),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        splashColor: AppColors.error.withValues(alpha: 0.1),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Sign Out',
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded,
                  color: AppColors.error, size: 30),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text('Sign Out?', style: AppTextStyles.headlineMedium),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'You will be logged out of your TournaX account. You can sign back in anytime.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.divider),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm + 2),
                    ),
                    child: Text(
                      'Cancel',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.full),
                      ),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm + 2),
                    ),
                    child: const Text('Sign Out',
                        style: AppTextStyles.labelLarge),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

