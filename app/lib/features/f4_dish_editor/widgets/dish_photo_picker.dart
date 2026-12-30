import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:lokma/core/widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';

/// The dish photo at the top of the editor: tap to add or change it.
class DishPhotoPicker extends StatelessWidget {
  /// A photo picked now and not saved yet.
  final Uint8List? newPhoto;

  /// The saved photo, if there is one.
  final String? photoUrl;
  final VoidCallback onTap;
  const DishPhotoPicker({
    super.key,
    this.newPhoto,
    this.photoUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget? image;
    if (newPhoto != null) {
      image = Image.memory(newPhoto!, fit: BoxFit.cover);
    } else if (photoUrl != null) {
      image = Image.network(photoUrl!, fit: BoxFit.cover);
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 180,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFFFE8D4),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?image,
            Align(
              alignment: image == null
                  ? Alignment.center
                  : AlignmentDirectional.bottomEnd,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Chip(
                  avatar: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: ChipText(image == null ? l.addPhoto : l.changePhoto),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
