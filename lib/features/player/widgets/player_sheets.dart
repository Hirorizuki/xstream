import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../../../core/theme/x_colors.dart';
import '../../../core/widgets/liquid_glass.dart';

/// Satu baris di sheet `Pengaturan Pemutar`.
class PlayerSetting {
  const PlayerSetting(this.icon, this.label, this.value, this.onTap);
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
}

Widget _sheetBody(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<Widget> children,
}) =>
    Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const XGlassSheetGrabber(),
          const SizedBox(height: 12),
          XGlassSheetHeader(
            title: title,
            subtitle: subtitle,
            onClose: () => Navigator.pop(context),
          ),
          const SizedBox(height: 14),
          Flexible(
            child: SingleChildScrollView(child: Column(children: children)),
          ),
        ],
      ),
    );

Future<void> showPlayerSettings(
  BuildContext context,
  List<PlayerSetting> items,
) =>
    showXGlassSheet<void>(
      context: context,
      builder: (ctx) => _sheetBody(
        ctx,
        title: 'Pengaturan Pemutar',
        subtitle: 'Kualitas, kecepatan & tampilan video',
        children: [
          for (final item in items)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              leading: Icon(item.icon, size: 20, color: XColors.accentPurple),
              title: Text(item.label, style: const TextStyle(fontSize: 14)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(item.value,
                      style: const TextStyle(
                          color: XColors.textMuted, fontSize: 13)),
                  const SizedBox(width: 6),
                  const Icon(LucideIcons.chevron_right,
                      size: 16, color: XColors.textMuted),
                ],
              ),
              onTap: () {
                Navigator.pop(ctx);
                item.onTap();
              },
            ),
        ],
      ),
    );

/// Daftar pilihan tunggal. Mengembalikan null jika ditutup.
Future<T?> showPlayerOptions<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
  required T? selected,
}) =>
    showXGlassSheet<T>(
      context: context,
      builder: (ctx) => _sheetBody(
        ctx,
        title: title,
        children: [
          for (final option in options.entries)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(option.value, style: const TextStyle(fontSize: 14)),
              trailing: option.key == selected
                  ? const Icon(LucideIcons.check,
                      size: 18, color: XColors.accentPurple)
                  : null,
              onTap: () => Navigator.pop(ctx, option.key),
            ),
        ],
      ),
    );
