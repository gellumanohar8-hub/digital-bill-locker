import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../config/app_config.dart';

class StorageService {
  final SupabaseClient _client = SupabaseConfig.client;

  /// Uploads bill image bytes (works on Android, iOS, and Web)
  Future<String> uploadBillImageBytes({
    required Uint8List bytes,
    required String fileName,
    required String userId,
    required String billId,
  }) async {
    final fileExtension = fileName.split('.').last;
    final cleanExtension = fileExtension.isNotEmpty ? fileExtension : 'jpg';
    final targetFileName = '${DateTime.now().millisecondsSinceEpoch}.$cleanExtension';
    final storagePath = '$userId/$billId/$targetFileName';

    await _client.storage.from(AppConfig.billImagesBucket).uploadBinary(
      storagePath,
      bytes,
      fileOptions: const FileOptions(
        cacheControl: '3600',
        upsert: true,
      ),
    );

    return storagePath;
  }

  /// Generates a secure URL (signed or public) to display bill images
  Future<String> getSignedUrl(String storagePath, {int expiresInSeconds = 3600}) async {
    if (storagePath.isEmpty) return '';
    try {
      final signedUrl = await _client.storage
          .from(AppConfig.billImagesBucket)
          .createSignedUrl(storagePath, expiresInSeconds);
      if (signedUrl.isNotEmpty) return signedUrl;
    } catch (_) {}

    try {
      return _client.storage
          .from(AppConfig.billImagesBucket)
          .getPublicUrl(storagePath);
    } catch (_) {
      return '';
    }
  }

  /// Deletes an image from storage
  Future<void> deleteImage(String storagePath) async {
    if (storagePath.isEmpty) return;
    try {
      await _client.storage
          .from(AppConfig.billImagesBucket)
          .remove([storagePath]);
    } catch (_) {}
  }
}
