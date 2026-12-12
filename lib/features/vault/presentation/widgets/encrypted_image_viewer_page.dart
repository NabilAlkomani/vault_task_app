import 'dart:typed_data';

import 'package:flutter/material.dart';

class EncryptedImageViewerPage extends StatelessWidget {
  final String title;
  final Uint8List imageBytes;

  const EncryptedImageViewerPage({
    super.key,
    required this.title,
    required this.imageBytes,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title, overflow: TextOverflow.ellipsis),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.memory(
            imageBytes,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Text(
              'تعذر عرض الصورة',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}
