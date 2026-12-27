import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/api/api_constants.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/di/providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_cached_network_image.dart';
import '../../../../core/widgets/portal_ui.dart';
import '../controller/organizer_dashboard_controller.dart';

class _LinkRow {
  _LinkRow({String title = '', String url = ''})
      : titleCtrl = TextEditingController(text: title),
        urlCtrl = TextEditingController(text: url);

  final TextEditingController titleCtrl;
  final TextEditingController urlCtrl;

  void dispose() {
    titleCtrl.dispose();
    urlCtrl.dispose();
  }
}

class OrganizerOrganizationPage extends ConsumerStatefulWidget {
  const OrganizerOrganizationPage({super.key});

  @override
  ConsumerState<OrganizerOrganizationPage> createState() =>
      _OrganizerOrganizationPageState();
}

class _OrganizerOrganizationPageState
    extends ConsumerState<OrganizerOrganizationPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final List<_LinkRow> _links = [];

  bool _loading = true;
  bool _saving = false;
  String? _error;
  String? _logoUrl;
  String? _pickedLogoPath;
  int? _pickedLogoBytes;
  bool _removeLogo = false;
  int _maxLinks = 4;
  int _maxLogoKb = 100;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _descCtrl.dispose();
    for (final l in _links) {
      l.dispose();
    }
    super.dispose();
  }

  String? _resolveLogoUrl(dynamic raw) {
    final s = raw?.toString().trim() ?? '';
    if (s.isEmpty) return null;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    final apiUri = Uri.tryParse(ApiConstants.baseUrl);
    if (apiUri == null || apiUri.host.isEmpty) return s;
    final origin = Uri(
      scheme: apiUri.scheme,
      host: apiUri.host,
      port: apiUri.hasPort ? apiUri.port : null,
    ).toString();
    final path = s.startsWith('/') ? s : '/$s';
    return '$origin$path';
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref
          .read(apiClientProvider)
          .post(ApiConstants.organizerOrganization);
      final data = res['data'] is Map
          ? Map<String, dynamic>.from(res['data'] as Map)
          : const <String, dynamic>{};
      final limits = data['limits'] is Map
          ? Map<String, dynamic>.from(data['limits'] as Map)
          : const <String, dynamic>{};

      for (final l in _links) {
        l.dispose();
      }
      _links.clear();

      final rawLinks = (data['links'] as List? ?? const []).whereType<Map>();
      for (final e in rawLinks) {
        _links.add(
          _LinkRow(
            title: (e['title'] ?? '').toString(),
            url: (e['url'] ?? '').toString(),
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _nameCtrl.text = (data['organization_name'] ?? '').toString();
        _emailCtrl.text = (data['contact_email'] ?? '').toString();
        _descCtrl.text = (data['organization_description'] ?? '').toString();
        _logoUrl = _resolveLogoUrl(data['logo_url']);
        _maxLinks = (limits['max_links'] as num?)?.toInt() ?? 4;
        _maxLogoKb = (limits['max_logo_kb'] as num?)?.toInt() ?? 100;
        _pickedLogoPath = null;
        _pickedLogoBytes = null;
        _removeLogo = false;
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
        _error = 'Failed to load organization details.';
      });
    }
  }

  Future<void> _pickLogo() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 65,
      maxWidth: 400,
      maxHeight: 400,
    );
    if (file == null || !mounted) return;
    final bytes = await File(file.path).length();
    if (!mounted) return;
    setState(() {
      _pickedLogoPath = file.path;
      _pickedLogoBytes = bytes;
      _removeLogo = false;
    });
    if (bytes > _maxLogoKb * 1024) {
      showPortalSnackBar(
        context,
        'Selected image is ${(bytes / 1024).toStringAsFixed(0)} KB (max $_maxLogoKb KB). Please choose a smaller logo.',
        isError: true,
      );
    }
  }

  void _addLink() {
    if (_links.length >= _maxLinks) return;
    setState(() => _links.add(_LinkRow()));
  }

  void _removeLink(int idx) {
    final row = _links.removeAt(idx);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_pickedLogoBytes != null && _pickedLogoBytes! > _maxLogoKb * 1024) {
      showPortalSnackBar(
        context,
        'Logo is ${(_pickedLogoBytes! / 1024).toStringAsFixed(0)} KB. Max allowed size is $_maxLogoKb KB.',
        isError: true,
      );
      return;
    }
    setState(() => _saving = true);

    try {
      final map = <String, dynamic>{
        'organization_name': _nameCtrl.text.trim(),
        'contact_email': _emailCtrl.text.trim(),
        'organization_description': _descCtrl.text.trim(),
        'remove_logo': _removeLogo ? '1' : '0',
      };

      var idx = 0;
      for (final l in _links) {
        final t = l.titleCtrl.text.trim();
        final u = l.urlCtrl.text.trim();
        if (t.isEmpty && u.isEmpty) continue;
        map['links[$idx][title]'] = t;
        map['links[$idx][url]'] = u;
        idx++;
      }

      if (_pickedLogoPath != null) {
        map['logo'] = await MultipartFile.fromFile(_pickedLogoPath!);
      }

      final res = await ref.read(apiClientProvider).post(
            ApiConstants.organizerOrganizationUpdate,
            data: FormData.fromMap(map),
          );

      final data = res['data'] is Map
          ? Map<String, dynamic>.from(res['data'] as Map)
          : null;
      if (!mounted) return;
      setState(() {
        _saving = false;
        _pickedLogoPath = null;
        _pickedLogoBytes = null;
        _removeLogo = false;
        if (data != null) {
          _logoUrl = _resolveLogoUrl(data['logo_url']);
        }
      });
      ref
          .read(organizerDashboardControllerProvider.notifier)
          .fetch(refresh: true);
      showPortalSnackBar(context, 'Organization profile saved.');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      final msg =
          e.fieldErrors.isNotEmpty ? e.fieldErrors.values.first : e.message;
      showPortalSnackBar(context, msg, isError: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showPortalSnackBar(
        context,
        'Could not save organization profile.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hPad = PortalBreakpoints.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Organization Profile')),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _error != null
                ? PortalStateView.error(message: _error!, onRetry: _load)
                : ResponsivePageBody(
                    maxWidth: 720,
                    child: Form(
                      key: _formKey,
                      child: ListView(
                        padding: EdgeInsets.all(hPad),
                        children: [
                          PortalCard(
                            child: Row(
                              children: [
                                Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    border:
                                        Border.all(color: AppColors.cardBorder),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: _pickedLogoPath != null
                                      ? Image.file(
                                          File(_pickedLogoPath!),
                                          fit: BoxFit.cover,
                                        )
                                      : (_logoUrl != null && !_removeLogo
                                          ? AppCachedNetworkImage(
                                              imageUrl: _logoUrl!,
                                              fit: BoxFit.cover,
                                              errorWidget: (_, __, ___) =>
                                                  const Icon(
                                                Icons.shield_outlined,
                                                color: AppColors.primary,
                                                size: 32,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.shield_outlined,
                                              color: AppColors.primary,
                                              size: 32,
                                            )),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Organization Logo',
                                        style: AppTextStyles.titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _pickedLogoBytes != null
                                            ? 'Selected: ${(_pickedLogoBytes! / 1024).toStringAsFixed(0)} KB (max $_maxLogoKb KB)'
                                            : 'PNG, JPG, or WebP (max $_maxLogoKb KB)',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: (_pickedLogoBytes != null &&
                                                  _pickedLogoBytes! >
                                                      _maxLogoKb * 1024)
                                              ? AppColors.error
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed:
                                                _saving ? null : _pickLogo,
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 34),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.upload_rounded,
                                              size: 15,
                                            ),
                                            label: const Text('Upload'),
                                          ),
                                          if (_logoUrl != null ||
                                              _pickedLogoPath != null)
                                            TextButton(
                                              onPressed: _saving
                                                  ? null
                                                  : () => setState(() {
                                                        _pickedLogoPath = null;
                                                        _pickedLogoBytes = null;
                                                        _removeLogo = true;
                                                      }),
                                              child: const Text(
                                                'Remove',
                                                style: TextStyle(
                                                  color: AppColors.error,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          PortalCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _nameCtrl,
                                  enabled: !_saving,
                                  maxLength: 150,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Organization Name *',
                                    counterText: '',
                                  ),
                                  validator: (v) =>
                                      (v == null || v.trim().length < 2)
                                          ? 'Enter at least 2 characters.'
                                          : null,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                TextFormField(
                                  controller: _emailCtrl,
                                  enabled: !_saving,
                                  keyboardType: TextInputType.emailAddress,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Contact Email',
                                    hintText: 'contact@yourorg.gg',
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                TextFormField(
                                  controller: _descCtrl,
                                  enabled: !_saving,
                                  maxLines: 4,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Bio / About Organization',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          PortalSectionHeader(
                            title: 'Social Links (${_links.length}/$_maxLinks)',
                            icon: Icons.link_rounded,
                            trailing: _links.length < _maxLinks
                                ? TextButton.icon(
                                    onPressed: _saving ? null : _addLink,
                                    icon: const Icon(Icons.add_rounded, size: 16),
                                    label: const Text('Add Link'),
                                  )
                                : null,
                          ),
                          if (_links.isEmpty)
                            const PortalCard(
                              child: Text(
                                'No links added yet. Add Discord, Instagram, YouTube, or your website.',
                                style: AppTextStyles.bodySmall,
                              ),
                            )
                          else
                            ...List.generate(_links.length, (i) {
                              final row = _links[i];
                              return PortalCard(
                                key: ObjectKey(row),
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextFormField(
                                            controller: row.titleCtrl,
                                            enabled: !_saving,
                                            maxLength: 20,
                                            style: AppTextStyles.bodySmall
                                                .copyWith(
                                              color: AppColors.textPrimary,
                                              fontSize: 13,
                                            ),
                                            decoration: const InputDecoration(
                                              labelText: 'Label *',
                                              hintText: 'Discord',
                                              counterText: '',
                                              isDense: true,
                                            ),
                                            validator: (v) =>
                                                (v == null || v.trim().isEmpty)
                                                    ? 'Required'
                                                    : null,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: _saving
                                              ? null
                                              : () => _removeLink(i),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: AppColors.error,
                                            size: 19,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      controller: row.urlCtrl,
                                      enabled: !_saving,
                                      maxLength: 200,
                                      keyboardType: TextInputType.url,
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                      ),
                                      decoration: const InputDecoration(
                                        labelText: 'URL (https://...) *',
                                        hintText: 'https://discord.gg/...',
                                        counterText: '',
                                        isDense: true,
                                      ),
                                      validator: (v) {
                                        final s = (v ?? '').trim();
                                        if (s.isEmpty) return 'Required';
                                        if (!s.startsWith('http://') &&
                                            !s.startsWith('https://')) {
                                          return 'Start with https:// or http://';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }),
                          const SizedBox(height: AppSpacing.lg),
                          SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: _saving ? null : _save,
                              icon: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_rounded, size: 18),
                              label: Text(
                                _saving
                                    ? 'Saving...'
                                    : 'Save Organization Profile',
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }
}
