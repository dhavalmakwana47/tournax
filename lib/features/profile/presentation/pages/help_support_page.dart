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
import '../controller/profile_controller.dart';

class HelpSupportPage extends ConsumerStatefulWidget {
  const HelpSupportPage({super.key});

  @override
  ConsumerState<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends ConsumerState<HelpSupportPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();
  bool _submitting = false;

  static const _faqs = [
    (
      'How do I join a tournament or scrim?',
      'Open the Events tab, switch between Tournaments and Scrims, choose an open event/lobby, pick a saved Squad Preset or fill New Squad, review your details, and submit.',
    ),
    (
      'Why should I create a Squad Preset?',
      'Squad Presets let you save your team name, tag, captain info, and roster once so you can review and apply to tournaments and scrims in seconds — and edit before submitting.',
    ),
    (
      'Where do I find Room ID and Password?',
      'For approved tournament matches, open Match Center from your Home dashboard. For approved scrim lobbies, open your Scrim Bookings tab once the organizer publishes credentials.',
    ),
    (
      'How do I link my account with a claim code?',
      'In Squads -> Presets, tap the key icon in the top row, paste the TXC code shared by your captain or organizer, and tap Claim.',
    ),
    (
      'Why is my Game UID rejected?',
      'Game UIDs must contain 2 to 18 numeric digits only (no spaces or letters), and each player inside the same roster must have a unique IGN and Game UID.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileControllerProvider).profile;
    if (profile != null) {
      _nameCtrl.text = profile.name;
      _emailCtrl.text = profile.email;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _subjectCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open link in browser.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);

    try {
      final res = await ref.read(apiClientProvider).post(
        ApiConstants.supportContact,
        data: {
          'name': _nameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'subject': _subjectCtrl.text.trim(),
          'message': _messageCtrl.text.trim(),
        },
      );
      if (!mounted) return;
      _subjectCtrl.clear();
      _messageCtrl.clear();
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (res['message'] ?? 'Message sent successfully.').toString(),
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not send your message. Please try again.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Help & Support'),
        actions: [
          TextButton(
            onPressed: () => _openUrl('https://tournax.in/faq'),
            child: const Text('Web FAQ', style: AppTextStyles.link),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ResponsivePageBody(
          maxWidth: 720,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.all(
              PortalBreakpoints.horizontalPadding(context),
            ),
            children: [
              const PortalSectionHeader(
                title: 'Frequently Asked Questions',
                icon: Icons.quiz_outlined,
              ),
            Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: List.generate(_faqs.length, (i) {
                  final faq = _faqs[i];
                  return Column(
                    children: [
                      ExpansionTile(
                        shape: const Border(),
                        collapsedShape: const Border(),
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          14,
                          0,
                          14,
                          12,
                        ),
                        iconColor: AppColors.primary,
                        collapsedIconColor: AppColors.textSecondary,
                        title: Text(
                          faq.$1,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        children: [
                          Text(
                            faq.$2,
                            style: AppTextStyles.bodySmall.copyWith(
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                      if (i != _faqs.length - 1)
                        const Divider(color: AppColors.divider, height: 1),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const PortalSectionHeader(
              title: 'Contact Support',
              icon: Icons.mail_outline_rounded,
            ),
            const Text(
              'Have an issue with registration, matches, or your account? Send us a message.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            PortalCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  TextFormField(
                    controller: _nameCtrl,
                    enabled: !_submitting,
                    maxLength: 100,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Name *',
                      counterText: '',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter your name.'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextFormField(
                    controller: _emailCtrl,
                    enabled: !_submitting,
                    maxLength: 150,
                    keyboardType: TextInputType.emailAddress,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Email *',
                      counterText: '',
                    ),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty || !s.contains('@') || !s.contains('.')) {
                        return 'Enter a valid email.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextFormField(
                    controller: _subjectCtrl,
                    enabled: !_submitting,
                    maxLength: 200,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Subject *',
                      hintText: 'e.g. Scrim lobby issue',
                      counterText: '',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter a subject.'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  TextFormField(
                    controller: _messageCtrl,
                    enabled: !_submitting,
                    maxLines: 5,
                    maxLength: 5000,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Message *',
                      hintText: 'Describe your issue or question...',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => (v == null || v.trim().length < 5)
                        ? 'Enter a message (min 5 chars).'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _submitting ? null : _submit,
                      icon: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send_rounded,
                              size: 17,
                              color: Colors.white,
                            ),
                      label: Text(_submitting ? 'Sending...' : 'Send Message'),
                    ),
                  ),
                ],
              ),
            ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
        ),
      ),
    );
  }
}
