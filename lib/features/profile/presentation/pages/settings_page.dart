import 'dart:async';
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
import '../controller/profile_controller.dart';
import '../widgets/delete_account_dialogs.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(profileControllerProvider.notifier).fetch(),
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await _showLogoutDialog();
    if (!confirmed || !mounted) return;
    try {
      await ref.read(logoutUseCaseProvider).call();
    } catch (e) {
      appLogger.e('Logout error', error: e);
    } finally {
      resetUserStateFromWidget(ref);
      authNotifier.setToken(null);
    }
  }

  Future<void> _handleDeleteAccount() async {
    final profile = ref.read(profileControllerProvider).profile;
    final userEmail = profile?.email ?? '';
    await showDeleteAccountFlow(context, ref, userEmail);
  }

  Future<void> _showLanguageSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Language', style: AppTextStyles.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: const ListTile(
                  leading: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primary,
                  ),
                  title: Text('English', style: AppTextStyles.titleMedium),
                  subtitle: Text(
                    'Default app language',
                    style: AppTextStyles.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              const Text(
                'Additional languages are coming soon.',
                style: AppTextStyles.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _showLogoutDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => _LogoutDialog(
            onConfirm: () => Navigator.of(ctx).pop(true),
            onCancel: () => Navigator.of(ctx).pop(false),
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(
      profileControllerProvider.select((s) => s.profile),
    );
    final hPad = PortalBreakpoints.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        top: false,
        child: ResponsivePageBody(
          maxWidth: 720,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              hPad,
              AppSpacing.md,
              hPad,
              AppSpacing.xxl,
            ),
            children: [
              _ProfileCard(profile: profile),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel(label: 'ACCOUNT'),
              const SizedBox(height: AppSpacing.sm),
              _SettingsGroup(
                children: [
                  _SettingsTile(
                    icon: Icons.account_circle_outlined,
                    iconColor: AppColors.primary,
                    label: 'My Profile',
                    subtitle: 'View and edit your profile',
                    onTap: profile != null
                        ? () => context.pushNamed(
                              AppRoutes.editProfile,
                              extra: profile,
                            )
                        : () {},
                  ),
                  const _GroupDivider(),
                  _SettingsTile(
                    icon: Icons.lock_outline_rounded,
                    iconColor: AppColors.draftStatus,
                    label: 'Change Password',
                    subtitle: 'Update your account password',
                    onTap: () => context.pushNamed(AppRoutes.changePassword),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel(label: 'PREFERENCES'),
              const SizedBox(height: AppSpacing.sm),
              _SettingsGroup(
                children: [
                  _SettingsTile(
                    icon: Icons.notifications_outlined,
                    iconColor: AppColors.warning,
                    label: 'Notifications',
                    subtitle: 'Manage push notifications',
                    onTap: () {},
                  ),
                  const _GroupDivider(),
                  _SettingsTile(
                    icon: Icons.language_rounded,
                    iconColor: AppColors.success,
                    label: 'Language',
                    subtitle: 'English',
                    onTap: _showLanguageSheet,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel(label: 'SUPPORT'),
              const SizedBox(height: AppSpacing.sm),
              _SettingsGroup(
                children: [
                  _SettingsTile(
                    icon: Icons.help_outline_rounded,
                    iconColor: AppColors.info,
                    label: 'Help & Support',
                    subtitle: 'FAQs and contact us',
                    onTap: () => context.pushNamed(AppRoutes.helpSupport),
                  ),
                  const _GroupDivider(),
                  _SettingsTile(
                    icon: Icons.info_outline_rounded,
                    iconColor: AppColors.textSecondary,
                    label: 'About TournaX',
                    subtitle: 'Version 1.0.0',
                    onTap: () => context.pushNamed(AppRoutes.aboutTournax),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const _SectionLabel(label: 'DANGER ZONE'),
              const SizedBox(height: AppSpacing.sm),
              _SettingsGroup(
                children: [
                  _SettingsTile(
                    icon: Icons.delete_forever_rounded,
                    iconColor: AppColors.error,
                    label: 'Delete My Account',
                    subtitle: 'Permanently remove your account and data',
                    onTap: _handleDeleteAccount,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _LogoutButton(onTap: _handleLogout),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});

  final dynamic profile;

  @override
  Widget build(BuildContext context) {
    final name = (profile?.name as String?)?.trim() ?? '';
    return PortalCard(
      onTap: profile != null
          ? () => context.pushNamed(AppRoutes.editProfile, extra: profile)
          : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.16),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isNotEmpty ? name : 'Player',
                  style: AppTextStyles.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  (profile?.email as String?) ?? '',
                  style: AppTextStyles.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
                if (profile?.role != null) ...[
                  const SizedBox(height: 6),
                  PortalStatusBadge(
                    label: (profile!.role as String).toUpperCase(),
                    color: AppColors.primary,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Icon(
            Icons.edit_outlined,
            color: AppColors.primary,
            size: 18,
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.textMuted,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(children: children),
    );
  }
}

class _GroupDivider extends StatelessWidget {
  const _GroupDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(left: 60),
      child: Divider(color: AppColors.divider, height: 1),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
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
          color: iconColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(
        label,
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

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PortalCard(
      onTap: onTap,
      backgroundColor: AppColors.error.withValues(alpha: 0.08),
      borderColor: AppColors.error.withValues(alpha: 0.3),
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.logout_rounded, color: AppColors.error, size: 19),
          SizedBox(width: AppSpacing.sm),
          Text(
            'Sign Out',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog({required this.onConfirm, required this.onCancel});

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.logout_rounded, color: AppColors.error, size: 20),
          SizedBox(width: 8),
          Text('Sign Out?'),
        ],
      ),
      content: const Text(
        'You will be logged out of your TournaX account. You can sign back in anytime.',
      ),
      actions: [
        TextButton(
          onPressed: onCancel,
          child: const Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: onConfirm,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          child: const Text('Sign Out'),
        ),
      ],
    );
  }
}
