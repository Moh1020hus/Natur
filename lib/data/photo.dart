import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import 'repository.dart';

const _maxEdge = 1200;

/// Öffnet Kamera oder Galerie. Null, wenn nichts gewählt wurde.
Future<Uint8List?> pickPhoto(ImageSource source) async {
  final XFile? file;
  try {
    file = await ImagePicker().pickImage(
      source: source,
      maxWidth: _maxEdge.toDouble(),
      maxHeight: _maxEdge.toDouble(),
      imageQuality: 85,
    );
  } on Exception {
    throw const AppException('Kein Zugriff auf Kamera oder Fotos.');
  }
  if (file == null) return null;
  return compute(preparePhoto, await file.readAsBytes());
}

/// Verkleinert das Bild und kodiert es neu. Dabei gehen alle Metadaten verloren,
/// auch der Aufnahmeort, den Handys in Fotos speichern.
Uint8List preparePhoto(Uint8List source) {
  final img.Image? decoded;
  try {
    decoded = img.decodeImage(source);
  } on Exception {
    throw const AppException('Das Bild konnte nicht gelesen werden.');
  }
  if (decoded == null) throw const AppException('Das Bild konnte nicht gelesen werden.');
  var image = img.bakeOrientation(decoded);
  if (image.width > _maxEdge || image.height > _maxEdge) {
    image = image.width >= image.height
        ? img.copyResize(image, width: _maxEdge)
        : img.copyResize(image, height: _maxEdge);
  }
  image
    ..exif = img.ExifData()
    ..iccProfile = null
    ..textData = null;
  return img.encodeJpg(image, quality: 80);
}
