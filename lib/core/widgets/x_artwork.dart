import 'package:flutter/material.dart';

import 'xstream_image.dart';

/// Poster untuk layar nobar, memakai rantai fallback gambar XSTREAM.
class XArtwork extends StatelessWidget {
  const XArtwork({super.key, required this.imageUrl, this.fit = BoxFit.cover});

  final String imageUrl;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => XStreamImage(
        primaryUrl: imageUrl,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
      );
}
