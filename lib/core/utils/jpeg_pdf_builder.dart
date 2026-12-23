import 'dart:convert';
import 'dart:typed_data';

const double _pageWidth = 595.0;
const double _pageHeight = 842.0;

/// Creates a small, dependency-free PDF containing one JPEG on each page.
///
/// Camera scans are embedded as JPEG streams so the upload stays compact and
/// the existing PDF extraction path can process every captured page.
Uint8List buildJpegPdf(List<Uint8List> pages) {
  if (pages.isEmpty) {
    throw const FormatException('At least one scanned page is required.');
  }

  final output = BytesBuilder(copy: false);
  output.add(ascii.encode('%PDF-1.4\n%LOOPHOLE\n'));
  final objectCount = 2 + pages.length * 3;
  final offsets = List<int>.filled(objectCount + 1, 0);

  void beginObject(int id) {
    offsets[id] = output.length;
    output.add(ascii.encode('$id 0 obj\n'));
  }

  void endObject() => output.add(ascii.encode('\nendobj\n'));

  beginObject(1);
  output.add(ascii.encode('<< /Type /Catalog /Pages 2 0 R >>'));
  endObject();

  final pageReferences = List.generate(
    pages.length,
    (index) => '${3 + index * 3} 0 R',
  ).join(' ');
  beginObject(2);
  output.add(
    ascii.encode(
      '<< /Type /Pages /Kids [$pageReferences] /Count ${pages.length} >>',
    ),
  );
  endObject();

  for (var index = 0; index < pages.length; index++) {
    final page = pages[index];
    final frame = _readJpegFrame(page);
    final pageObject = 3 + index * 3;
    final contentObject = pageObject + 1;
    final imageObject = pageObject + 2;

    final widthScale = _pageWidth / frame.width;
    final heightScale = _pageHeight / frame.height;
    final scale = widthScale < heightScale ? widthScale : heightScale;
    final drawWidth = frame.width * scale;
    final drawHeight = frame.height * scale;
    final left = (_pageWidth - drawWidth) / 2;
    final bottom = (_pageHeight - drawHeight) / 2;
    final content = ascii.encode(
      'q ${_number(drawWidth)} 0 0 ${_number(drawHeight)} '
      '${_number(left)} ${_number(bottom)} cm /Im0 Do Q',
    );

    beginObject(pageObject);
    output.add(
      ascii.encode(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $_pageWidth $_pageHeight] '
        '/Resources << /XObject << /Im0 $imageObject 0 R >> >> '
        '/Contents $contentObject 0 R >>',
      ),
    );
    endObject();

    beginObject(contentObject);
    output.add(ascii.encode('<< /Length ${content.length} >>\nstream\n'));
    output.add(content);
    output.add(ascii.encode('\nendstream'));
    endObject();

    beginObject(imageObject);
    output.add(
      ascii.encode(
        '<< /Type /XObject /Subtype /Image /Width ${frame.width} '
        '/Height ${frame.height} /ColorSpace ${frame.colorSpace} '
        '/BitsPerComponent 8 /Filter /DCTDecode /Length ${page.length} >>\nstream\n',
      ),
    );
    output.add(page);
    output.add(ascii.encode('\nendstream'));
    endObject();
  }

  final crossReferenceOffset = output.length;
  output.add(ascii.encode('xref\n0 ${objectCount + 1}\n'));
  output.add(ascii.encode('0000000000 65535 f \n'));
  for (var id = 1; id <= objectCount; id++) {
    output.add(
      ascii.encode('${offsets[id].toString().padLeft(10, '0')} 00000 n \n'),
    );
  }
  output.add(
    ascii.encode(
      'trailer\n<< /Size ${objectCount + 1} /Root 1 0 R >>\n'
      'startxref\n$crossReferenceOffset\n%%EOF\n',
    ),
  );
  return output.takeBytes();
}

String _number(double value) =>
    value.toStringAsFixed(3).replaceFirst(RegExp(r'\.000$'), '');

_JpegFrame _readJpegFrame(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xff || bytes[1] != 0xd8) {
    throw const FormatException('The camera image is not a JPEG file.');
  }

  var offset = 2;
  while (offset + 3 < bytes.length) {
    while (offset < bytes.length && bytes[offset] != 0xff) {
      offset++;
    }
    while (offset < bytes.length && bytes[offset] == 0xff) {
      offset++;
    }
    if (offset >= bytes.length) break;

    final marker = bytes[offset++];
    if (marker == 0xd9 || marker == 0xda) break;
    if ((marker >= 0xd0 && marker <= 0xd7) || marker == 0x01) continue;
    if (offset + 1 >= bytes.length) break;

    final segmentLength = (bytes[offset] << 8) | bytes[offset + 1];
    if (segmentLength < 2 || offset + segmentLength > bytes.length) break;
    if (_isStartOfFrame(marker) && segmentLength >= 8) {
      final height = (bytes[offset + 3] << 8) | bytes[offset + 4];
      final width = (bytes[offset + 5] << 8) | bytes[offset + 6];
      final components = bytes[offset + 7];
      final colorSpace = switch (components) {
        1 => '/DeviceGray',
        3 => '/DeviceRGB',
        4 => '/DeviceCMYK',
        _ => throw const FormatException(
          'Unsupported camera image colorspace.',
        ),
      };
      if (width <= 0 || height <= 0) break;
      return _JpegFrame(width, height, colorSpace);
    }
    offset += segmentLength;
  }

  throw const FormatException('The camera image has no readable JPEG frame.');
}

bool _isStartOfFrame(int marker) =>
    marker == 0xc0 ||
    marker == 0xc1 ||
    marker == 0xc2 ||
    marker == 0xc3 ||
    marker == 0xc5 ||
    marker == 0xc6 ||
    marker == 0xc7 ||
    marker == 0xc9 ||
    marker == 0xca ||
    marker == 0xcb ||
    marker == 0xcd ||
    marker == 0xce ||
    marker == 0xcf;

class _JpegFrame {
  const _JpegFrame(this.width, this.height, this.colorSpace);

  final int width;
  final int height;
  final String colorSpace;
}
