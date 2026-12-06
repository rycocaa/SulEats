import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Max stored size for a community post photo (Firestore doc limit is 1 MB).
const int maxPostPhotoBytes = 100 * 1024;

/// Resizes and re-encodes a picked image as a JPEG of at most
/// [maxPostPhotoBytes], keeping its aspect ratio.
Uint8List compressPostPhoto(Uint8List bytes) {
  if (bytes.isEmpty) throw Exception('The selected image is empty.');
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw Exception('Invalid or unsupported image format.');
  }
  var image = img.bakeOrientation(decoded);
  for (final width in const [720, 600, 480, 360]) {
    final resized = image.width > width
        ? img.copyResize(
            image,
            width: width,
            interpolation: img.Interpolation.average,
          )
        : image;
    for (var quality = 80; quality >= 35; quality -= 5) {
      final out = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
      if (out.length <= maxPostPhotoBytes) return out;
    }
  }
  throw Exception('Photo is too large. Please select another image.');
}
