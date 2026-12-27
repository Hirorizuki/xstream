import 'package:flutter/material.dart';

import 'xstream_image.dart';

/// Poster untuk layar nobar, memakai rantai fallback gambar XSTREAM.
class XArtwork extends StatelessWidget {
  const XArtwork({
    super.key,
    required this.imageUrl,
    this.title,
    this.fallbackUrl,
    this.fit = BoxFit.cover,
  });

  final String imageUrl;
  final BoxFit fit;

  /// Dipakai proxy gambar untuk mencari poster pengganti bila URL-nya rusak.
  final String? title;
  final String? fallbackUrl;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, constraints) => XStreamImage(
          primaryUrl: imageUrl,
          fallbackUrl: fallbackUrl,
          title: title,
          fit: fit,
          width: constraints.hasBoundedWidth ? constraints.maxWidth : null,
          height: constraints.hasBoundedHeight ? constraints.maxHeight : null,
        ),
      );
}
