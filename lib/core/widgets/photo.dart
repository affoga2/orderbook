import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'common.dart';

/// Where photos are kept; set in main(). The database stores file names only,
/// so photos still resolve after a restore on another phone.
final photoFolderProvider = Provider<Directory>((ref) => throw UnimplementedError());

class PhotoThumb extends ConsumerWidget {
  const PhotoThumb(this.photo, {super.key, required this.fallback, this.size = 48});

  final String? photo;
  final IconData fallback;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colors.surfaceContainerHighest,
      child: Icon(fallback, color: colors.onSurfaceVariant, size: size / 2),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox.square(
        dimension: size,
        child: photo == null
            ? placeholder
            : Image.file(
                File('${ref.watch(photoFolderProvider).path}/$photo'),
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}

/// Lets the user take, choose or remove a photo while editing.
class PhotoField extends ConsumerWidget {
  const PhotoField({
    super.key,
    required this.photo,
    required this.fallback,
    required this.onChanged,
  });

  final String? photo;
  final IconData fallback;
  final ValueChanged<String?> onChanged;

  // shortcut: replaced photos stay on disk, clean up if storage becomes a complaint
  Future<void> _pick(BuildContext context, WidgetRef ref, ImageSource source) async {
    try {
      final image = await ImagePicker()
          .pickImage(source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 80);
      if (image == null) return;
      final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
      await image.saveTo('${ref.read(photoFolderProvider).path}/$name');
      onChanged(name);
    } catch (_) {
      if (context.mounted) showMessage(context, "Couldn't add that photo. Try another one.");
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(children: [
        PhotoThumb(photo, fallback: fallback, size: 88),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Take photo',
          icon: const Icon(Icons.photo_camera_outlined),
          onPressed: () => _pick(context, ref, ImageSource.camera),
        ),
        IconButton(
          tooltip: 'Choose from gallery',
          icon: const Icon(Icons.photo_library_outlined),
          onPressed: () => _pick(context, ref, ImageSource.gallery),
        ),
        if (photo != null)
          IconButton(
            tooltip: 'Remove photo',
            icon: const Icon(Icons.close),
            onPressed: () => onChanged(null),
          ),
      ]);
}
