import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../../domain/entities/team_entity.dart';
import '../../domain/entities/tournament_entity.dart';
import '../controller/team_controller.dart';

class EditTeamPage extends ConsumerStatefulWidget {
  const EditTeamPage({
    super.key,
    required this.tournament,
    required this.team,
  });

  final TournamentEntity tournament;
  final TeamEntity team;

  @override
  ConsumerState<EditTeamPage> createState() => _EditTeamPageState();
}

class _EditTeamPageState extends ConsumerState<EditTeamPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTeam());
  }

  Future<void> _loadTeam() async {
    final team = await ref
        .read(teamControllerProvider(widget.tournament.id).notifier)
        .fetchTeam(widget.team.id);
    if (!mounted) return;
    _nameCtrl.text = (team ?? widget.team).name;
    setState(() => _prefilled = true);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final notifier =
        ref.read(teamControllerProvider(widget.tournament.id).notifier);
    notifier.resetUpdateTeamStatus();

    final success = await notifier.updateTeam(
      teamId: widget.team.id,
      name: _nameCtrl.text.trim(),
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Team updated successfully.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(teamControllerProvider(widget.tournament.id));
    final isLoading = state.updateTeamStatus == TeamActionStatus.loading;
    final fieldErrors = state.fieldErrors;

    ref.listen(teamControllerProvider(widget.tournament.id), (_, next) {
      if (next.updateTeamStatus == TeamActionStatus.error &&
          next.fieldErrors.isEmpty &&
          next.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage!),
            backgroundColor: AppColors.error,
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Edit Team', style: AppTextStyles.titleMedium),
            Text(widget.tournament.name, style: AppTextStyles.bodySmall),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: !_prefilled
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : ResponsivePageBody(
                maxWidth: 680,
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(
                    PortalBreakpoints.horizontalPadding(context),
                  ),
                  child: Form(
                    key: _formKey,
                    child: PortalCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Team Name', style: AppTextStyles.bodyMedium),
                          const SizedBox(height: AppSpacing.xs),
                          TextFormField(
                            controller: _nameCtrl,
                            style: const TextStyle(color: AppColors.textPrimary),
                            decoration: _inputDecoration('e.g. Team Alpha').copyWith(
                              errorText: fieldErrors['name'],
                            ),
                            validator: (v) => Validators.required(v),
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          FilledButton(
                            onPressed: isLoading ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.textPrimary,
                              disabledBackgroundColor:
                                  AppColors.primary.withValues(alpha: 0.5),
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.md,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                            ),
                            child: isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.textPrimary,
                                    ),
                                  )
                                : const Text(
                                    'Save Changes',
                                    style: AppTextStyles.labelLarge,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.bodyMedium,
        filled: true,
        fillColor: AppColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(
              color: AppColors.inputBorderFocused, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.error, width: 1.5),
        ),
      );
}
