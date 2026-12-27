import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';

class XStreamImage extends StatelessWidget {
  final String primaryUrl;
  final String? fallbackUrl;
  final String? title;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const XStreamImage({
    super.key,
    required this.primaryUrl,
    this.fallbackUrl,
    this.title,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  });

  List<String> _buildCandidates() {
    final candidates = <String>[];
    void add(String u) {
      final clean = u.trim();
      if (clean.isNotEmpty && !candidates.contains(clean)) {
        candidates.add(clean);
      }
    }

    final cleanPrimary = primaryUrl.trim();
    final cleanFallback = (fallbackUrl ?? '').trim();
    final cleanTitle = (title ?? '').trim();

    if (cleanPrimary.isNotEmpty || cleanTitle.isNotEmpty) {
      add(AppConfig.proxyImageUrl(cleanPrimary, title: cleanTitle));
    }
    if (cleanFallback.isNotEmpty && cleanFallback != cleanPrimary) {
      add(AppConfig.proxyImageUrl(cleanFallback, title: cleanTitle));
    }
    if (cleanPrimary.isNotEmpty && !cleanPrimary.contains('animein.net')) {
      add(cleanPrimary);
    }
    if (cleanFallback.isNotEmpty && !cleanFallback.contains('animein.net')) {
      add(cleanFallback);
    }
    return candidates;
  }

  String? _cacheKey(String url) {
    final cleanTitle = (title ?? '').trim().toLowerCase();
    if (cleanTitle.isNotEmpty && url.contains('/api/image')) {
      return 'xstream_poster_$cleanTitle';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final candidates = _buildCandidates();
    final Widget img = candidates.isEmpty
        ? _placeholder()
        : _buildImageChain(candidates, 0);

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: img);
    }
    return img;
  }

  Widget _buildImageChain(List<String> candidates, int index) {
    if (index >= candidates.length) {
      return _placeholder();
    }
    final url = candidates[index];
    return CachedNetworkImage(
      imageUrl: url,
      cacheKey: _cacheKey(url),
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      httpHeaders: const {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
      },
      placeholder: (_, __) => Container(
        width: width,
        height: height,
        color: const Color(0xFF1A1A2E),
      ),
      errorWidget: (_, __, ___) => _buildImageChain(candidates, index + 1),
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF1A1A2E),
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined, color: Colors.white38),
    );
  }
}
