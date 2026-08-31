import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';

class FullscreenImageScreen extends StatelessWidget {
  final File? imageFile;
  final String? imageUrl;
  final VoidCallback onEditPressed;

  const FullscreenImageScreen({
    super.key,
    this.imageFile,
    this.imageUrl,
    required this.onEditPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            tooltip: isArabic ? 'تعديل الصورة' : 'Edit Image',
            onPressed: () {
              Navigator.pop(context);
              onEditPressed();
            },
          ),
        ],
      ),
      body: Center(
        child: Hero(
          tag: 'profile_image_hero',
          child: InteractiveViewer(
            panEnabled: true,
            minScale: 0.5,
            maxScale: 4.0,
            child: imageFile != null
                ? Image.file(imageFile!, fit: BoxFit.contain)
                : (imageUrl != null && imageUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl!,
                        fit: BoxFit.contain,
                        placeholder: (context, url) => const CircularProgressIndicator(color: Colors.white),
                        errorWidget: (context, url, error) => const Icon(Icons.error, color: Colors.white, size: 50),
                      )
                    : const Icon(Icons.person, color: Colors.white, size: 100)),
          ),
        ),
      ),
    );
  }
}
