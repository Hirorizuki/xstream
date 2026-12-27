import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/x_colors.dart';
import '../../../core/widgets/liquid_glass.dart';

/// Tombol kaca pemutar: bulat bila berisi ikon, pil bila berisi teks.
class PlayerGlassButton extends StatelessWidget {
  const PlayerGlassButton({
    super.key,
    this.icon,
    this.label,
    required this.onTap,
    this.size = 36,
    this.active = false,
    this.pill = false,
  }) : assert(icon != null || label != null);

  final IconData? icon;
  final String? label;
  final VoidCallback onTap;
  final double size;
  final bool active;
  final bool pill;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: pill ? null : size,
          height: size,
          child: LiquidGlassSurface(
            blurSigma: 5.2,
            tintAlpha: 0.32,
            tintColor:
                active ? const Color(0x997B2FF7) : const Color(0x660B0F1A),
            borderWidth: 1.2,
            showShadow: false,
            padding: EdgeInsets.symmetric(horizontal: pill ? 13 : 0),
            child: Center(
              widthFactor: pill ? 1 : null,
              child: icon != null
                  ? Icon(icon, size: size * 0.46, color: Colors.white)
                  : Text(
                      label!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      );
}

String formatDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final base =
      '${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
  return d.inHours > 0 ? '${d.inHours}:$base' : base;
}

/// Bar posisi video yang bisa digeser.
class PlayerScrubber extends StatelessWidget {
  const PlayerScrubber({
    super.key,
    required this.controller,
    this.enabled = true,
  });

  final VideoPlayerController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        ignoring: !enabled,
        child: ValueListenableBuilder<VideoPlayerValue>(
          valueListenable: controller,
          builder: (_, v, __) {
            final total = v.duration.inMilliseconds;
            return SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                activeTrackColor: XColors.primaryPurple,
                inactiveTrackColor: Colors.white24,
                thumbColor: Colors.white,
                thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 6.5),
                overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Slider(
                value: total > 0
                    ? (v.position.inMilliseconds / total).clamp(0.0, 1.0)
                    : 0,
                onChanged: total > 0
                    ? (f) => controller.seekTo(
                        Duration(milliseconds: (total * f).round()))
                    : null,
              ),
            );
          },
        ),
      );
}
