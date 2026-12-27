import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/app_toast.dart';
import '../../../tournament/domain/entities/tournament_entity.dart';
import '../../../tournament/domain/entities/leaderboard_item_entity.dart';
import '../../domain/models/template_model.dart';
import '../../data/saved_poster_store.dart';
import '../controller/leaderboard_generator_controller.dart';
import '../renderer/template_renderer.dart';

class LeaderboardGeneratorPage extends ConsumerStatefulWidget {
  final TournamentEntity tournament;
  final LeaderboardArgs args;
  final List<LeaderboardItemEntity> items;

  const LeaderboardGeneratorPage({
    super.key,
    required this.tournament,
    required this.args,
    required this.items,
  });

  @override
  ConsumerState<LeaderboardGeneratorPage> createState() => _LeaderboardGeneratorPageState();
}

class _LeaderboardGeneratorPageState extends ConsumerState<LeaderboardGeneratorPage> {
  final GlobalKey _exportBoundaryKey = GlobalKey();
  final TransformationController _transformationController = TransformationController();
  bool _isDownloading = false;
  bool _isSharing = false;
  bool _isEditorExpanded = false;
  bool _isZoomed = false;
  int _activeEditorTab = 0; // 0: Templates, 1: Text & Logos, 2: Standings Data

  @override
  void initState() {
    super.initState();
    _transformationController.addListener(_onTransformationChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(leaderboardGeneratorControllerProvider.notifier).init(
            tournament: widget.tournament,
            args: widget.args,
            initialItems: widget.items,
          );
    });
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransformationChanged);
    _transformationController.dispose();
    super.dispose();
  }

  void _onTransformationChanged() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    final isZoomed = scale > 1.05;
    if (isZoomed != _isZoomed) {
      setState(() {
        _isZoomed = isZoomed;
      });
    }
  }

  void _resetZoom() {
    _transformationController.value = Matrix4.identity();
    if (_isZoomed) {
      setState(() => _isZoomed = false);
    }
  }

  void _zoomIn() {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    if (currentScale < 3.5) {
      final newScale = currentScale * 1.25;
      _transformationController.value = Matrix4.identity()..scale(newScale);
    }
  }

  void _zoomOut() {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    if (currentScale > 0.5) {
      final newScale = currentScale * 0.8;
      _transformationController.value = Matrix4.identity()..scale(newScale);
    }
  }

  Future<void> _handleDownload(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) async {
    if (state.selectedTemplate == null) return;
    if (state.totalPages <= 1) {
      await _downloadGraphic(state.selectedTemplate!);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111622),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.download_rounded, color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Export Options',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            '${widget.items.length} items across ${state.totalPages} leaderboard pages',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.pop(context);
                      _downloadAllPages(state, notifier);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.collections_rounded, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Export All ${state.totalPages} Pages',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Saves all leaderboard pages to your gallery as PNG files',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      Navigator.pop(context);
                      _downloadGraphic(state.selectedTemplate!);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.image_rounded, color: AppColors.textPrimary, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Export Page ${state.currentPageIndex + 1} Only',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Saves visible graphic for items ${(state.currentPageIndex * state.itemsPerPage) + 1}-${((state.currentPageIndex + 1) * state.itemsPerPage).clamp(1, widget.items.length.clamp(1, 999))}',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveToDevicePosters(LeaderboardGeneratorState state) async {
    if (state.selectedTemplate == null) return;
    try {
      final bytes = await _captureCanvasBytes();
      if (bytes == null) throw Exception('Canvas not ready');
      await SavedPosterStore.save(
        pngBytes: bytes,
        title: widget.args.name,
        subtitle: widget.tournament.name,
        category: 'leaderboard',
        templateName: state.selectedTemplate!.name,
      );
      if (!mounted) return;
      AppToast.showSuccess(context, 'Saved! Tap the bookmark icon to view.');
    } catch (e) {
      if (!mounted) return;
      AppToast.showError(context, 'Failed to save poster: $e');
    }
  }

  Future<void> _handleShare(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) async {
    if (state.selectedTemplate == null || _isSharing) return;

    if (state.totalPages <= 1) {
      await _shareGraphic(state.selectedTemplate!);
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF111622),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.share_rounded, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Share Options',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'This leaderboard spans ${state.totalPages} pages',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: const Icon(Icons.collections_rounded, color: AppColors.primary),
                  ),
                  title: Text(
                    'Share All ${state.totalPages} Pages',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Share all leaderboard graphic pages at once',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _shareAllPages(state, notifier);
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: const Icon(Icons.image_outlined, color: Colors.white70),
                  ),
                  title: Text(
                    'Share Page ${state.currentPageIndex + 1} Only',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Share only the active graphic shown on screen',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    await _shareGraphic(state.selectedTemplate!);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _downloadGraphic(TemplateModel template) async {
    setState(() => _isDownloading = true);
    try {
      final imageBytes = await _captureCanvasBytes();
      if (imageBytes == null) {
        throw Exception('Failed to render canvas image boundary.');
      }

      await Gal.putImageBytes(
        imageBytes,
        name: 'Leaderboard_${widget.args.name.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (mounted) {
        AppToast.showSuccess(context, 'Leaderboard graphic saved to Gallery!');
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to save graphic: $e');
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _downloadAllPages(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) async {
    setState(() => _isDownloading = true);
    final initialPage = state.currentPageIndex;

    try {
      int savedCount = 0;
      for (int i = 0; i < state.totalPages; i++) {
        notifier.setPage(i);
        await Future.delayed(const Duration(milliseconds: 300));

        final imageBytes = await _captureCanvasBytes();
        if (imageBytes != null) {
          await Gal.putImageBytes(
            imageBytes,
            name: 'Leaderboard_${widget.args.name.replaceAll(' ', '_')}_P${i + 1}_${DateTime.now().millisecondsSinceEpoch}',
          );
          savedCount++;
        }
      }

      notifier.setPage(initialPage);

      if (mounted) {
        AppToast.showSuccess(context, 'Saved $savedCount leaderboard page graphics to Gallery!');
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Error saving page graphics: $e');
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _shareGraphic(TemplateModel template) async {
    setState(() => _isSharing = true);
    try {
      final imageBytes = await _captureCanvasBytes();
      if (imageBytes == null) {
        throw Exception('Failed to render canvas image for sharing.');
      }

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/Leaderboard_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(imageBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Leaderboard: ${widget.args.name} (${widget.tournament.name})',
      );
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Failed to share graphic: $e');
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _shareAllPages(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) async {
    setState(() => _isSharing = true);
    final initialPage = state.currentPageIndex;

    try {
      final tempDir = await getTemporaryDirectory();
      final List<XFile> shareFiles = [];

      for (int i = 0; i < state.totalPages; i++) {
        notifier.setPage(i);
        await Future.delayed(const Duration(milliseconds: 300));

        final imageBytes = await _captureCanvasBytes();
        if (imageBytes != null) {
          final file = File('${tempDir.path}/Leaderboard_P${i + 1}_${DateTime.now().millisecondsSinceEpoch}.png');
          await file.writeAsBytes(imageBytes);
          shareFiles.add(XFile(file.path));
        }
      }

      notifier.setPage(initialPage);

      if (shareFiles.isNotEmpty) {
        await Share.shareXFiles(
          shareFiles,
          text: 'Leaderboard (${state.totalPages} Pages): ${widget.args.name} (${widget.tournament.name})',
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, 'Error sharing page graphics: $e');
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _showTemplateSelectorModal(
    BuildContext context,
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1420),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final liveState = ref.watch(leaderboardGeneratorControllerProvider);
            final liveNotifier = ref.read(leaderboardGeneratorControllerProvider.notifier);

            return DraggableScrollableSheet(
              initialChildSize: 0.7,
              minChildSize: 0.4,
              maxChildSize: 0.92,
              expand: false,
              builder: (context, scrollController) {
                return NotificationListener<ScrollNotification>(
                  onNotification: (scrollInfo) {
                    if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 200) {
                      liveNotifier.loadMoreTemplates();
                    }
                    return false;
                  },
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFF101522),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 20,
                          offset: Offset(0, -4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Select Leaderboard Template',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${liveState.templates.length} esports graphic presets available',
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        Expanded(
                          child: GridView.builder(
                            controller: scrollController,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.82,
                            ),
                            itemCount: liveState.templates.length + (liveState.isLoadingMoreTemplates ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= liveState.templates.length) {
                                return Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF151C2C),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.cardBorder),
                                  ),
                                  child: const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.5),
                                        SizedBox(height: 8),
                                        Text(
                                          'Loading preset...',
                                          style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }
                              final t = liveState.templates[index];
                              final isSelected = liveState.selectedTemplate?.id == t.id;

                              return InkWell(
                                onTap: () {
                                  liveNotifier.selectTemplate(t);
                                  Navigator.pop(ctx);
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF151C2C),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected ? AppColors.primary : AppColors.cardBorder,
                                      width: isSelected ? 2.0 : 1.0,
                                    ),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color: AppColors.primary.withValues(alpha: 0.3),
                                              blurRadius: 10,
                                              offset: const Offset(0, 3),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Container(
                                          width: double.infinity,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF090D16),
                                            borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                                          ),
                                          child: Center(
                                            child: FittedBox(
                                              fit: BoxFit.contain,
                                              child: SizedBox(
                                                width: t.canvasSpec.width,
                                                height: t.canvasSpec.height,
                                                child: TemplateRenderer(
                                                  template: t,
                                                  overrideVariables: liveState.currentVariables,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    t.name,
                                                    style: TextStyle(
                                                      color: isSelected ? AppColors.primary : AppColors.textPrimary,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 12,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${t.canvasSpec.width.toInt()} × ${t.canvasSpec.height.toInt()}',
                                                    style: const TextStyle(
                                                      color: AppColors.textSecondary,
                                                      fontSize: 10,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (isSelected)
                                              Container(
                                                padding: const EdgeInsets.all(4),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(Icons.check_rounded, color: Colors.white, size: 12),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(leaderboardGeneratorControllerProvider);
    final notifier = ref.read(leaderboardGeneratorControllerProvider.notifier);

    return Scaffold(
      backgroundColor: const Color(0xFF0B0E14),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: _buildHeaderBar(context, state, notifier),
      ),
      body: state.isLoading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3),
                  SizedBox(height: 16),
                  Text(
                    'Loading Leaderboard Graphic Engine...',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          : Stack(
              children: [
                // Invisible Offscreen RepaintBoundary overlay for full-res capture
                if (state.selectedTemplate != null)
                  IgnorePointer(
                    child: Opacity(
                      opacity: 0.01,
                      child: OverflowBox(
                        minWidth: state.selectedTemplate!.canvasSpec.width,
                        maxWidth: state.selectedTemplate!.canvasSpec.width,
                        minHeight: state.selectedTemplate!.canvasSpec.height,
                        maxHeight: state.selectedTemplate!.canvasSpec.height,
                        alignment: Alignment.topLeft,
                        child: RepaintBoundary(
                          key: _exportBoundaryKey,
                          child: SizedBox(
                            width: state.selectedTemplate!.canvasSpec.width,
                            height: state.selectedTemplate!.canvasSpec.height,
                            child: TemplateRenderer(
                              template: state.selectedTemplate!,
                              overrideVariables: state.currentVariables,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Main Interactive Viewport & Controller Interface
                Stack(
                  children: [
                    Column(
                      children: [
                        // Multi-Page Floating Dock (if multi-page graphic)
                        if (state.totalPages > 1) _buildMultiPageDock(state, notifier),

                        // Live Studio Stage & Graphic Preview Viewport
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: _isEditorExpanded ? 0 : 54),
                            child: _buildLivePreviewStage(state, notifier),
                          ),
                        ),
                      ],
                    ),

                    // Floating Expandable Bottom Panel for Graphic Details
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.fastOutSlowIn,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: _isEditorExpanded
                          ? MediaQuery.of(context).size.height * 0.58
                          : 54,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F1420),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.6),
                              blurRadius: 16,
                              offset: const Offset(0, -4),
                            ),
                          ],
                          border: const Border(
                            top: BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                        child: Column(
                          children: [
                            // Floating Panel Handle & Header Bar
                            InkWell(
                              onTap: () => setState(() => _isEditorExpanded = !_isEditorExpanded),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 52),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.2),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.edit_note_rounded,
                                        color: AppColors.primary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'GRAPHIC DETAILS & EDITING',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.8,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            _isEditorExpanded
                                                ? 'Tap to collapse'
                                                : 'Tap to edit tournament, standings & points',
                                            style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 10,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            _isEditorExpanded ? 'COLLAPSE' : 'EDIT',
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Icon(
                                            _isEditorExpanded
                                                ? Icons.keyboard_arrow_down_rounded
                                                : Icons.keyboard_arrow_up_rounded,
                                            color: AppColors.primary,
                                            size: 18,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Editor Panel Content (When Expanded)
                            if (_isEditorExpanded)
                              Expanded(
                                child: ClipRect(
                                  child: SingleChildScrollView(
                                    physics: const NeverScrollableScrollPhysics(),
                                    child: SizedBox(
                                      height: (MediaQuery.of(context).size.height * 0.58) - 52,
                                      child: _buildCategorizedEditorPanel(state, notifier),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildHeaderBar(
    BuildContext context,
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    return Container(
      padding: const EdgeInsets.only(top: 8),
      decoration: const BoxDecoration(
        color: Color(0xFF101522),
        border: Border(bottom: BorderSide(color: Color(0xFF1C2436), width: 1)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.all(8),
                ),
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: 20),
                onPressed: () => context.pop(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Flexible(
                          child: Text(
                            'Leaderboard Studio',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.3,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primary,
                                AppColors.primary.withValues(alpha: 0.7),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'PRO',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${widget.tournament.name} • ${widget.args.name}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),

              // Studio Action Buttons: More Menu + Export
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PopupMenuButton<String>(
                    color: const Color(0xFF131A2A),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFF223049)),
                    ),
                    tooltip: 'More options',
                    icon: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.more_vert_rounded,
                        color: AppColors.textPrimary,
                        size: 18,
                      ),
                    ),
                    onSelected: (v) {
                      if (v == 'templates') {
                        _showTemplateSelectorModal(context, state, notifier);
                      } else if (v == 'save' && state.selectedTemplate != null) {
                        _saveToDevicePosters(state);
                      } else if (v == 'saved') {
                        showSavedPostersSheet(
                          context,
                          category: 'leaderboard',
                          title: 'Saved Leaderboards',
                        );
                      } else if (v == 'share' && !_isSharing) {
                        _handleShare(state, notifier);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'templates',
                        child: Row(
                          children: [
                            Icon(Icons.dashboard_customize_outlined,
                                size: 18, color: AppColors.primary),
                            SizedBox(width: 10),
                            Text('Select Template',
                                style: TextStyle(color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'save',
                        enabled: state.selectedTemplate != null,
                        child: const Row(
                          children: [
                            Icon(Icons.bookmark_add_outlined,
                                size: 18, color: AppColors.accent),
                            SizedBox(width: 10),
                            Text('Save Poster',
                                style: TextStyle(color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'saved',
                        child: Row(
                          children: [
                            Icon(Icons.collections_bookmark_outlined,
                                size: 18, color: AppColors.textPrimary),
                            SizedBox(width: 10),
                            Text('Saved Leaderboards',
                                style: TextStyle(color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'share',
                        enabled: !_isSharing,
                        child: const Row(
                          children: [
                            Icon(Icons.share_rounded,
                                size: 18, color: AppColors.textPrimary),
                            SizedBox(width: 10),
                            Text('Share Graphic',
                                style: TextStyle(color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),

                  // Download PNG Button
                  ElevatedButton.icon(
                    onPressed: _isDownloading ? null : () => _handleDownload(state, notifier),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: _isDownloading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.download_rounded, size: 16, color: Colors.white),
                    label: Text(
                      _isDownloading ? 'Saving...' : 'Export',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMultiPageDock(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: const Color(0xFF121826),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: Colors.white),
            onPressed: state.currentPageIndex > 0
                ? () => notifier.setPage(state.currentPageIndex - 1)
                : null,
          ),
          const SizedBox(width: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(state.totalPages, (idx) {
                final isCurrent = idx == state.currentPageIndex;
                return GestureDetector(
                  onTap: () => notifier.setPage(idx),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isCurrent ? AppColors.primary : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isCurrent ? AppColors.primary : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      'Page ${idx + 1}',
                      style: TextStyle(
                        color: isCurrent ? Colors.white : Colors.white70,
                        fontSize: 11,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, color: Colors.white),
            onPressed: state.currentPageIndex < state.totalPages - 1
                ? () => notifier.setPage(state.currentPageIndex + 1)
                : null,
          ),
        ],
      ),
    );
  }

  Widget _buildLivePreviewStage(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    if (state.selectedTemplate == null) {
      return const Center(
        child: Text(
          'No template selected',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    final spec = state.selectedTemplate!.canvasSpec;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxW = constraints.maxWidth - 24;
        final double maxH = constraints.maxHeight - 24;

        double targetW = maxW;
        double targetH = targetW * (spec.height / spec.width);

        if (targetH > maxH) {
          targetH = maxH;
          targetW = targetH * (spec.width / spec.height);
        }

        return Container(
          width: double.infinity,
          height: double.infinity,
          color: const Color(0xFF090D16),
          child: Stack(
            children: [
              // Grid Background Pattern
              Positioned.fill(
                child: CustomPaint(
                  painter: _StudioGridPainter(),
                ),
              ),

              // Main Render Stage (Fitted Viewport)
              Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: _isZoomed
                      ? null
                      : (details) {
                          if (details.primaryVelocity != null) {
                            if (details.primaryVelocity! < -180) {
                              notifier.selectNextTemplate();
                              _resetZoom();
                            } else if (details.primaryVelocity! > 180) {
                              notifier.selectPreviousTemplate();
                              _resetZoom();
                            }
                          }
                        },
                  child: InteractiveViewer(
                    transformationController: _transformationController,
                    minScale: 0.8,
                    maxScale: 4.0,
                    panEnabled: true,
                    scaleEnabled: true,
                    boundaryMargin: const EdgeInsets.all(80),
                    clipBehavior: Clip.none,
                    child: Center(
                      child: Container(
                        width: targetW,
                        height: targetH,
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.7),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: spec.width,
                            height: spec.height,
                            child: TemplateRenderer(
                              template: state.selectedTemplate!,
                              overrideVariables: state.currentVariables,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Top Left Canvas Specification Pill
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.aspect_ratio_rounded, color: AppColors.primary, size: 12),
                      const SizedBox(width: 6),
                      Text(
                        '${spec.width.toInt()} × ${spec.height.toInt()} • ${(spec.width / spec.height).toStringAsFixed(2)} Ratio',
                        style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),

              // Floating Zoom Controls (Bottom Right of Stage)
              Positioned(
                right: 12,
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.zoom_in_rounded, color: Colors.white, size: 18),
                        onPressed: _zoomIn,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        padding: EdgeInsets.zero,
                      ),
                      IconButton(
                        icon: const Icon(Icons.zoom_out_rounded, color: Colors.white, size: 18),
                        onPressed: _zoomOut,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        padding: EdgeInsets.zero,
                      ),
                      IconButton(
                        icon: const Icon(Icons.center_focus_strong_rounded, color: AppColors.primary, size: 18),
                        onPressed: _resetZoom,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              ),

              // Left Template Cycle Arrow
              if (state.templates.isNotEmpty &&
                  state.selectedTemplate != null &&
                  state.templates.indexWhere((t) => t.id == state.selectedTemplate!.id) > 0)
                Positioned(
                  left: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
                        onPressed: () => notifier.selectPreviousTemplate(),
                        tooltip: 'Previous Template',
                      ),
                    ),
                  ),
                ),

              // Right Template Cycle Arrow
              if (state.templates.isNotEmpty &&
                  state.selectedTemplate != null &&
                  state.templates.indexWhere((t) => t.id == state.selectedTemplate!.id) <
                      state.templates.length - 1)
                Positioned(
                  right: 12,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Material(
                      color: Colors.black54,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
                        onPressed: () => notifier.selectNextTemplate(),
                        tooltip: 'Next Template',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategorizedEditorPanel(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    return Container(
      color: const Color(0xFF0F1420),
      child: Column(
        children: [
          // Studio Editor Segmented Navigation Bar
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: const BoxDecoration(
              color: Color(0xFF131A2A),
              border: Border(
                bottom: BorderSide(color: Color(0xFF1E283C), width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildStudioTabButton(
                          index: 0,
                          label: 'TEMPLATES',
                          icon: Icons.grid_view_rounded,
                        ),
                        _buildStudioTabButton(
                          index: 1,
                          label: 'TEXT & LOGOS',
                          icon: Icons.title_rounded,
                        ),
                        _buildStudioTabButton(
                          index: 2,
                          label: 'STANDINGS DATA',
                          icon: Icons.emoji_events_rounded,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Reset to defaults',
                  icon: const Icon(Icons.restart_alt_rounded, color: AppColors.textSecondary, size: 20),
                  onPressed: () => notifier.resetVariablesToDefaults(),
                ),
              ],
            ),
          ),

          // Tab Content View
          Expanded(
            child: switch (_activeEditorTab) {
              0 => _buildTemplatesTab(state, notifier),
              1 => _buildTextAndLogosTab(state, notifier),
              2 => _buildStandingsDataTab(state, notifier),
              _ => _buildTextAndLogosTab(state, notifier),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStudioTabButton({
    required int index,
    required String label,
    required IconData icon,
  }) {
    final isSelected = _activeEditorTab == index;
    return InkWell(
      onTap: () => setState(() => _activeEditorTab = index),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        margin: const EdgeInsets.only(right: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected ? Border.all(color: AppColors.primary.withValues(alpha: 0.4)) : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplatesTab(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        if (scrollInfo.metrics.pixels >= scrollInfo.metrics.maxScrollExtent - 150) {
          notifier.loadMoreTemplates();
        }
        return false;
      },
      child: GridView.builder(
        padding: const EdgeInsets.all(14),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.85,
        ),
        itemCount: state.templates.length + (state.isLoadingMoreTemplates ? 1 : 0),
        itemBuilder: (context, idx) {
          if (idx >= state.templates.length) {
            return Container(
              decoration: BoxDecoration(
                color: const Color(0xFF151C2C),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2),
              ),
            );
          }
          final t = state.templates[idx];
          final isSelected = state.selectedTemplate?.id == t.id;

          return InkWell(
            onTap: () => notifier.selectTemplate(t),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF151C2C),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.cardBorder,
                  width: isSelected ? 2.0 : 1.0,
                ),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF090D16),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: t.canvasSpec.width,
                            height: t.canvasSpec.height,
                            child: TemplateRenderer(
                              template: t,
                              overrideVariables: state.currentVariables,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      t.name,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? AppColors.primary : Colors.white70,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextAndLogosTab(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    final vars = state.currentVariables;
    const allowedKeysOrder = [
      '{{tournament_name}}',
      '{{title}}',
      '{{group_name}}',
      '{{date}}',
      '{{organizer_name}}',
      '{{organizer_logo}}',
      '{{sponsor_logo}}',
    ];

    final textEntries = <MapEntry<String, String>>[];
    for (final key in allowedKeysOrder) {
      if (vars.containsKey(key)) {
        textEntries.add(MapEntry(key, vars[key] ?? ''));
      }
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: textEntries.map(
        (entry) => _buildGeneralFieldCard(
          entry,
          state.selectedTemplate?.id,
          notifier,
        ),
      ).toList(),
    );
  }

  Widget _buildStandingsDataTab(
    LeaderboardGeneratorState state,
    LeaderboardGeneratorController notifier,
  ) {
    final vars = state.currentVariables;
    final itemKeys = vars.keys.where((k) {
      return k.startsWith('{{team_') ||
          k.startsWith('{{rank_') ||
          k.startsWith('{{pts_') ||
          k.startsWith('{{kills_') ||
          k.startsWith('{{wins_') ||
          k.startsWith('{{matches_');
    }).toList();

    if (itemKeys.isEmpty) {
      return const Center(
        child: Text(
          'No standings items in active template',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: itemKeys.map(
        (key) => _buildGeneralFieldCard(
          MapEntry(key, vars[key] ?? ''),
          state.selectedTemplate?.id,
          notifier,
        ),
      ).toList(),
    );
  }

  Widget _buildGeneralFieldCard(
    MapEntry<String, String> entry,
    String? templateId,
    LeaderboardGeneratorController notifier,
  ) {
    return _VariableFieldCardInput(
      key: ValueKey('${templateId}_${entry.key}'),
      variableKey: entry.key,
      value: entry.value,
      onChanged: (val) => notifier.updateVariable(entry.key, val),
    );
  }

  Future<Uint8List?> _captureCanvasBytes() async {
    try {
      final boundary = _exportBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Error capturing canvas bytes: $e');
      return null;
    }
  }
}

class _VariableFieldCardInput extends StatefulWidget {
  final String variableKey;
  final String value;
  final ValueChanged<String> onChanged;

  const _VariableFieldCardInput({
    super.key,
    required this.variableKey,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_VariableFieldCardInput> createState() => _VariableFieldCardInputState();
}

class _VariableFieldCardInputState extends State<_VariableFieldCardInput> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant _VariableFieldCardInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_focusNode.hasFocus) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _cleanLabel(String key) {
    String clean = key.replaceAll('{{', '').replaceAll('}}', '');
    clean = clean.replaceAll('_', ' ');
    return clean.toUpperCase();
  }

  IconData _getIconForKey(String key) {
    final clean = key.toLowerCase();
    if (clean.contains('tournament')) return Icons.emoji_events_outlined;
    if (clean.contains('title') || clean.contains('header')) return Icons.title_rounded;
    if (clean.contains('group')) return Icons.groups_outlined;
    if (clean.contains('date')) return Icons.calendar_today_rounded;
    if (clean.contains('organizer')) return Icons.business_center_outlined;
    if (clean.contains('sponsor') || clean.contains('logo')) return Icons.verified_outlined;
    return Icons.text_fields_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final label = _cleanLabel(widget.variableKey);
    final icon = _getIconForKey(widget.variableKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF131A2A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1E283C)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    hintText: 'Enter $label...',
                    hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
                  ),
                  onChanged: widget.onChanged,
                ),
              ],
            ),
          ),
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 16, color: Colors.white30),
              onPressed: () {
                _controller.clear();
                widget.onChanged('');
              },
            ),
        ],
      ),
    );
  }
}

class _StudioGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 1.0;

    const step = 24.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
