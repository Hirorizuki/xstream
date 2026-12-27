import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../theme/x_colors.dart';
import 'liquid_glass.dart';

enum XToastTone {
  info,
  success,
  accent,
  warning,
  error,
}

OverlayEntry? _activeToastEntry;
Timer? _activeToastTimer;

/// Displays an iOS 26 Liquid Glass floating top pill notification banner
/// directly below the status bar (replaces plain white Android SnackBars).
void showXToast(
  BuildContext context, {
  required String message,
  String? subtitle,
  IconData? icon,
  XToastTone tone = XToastTone.info,
  Duration duration = const Duration(milliseconds: 2400),
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  _dismissActiveToast();

  final entryKey = GlobalKey<_XToastBannerState>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) => _XToastBanner(
      key: entryKey,
      message: message,
      subtitle: subtitle,
      icon: icon ?? _defaultIconFor(tone),
      tone: tone,
      onDismissed: () {
        if (_activeToastEntry == entry) {
          _activeToastEntry = null;
          entry.remove();
        }
      },
    ),
  );

  _activeToastEntry = entry;
  overlay.insert(entry);

  _activeToastTimer = Timer(duration, () {
    entryKey.currentState?.dismiss();
  });
}

void _dismissActiveToast() {
  _activeToastTimer?.cancel();
  _activeToastTimer = null;
  final prev = _activeToastEntry;
  _activeToastEntry = null;
  prev?.remove();
}

IconData _defaultIconFor(XToastTone tone) {
  switch (tone) {
    case XToastTone.success:
      return LucideIcons.check;
    case XToastTone.accent:
      return LucideIcons.bell;
    case XToastTone.warning:
      return Icons.warning_amber_rounded;
    case XToastTone.error:
      return Icons.error_outline_rounded;
    case XToastTone.info:
      return LucideIcons.info;
  }
}

Color _accentColorFor(XToastTone tone) {
  switch (tone) {
    case XToastTone.success:
      return XColors.successEmerald;
    case XToastTone.accent:
      return XColors.primaryPurple;
    case XToastTone.warning:
      return XColors.warningAmber;
    case XToastTone.error:
      return XColors.errorCrimson;
    case XToastTone.info:
      return XColors.accentPurple;
  }
}

class _XToastBanner extends StatefulWidget {
  const _XToastBanner({
    super.key,
    required this.message,
    this.subtitle,
    required this.icon,
    required this.tone,
    required this.onDismissed,
  });

  final String message;
  final String? subtitle;
  final IconData icon;
  final XToastTone tone;
  final VoidCallback onDismissed;

  @override
  State<_XToastBanner> createState() => _XToastBannerState();
}

class _XToastBannerState extends State<_XToastBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 220),
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: const Cubic(0.22, 1.0, 0.36, 1.0),
      reverseCurve: Curves.easeIn,
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.45),
      end: Offset.zero,
    ).animate(curved);
    _controller.forward();
  }

  Future<void> dismiss() async {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    await _controller.reverse();
    if (mounted) {
      widget.onDismissed();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final accent = _accentColorFor(widget.tone);

    return Positioned(
      top: topInset + 10,
      left: 18,
      right: 18,
      child: Material(
        color: Colors.transparent,
        child: FadeTransition(
          opacity: _opacity,
          child: SlideTransition(
            position: _slide,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: GestureDetector(
                  onTap: dismiss,
                  onVerticalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) < -80) {
                      dismiss();
                    }
                  },
                  child: LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(22),
                    blurSigma: 8,
                    tintAlpha: 0.42,
                    tintColor: const Color(0xD9121624),
                    borderWidth: 1.2,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: accent.withValues(alpha: 0.42),
                            ),
                          ),
                          child: Icon(
                            widget.icon,
                            size: 13.5,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: XColors.textPrimary,
                                  fontSize: 12.8,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                              ),
                              if (widget.subtitle != null &&
                                  widget.subtitle!.trim().isNotEmpty) ...[
                                const SizedBox(height: 1.5),
                                Text(
                                  widget.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFB8C0D0),
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w400,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
