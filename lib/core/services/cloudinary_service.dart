import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class CloudinaryService {
  static String get cloudName => dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? 'i53dgy9l';
  static String get uploadPreset => dotenv.env['CLOUDINARY_UPLOAD_PRESET'] ?? 'quickpos_preset';
  static String get folder => dotenv.env['CLOUDINARY_FOLDER'] ?? 'quickpos/products';

  static CloudinaryPublic get _cloudinary => CloudinaryPublic(
        cloudName,
        uploadPreset,
        cache: false,
      );

  /// Uploads an image file to Cloudinary and returns the secure WebP image URL.
  /// Supports mobile/desktop file paths as well as raw bytes (for Web platform).
  static Future<String?> uploadProductImage({
    File? imageFile,
    Uint8List? imageBytes,
    String? fileName,
  }) async {
    try {
      CloudinaryResponse response;
      if (kIsWeb && imageBytes != null) {
        response = await _cloudinary.uploadFile(
          CloudinaryFile.fromBytesData(
            imageBytes,
            identifier: fileName ?? 'product_${DateTime.now().millisecondsSinceEpoch}',
            folder: folder,
            resourceType: CloudinaryResourceType.Image,
          ),
        );
      } else if (imageFile != null) {
        response = await _cloudinary.uploadFile(
          CloudinaryFile.fromFile(
            imageFile.path,
            folder: folder,
            resourceType: CloudinaryResourceType.Image,
          ),
        );
      } else {
        throw Exception('No image file or bytes provided for Cloudinary upload.');
      }
      return response.secureUrl;
    } catch (e) {
      debugPrint('Cloudinary upload error: $e');
      return null;
    }
  }
}
