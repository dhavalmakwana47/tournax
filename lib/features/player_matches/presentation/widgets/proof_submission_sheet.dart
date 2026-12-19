import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/player_match_entity.dart';
import '../controller/player_match_controller.dart';

Future<bool?> showProofSubmissionSheet(
  BuildContext context, {
  required PlayerMatchEntity match,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.cardBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => _ProofSubmissionBody(match: match),
  );
}

class _ProofSubmissionBody extends ConsumerStatefulWidget {
  const _ProofSubmissionBody({required this.match});

  final PlayerMatchEntity match;

  @override
  ConsumerState<_ProofSubmissionBody> createState() =>
      _ProofSubmissionBodyState();
}

class _ProofSubmissionBodyState extends ConsumerState<_ProofSubmissionBody> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _rankCtrl = TextEditingController();
  final _killsCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final List<XFile> _images = [];
  String _type = 'proof';

  int get _maxImages => widget.match.proofInfo.maxImages;
  int get _maxImageKb => widget.match.proofInfo.maxImageKb;

  @override
  void dispose() {
    _rankCtrl.dispose();
    _killsCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = true}) {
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

  Future<void> _pickImages() async {
    final remaining = _maxImages - _images.length;
    if (remaining <= 0) {
      _showSnack('Maximum $_maxImages screenshots allowed.');
      return;
    }

    try {
      final picked = await _picker.pickMultiImage(
        imageQuality: 70,
        maxWidth: 1600,
      );
      if (picked.isEmpty || !mounted) return;

      final accepted = <XFile>[];
      int skippedOversize = 0;

      for (final file in picked.take(remaining)) {
        final bytes = await File(file.path).length();
        if (bytes > _maxImageKb * 1024) {
          skippedOversize++;
          continue;
        }
        accepted.add(file);
      }

      if (mounted) {
        setState(() => _images.addAll(accepted));
        if (skippedOversize > 0) {
          _showSnack(
            '$skippedOversize image(s) exceeded ${_maxImageKb}KB and were skipped.',
          );
        }
      }
    } catch (_) {
      if (mounted) _showSnack('Unable to pick images.');
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_images.isEmpty) {
      _showSnack('Please attach at least 1 scoreboard screenshot.');
      return;
    }
    final teamId = widget.match.teamId;
    if (teamId == null) {
      _showSnack('Team information is missing for this match.');
      return;
    }

    final (ok, msg) = await ref
        .read(playerMatchControllerProvider.notifier)
        .submitProof(
          matchId: widget.match.id,
          teamId: teamId,
          type: _type,
          claimedRank: int.tryParse(_rankCtrl.text.trim()),
          claimedKills: int.tryParse(_killsCtrl.text.trim()),
          reason: _reasonCtrl.text.trim(),
          imagePaths: _images.map((e) => e.path).toList(),
        );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      _showSnack(msg, isError: false);
    } else {
      _showSnack(msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMutating = ref.watch(
      playerMatchControllerProvider.select((s) => s.isMutating),
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad =
        (bottomInset > bottomSafe ? bottomInset : bottomSafe) + AppSpacing.lg;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          bottomPad,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Submit Proof / Dispute',
                style: AppTextStyles.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Upload up to $_maxImages screenshots (JPG/PNG/WEBP, max ${_maxImageKb}KB each).',
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _TypeChip(
                      label: 'Result Proof',
                      isSelected: _type == 'proof',
                      onTap: isMutating
                          ? null
                          : () => setState(() => _type = 'proof'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _TypeChip(
                      label: 'Score Dispute',
                      isSelected: _type == 'dispute',
                      onTap: isMutating
                          ? null
                          : () => setState(() => _type = 'dispute'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rankCtrl,
                      keyboardType: TextInputType.number,
                      enabled: !isMutating,
                      style: AppTextStyles.titleMedium,
                      decoration: const InputDecoration(
                        labelText: 'Claimed Rank',
                        hintText: '1–100',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _killsCtrl,
                      keyboardType: TextInputType.number,
                      enabled: !isMutating,
                      style: AppTextStyles.titleMedium,
                      decoration: const InputDecoration(
                        labelText: 'Claimed Kills',
                        hintText: '0–200',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _reasonCtrl,
                maxLines: 3,
                maxLength: 1000,
                enabled: !isMutating,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  labelText: _type == 'dispute'
                      ? 'Dispute Reason *'
                      : 'Notes (optional)',
                  hintText: _type == 'dispute'
                      ? 'Explain the score or kill mismatch...'
                      : 'Any extra note for the organizer...',
                ),
                validator: (v) {
                  if (_type == 'dispute' && (v == null || v.trim().isEmpty)) {
                    return 'Please explain the dispute.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: isMutating || _images.length >= _maxImages
                    ? null
                    : _pickImages,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                icon: const Icon(
                  Icons.add_photo_alternate_outlined,
                  color: AppColors.primary,
                ),
                label: Text(
                  'Add Screenshots (${_images.length}/$_maxImages)',
                  style: AppTextStyles.link,
                ),
              ),
              if (_images.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: List.generate(_images.length, (i) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: Image.file(
                            File(_images[i].path),
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: isMutating
                                ? null
                                : () => setState(() => _images.removeAt(i)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.black87,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: isMutating ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                  child: isMutating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.textPrimary,
                          ),
                        )
                      : Text(
                          _type == 'dispute'
                              ? 'Submit Dispute'
                              : 'Upload Proof',
                          style: AppTextStyles.labelLarge,
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.isSelected,
    this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.16)
              : AppColors.inputFill,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.inputBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
