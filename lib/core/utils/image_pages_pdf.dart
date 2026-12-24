import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'jpeg_pdf_builder.dart';

/// Converts selected image pages into one PDF in the supplied order.
/// Run this on a worker isolate because decoding large photos can take time.
Uint8List buildImagePagesPdf(List<Uint8List> pages) {
  if (pages.isEmpty) {
    throw const FormatException('At least one image is required.');
  }

  final jpegPages = <Uint8List>[];
  for (final bytes in pages) {
    final decoder = img.findDecoderForData(bytes);
    if (decoder == null) throw const FormatException('Unsupported image.');
    final info = decoder.startDecode(bytes);
    if (info == null || info.width <= 0 || info.height <= 0) {
      throw const FormatException('Unreadable image.');
    }
    final pixels = info.width * info.height;
    if (pixels > 100000000) {
      throw const FormatException('Image dimensions are too large.');
    }

    // Decode large JPEGs at half size before resizing to keep memory use down.
    final image = decoder is img.JpegDecoder && pixels > 16000000
        ? img.JpegDecoder(scale: 2, maxPixels: 100000000).decode(bytes)
        : decoder.decode(bytes, frame: 0);
    if (image == null) throw const FormatException('Unreadable image.');

    final orientation = image.exif.imageIfd.orientation;
    var page = orientation != null && orientation != 1
        ? img.bakeOrientation(image)
        : image;
    const maxSide = 3200;
    if (page.width > maxSide || page.height > maxSide) {
      final scale =
          maxSide / (page.width > page.height ? page.width : page.height);
      page = img.copyResize(
        page,
        width: (page.width * scale).round().clamp(1, maxSide),
        height: (page.height * scale).round().clamp(1, maxSide),
        interpolation: img.Interpolation.average,
      );
    }
    if (page.hasAlpha) {
      final white = img.Image(
        width: page.width,
        height: page.height,
        numChannels: 3,
      );
      img.fill(white, color: img.ColorRgb8(255, 255, 255));
      page = img.compositeImage(white, page);
    }
    jpegPages.add(img.encodeJpg(page, quality: 92));
  }
  return buildJpegPdf(jpegPages);
}
