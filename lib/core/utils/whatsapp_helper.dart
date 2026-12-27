import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

abstract final class WhatsAppHelper {
  static String cleanDigits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  static String buildUrl(String rawDigits, String message) {
    final digits = cleanDigits(rawDigits);
    final encoded = Uri.encodeComponent(message);
    return 'https://wa.me/$digits?text=$encoded';
  }

  static String buildInquiryMessage({
    required String eventType,
    required String eventName,
    String? slug,
  }) {
    final path = eventType == 'scrim' ? 'scrims' : 'tournaments';
    final url = (slug != null && slug.isNotEmpty)
        ? 'https://tournax.in/$path/$slug'
        : null;
    return [
      'Hi! I have a question about the $eventType "$eventName" on TournaX.',
      if (url != null) url,
    ].join('\n');
  }

  static String buildSubmittedMessage({
    required String eventType,
    required String eventName,
    required String teamName,
    required String referenceCode,
    String? lobbyLabel,
  }) {
    return [
      'Hi! I just submitted my squad for the $eventType "$eventName" on TournaX.',
      'Team: $teamName',
      if (lobbyLabel != null && lobbyLabel.isNotEmpty) 'Lobby: $lobbyLabel',
      'Reference Code: $referenceCode',
      'Please check and confirm our registration. Thank you!',
    ].join('\n');
  }

  static Future<void> openChat(
    BuildContext context, {
    required String whatsappDigits,
    required String message,
  }) async {
    final digits = cleanDigits(whatsappDigits);
    if (digits.isEmpty) return;
    final uri = Uri.parse(buildUrl(digits, message));
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        _snack(context, 'Could not open WhatsApp.', isError: true);
      }
    } catch (_) {
      if (context.mounted) {
        _snack(context, 'Could not open WhatsApp.', isError: true);
      }
    }
  }

  static Future<void> copyMessage(BuildContext context, String message) async {
    await Clipboard.setData(ClipboardData(text: message));
    if (context.mounted) {
      _snack(context, 'WhatsApp message copied!');
    }
  }

  static void _snack(BuildContext context, String msg, {bool isError = false}) {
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
}

/// Crisp vector WhatsApp logo icon powered by `flutter_svg`.
class WhatsAppIcon extends StatelessWidget {
  const WhatsAppIcon({
    super.key,
    this.size = 18,
    this.color = Colors.white,
  });

  final double size;
  final Color color;

  static const String _svgData = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
  <path fill="#FFFFFF" fill-rule="evenodd" d="M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 0 1 -5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 0 1 -1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 0 1 2.893 6.994c-.003 5.45-4.437 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0 0 12.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 0 0 5.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 0 0 -3.48-8.413z"/>
</svg>
''';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      _svgData,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

/// Highlighted WhatsApp CTA button matching TournaX's dark esports theme.
class WhatsAppSupportButton extends StatelessWidget {
  const WhatsAppSupportButton({
    super.key,
    required this.onTap,
    this.label = 'Chat on WhatsApp',
    this.height = 42,
    this.showArrow = true,
  });

  final VoidCallback onTap;
  final String label;
  final double height;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Ink(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1FAF54), Color(0xFF16A34A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF4ADE80).withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF16A34A).withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const WhatsAppIcon(size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              if (showArrow) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
