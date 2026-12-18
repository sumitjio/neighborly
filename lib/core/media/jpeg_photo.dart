import 'dart:typed_data';

import 'package:image/image.dart' as image;

Uint8List jpegPhoto(Uint8List bytes, {required int maxDimension}) {
  final decoder = image.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null || info.width * info.height > 16000000) {
    throw const FormatException('Choose a photo up to 16 megapixels.');
  }
  final decoded = decoder?.decodeFrame(0);
  if (decoded == null) {
    throw const FormatException('Choose a JPEG, PNG, or WebP photo.');
  }
  final oriented = image.bakeOrientation(decoded);
  final resized =
      oriented.width <= maxDimension && oriented.height <= maxDimension
      ? oriented
      : image.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? maxDimension : null,
          height: oriented.height > oriented.width ? maxDimension : null,
          interpolation: image.Interpolation.average,
        );
  final pixels = resized.convert(numChannels: 3, noAnimation: true)
    ..exif = image.ExifData()
    ..iccProfile = null
    ..textData = null;
  return image.encodeJpg(pixels, quality: 83);
}
