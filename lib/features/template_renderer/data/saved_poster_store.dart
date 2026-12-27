import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

class SavedPosterEntry {
  const SavedPosterEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category, // 'leaderboard' | 'slot_list'
    required this.templateName,
    required this.imagePath,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String templateName;
  final String imagePath;
  final String createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'category': category,
        'template_name': templateName,
        'image_path': imagePath,
        'created_at': createdAt,
      };

  factory SavedPosterEntry.fromJson(Map<String, dynamic> json) =>
      SavedPosterEntry(
        id: (json['id'] ?? '').toString(),
        title: (json['title'] ?? 'Saved Poster').toString(),
        subtitle: (json['subtitle'] ?? '').toString(),
        category: (json['category'] ?? 'leaderboard').toString(),
        templateName: (json['template_name'] ?? '').toString(),
        imagePath: (json['image_path'] ?? '').toString(),
        createdAt: (json['created_at'] ?? '').toString(),
      );
}

abstract final class SavedPosterStore {
  static Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/tournax_saved_posters');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<File> _indexFile() async {
    final d = await _dir();
    return File('${d.path}/index.json');
  }

  static Future<List<SavedPosterEntry>> list({String? category}) async {
    try {
      final f = await _indexFile();
      if (!await f.exists()) return const [];
      final raw = jsonDecode(await f.readAsString());
      if (raw is! List) return const [];
      final entries = raw
          .whereType<Map>()
          .map((e) => SavedPosterEntry.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => File(e.imagePath).existsSync())
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (category != null && category.isNotEmpty) {
        return entries.where((e) => e.category == category).toList();
      }
      return entries;
    } catch (_) {
      return const [];
    }
  }

  static Future<SavedPosterEntry> save({
    required Uint8List pngBytes,
    required String title,
    required String subtitle,
    required String category,
    required String templateName,
  }) async {
    final d = await _dir();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final imgFile = File('${d.path}/poster_$id.png');
    await imgFile.writeAsBytes(pngBytes, flush: true);

    final entry = SavedPosterEntry(
      id: id,
      title: title,
      subtitle: subtitle,
      category: category,
      templateName: templateName,
      imagePath: imgFile.path,
      createdAt: DateTime.now().toIso8601String(),
    );

    final all = await list();
    final updated = [entry, ...all];
    final idx = await _indexFile();
    await idx.writeAsString(
      jsonEncode(updated.map((e) => e.toJson()).toList()),
      flush: true,
    );
    return entry;
  }

  static Future<void> delete(String id) async {
    final all = await list();
    final target = all.where((e) => e.id == id).firstOrNull;
    if (target != null) {
      final f = File(target.imagePath);
      if (await f.exists()) {
        await f.delete();
      }
    }
    final remaining = all.where((e) => e.id != id).toList();
    final idx = await _indexFile();
    await idx.writeAsString(
      jsonEncode(remaining.map((e) => e.toJson()).toList()),
      flush: true,
    );
  }
}

Future<void> showSavedPostersSheet(
  BuildContext context, {
  String? category,
  String title = 'Saved Posters & Templates',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.88,
      child: _SavedPostersSheetBody(category: category, title: title),
    ),
  );
}

class _SavedPostersSheetBody extends StatefulWidget {
  const _SavedPostersSheetBody({this.category, required this.title});

  final String? category;
  final String title;

  @override
  State<_SavedPostersSheetBody> createState() => _SavedPostersSheetBodyState();
}

class _SavedPostersSheetBodyState extends State<_SavedPostersSheetBody> {
  List<SavedPosterEntry> _items = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await SavedPosterStore.list(category: widget.category);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _share(SavedPosterEntry entry) async {
    await Share.shareXFiles([XFile(entry.imagePath)], text: entry.title);
  }

  Future<void> _download(SavedPosterEntry entry) async {
    final bytes = await File(entry.imagePath).readAsBytes();
    final hasAccess = await Gal.hasAccess(toAlbum: true);
    if (!hasAccess) {
      await Gal.requestAccess(toAlbum: true);
    }
    await Gal.putImageBytes(bytes, name: 'TournaX_${entry.id}');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Saved to Phone Gallery!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _delete(SavedPosterEntry entry) async {
    await SavedPosterStore.delete(entry.id);
    _load();
  }

  void _preview(SavedPosterEntry entry) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              child: Image.file(
                File(entry.imagePath),
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _share(entry),
                    icon: const Icon(Icons.share_rounded, color: Colors.white),
                  ),
                  IconButton(
                    onPressed: () => _download(entry),
                    icon:
                        const Icon(Icons.download_rounded, color: Colors.white),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.cardBorder,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
          child: Row(
            children: [
              const Icon(Icons.collections_bookmark_rounded,
                  color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title, style: AppTextStyles.titleMedium),
                    Text(
                      '${_items.length} saved poster(s) on this device',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const Divider(color: AppColors.divider, height: 1),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : _items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.xl),
                        child: Text(
                          'No saved posters yet.\nTap "Save" inside the Leaderboard or Slot List generator to keep a copy here.',
                          style: AppTextStyles.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(14),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.68,
                      ),
                      itemCount: _items.length,
                      itemBuilder: (_, i) {
                        final entry = _items[i];
                        return Container(
                          decoration: BoxDecoration(
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _preview(entry),
                                  child: Image.file(
                                    File(entry.imagePath),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 6, 4, 4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.title,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (entry.subtitle.isNotEmpty)
                                      Text(
                                        entry.subtitle,
                                        style: AppTextStyles.bodySmall
                                            .copyWith(fontSize: 10),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        IconButton(
                                          onPressed: () => _share(entry),
                                          icon: const Icon(
                                            Icons.share_rounded,
                                            size: 16,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        IconButton(
                                          onPressed: () => _download(entry),
                                          icon: const Icon(
                                            Icons.download_rounded,
                                            size: 16,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        IconButton(
                                          onPressed: () => _delete(entry),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 16,
                                            color: AppColors.error,
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
