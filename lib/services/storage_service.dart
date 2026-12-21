import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../config/app_config.dart';

class StorageService {
  final SupabaseClient _client = SupabaseConfig.client;

  /// Uploads a bill image or document bytes to user's private folder: user_id/record_id/timestamp.ext
  Future<String> uploadFileBytes({
    required Uint8List bytes,
    required String fileName,
    required String userId,
    required String recordId,
    String folderPrefix = '',
  }) async {
    final fileExtension = fileName.contains('.') ? fileName.split('.').last : 'jpg';
    final cleanExtension = fileExtension.isNotEmpty ? fileExtension.toLowerCase() : 'jpg';
    final targetFileName = '${DateTime.now().millisecondsSinceEpoch}.$cleanExtension';
    final subFolder = folderPrefix.isNotEmpty ? '$folderPrefix/$recordId' : recordId;
    final storagePath = '$userId/$subFolder/$targetFileName';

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

  /// Backward-compatible wrapper for bill image uploads
  Future<String> uploadBillImageBytes({
    required Uint8List bytes,
    required String fileName,
    required String userId,
    required String billId,
  }) {
    return uploadFileBytes(
      bytes: bytes,
      fileName: fileName,
      userId: userId,
      recordId: billId,
    );
  }

  /// Generates a secure URL (signed or public fallback) to display private bill images or PDFs
  Future<String> getSignedUrl(String? storagePath, {int expiresInSeconds = 3600}) async {
    if (storagePath == null || storagePath.isEmpty) return '';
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

  /// Deletes a stored image or document safely
  Future<void> deleteImage(String? storagePath) async {
    if (storagePath == null || storagePath.isEmpty) return;
    try {
      await _client.storage
          .from(AppConfig.billImagesBucket)
          .remove([storagePath]);
    } catch (_) {}
  }
}
