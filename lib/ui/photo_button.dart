import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/photo.dart';
import '../data/repository.dart';
import 'common.dart';

/// Fragt nach Kamera oder Galerie und liefert das aufbereitete Foto.
class PhotoButton extends StatefulWidget {
  const PhotoButton({super.key, required this.onPhoto});
  final Future<void> Function(Uint8List jpeg) onPhoto;
  @override
  State<PhotoButton> createState() => _PhotoButtonState();
}

class _PhotoButtonState extends State<PhotoButton> {
  bool _busy = false;

  Future<void> _pick(ImageSource source) async {
    setState(() => _busy = true);
    try {
      final photo = await pickPhoto(source);
      if (photo != null) await widget.onPhoto(photo);
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      MenuItemButton(
        leadingIcon: const Icon(Icons.photo_camera_outlined),
        onPressed: () => _pick(ImageSource.camera),
        child: const Text('Foto aufnehmen'),
      ),
      MenuItemButton(
        leadingIcon: const Icon(Icons.photo_library_outlined),
        onPressed: () => _pick(ImageSource.gallery),
        child: const Text('Aus Galerie wählen'),
      ),
    ],
    builder: (context, menu, _) => FilledButton.tonalIcon(
      onPressed: _busy ? null : () => menu.isOpen ? menu.close() : menu.open(),
      icon: const Icon(Icons.add_a_photo_outlined),
      label: Text(_busy ? 'Foto wird verarbeitet …' : 'Foto hinzufügen'),
    ),
  );
}
