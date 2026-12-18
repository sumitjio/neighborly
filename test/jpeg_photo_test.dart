import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:neighborly/core/media/jpeg_photo.dart';

void main() {
  test('converts a large image to a bounded JPEG without resizing up', () {
    final source = image.Image(width: 1200, height: 720, numChannels: 4);
    final photo = image.decodeJpg(
      jpegPhoto(image.encodePng(source), maxDimension: 640),
    );
    expect(photo, isNotNull);
    expect(photo!.width, 640);
    expect(photo.height, 384);

    final small = image.Image(width: 80, height: 65);
    final retained = image.decodeJpg(
      jpegPhoto(image.encodePng(small), maxDimension: 640),
    );
    expect(retained!.width, 80);
    expect(retained.height, 65);
  });

  test('rejects bytes that are not an image', () {
    expect(
      () => jpegPhoto(
        image.encodePng(image.Image(width: 1, height: 1)).sublist(0, 3),
        maxDimension: 640,
      ),
      throwsFormatException,
    );
  });
}
