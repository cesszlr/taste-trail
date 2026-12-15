import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Raised when the OS denies camera or photo library access.
class PhotoPermissionDeniedException implements Exception {
  const PhotoPermissionDeniedException(this.sourceLabel);

  final String sourceLabel;

  @override
  String toString() => 'PhotoPermissionDeniedException($sourceLabel)';
}

/// Abstraction for picking and persisting shop photos locally.
abstract interface class PhotoStorageService {
  Future<String?> pickFromCamera();

  Future<List<String>> pickFromGallery({int maxCount = 3});
}

/// Persists camera/gallery photos into the app's documents directory.
class LocalPhotoStorageService implements PhotoStorageService {
  LocalPhotoStorageService({ImagePicker? picker, Uuid? uuid})
      : _picker = picker ?? ImagePicker(),
        _uuid = uuid ?? const Uuid();

  final ImagePicker _picker;
  final Uuid _uuid;

  @override
  Future<String?> pickFromCamera() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return null;
      return await _persistFile(file);
    } on PlatformException catch (e) {
      if (_isPermissionError(e)) {
        throw const PhotoPermissionDeniedException('相机');
      }
      return null;
    }
  }

  @override
  Future<List<String>> pickFromGallery({int maxCount = 3}) async {
    if (maxCount <= 0) return const <String>[];
    try {
      if (maxCount == 1) {
        final XFile? single = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          imageQuality: 85,
        );
        if (single == null) return const <String>[];
        return <String>[await _persistFile(single)];
      }

      final List<XFile> picked = await _picker.pickMultiImage(
        maxWidth: 1600,
        imageQuality: 85,
        limit: maxCount,
      );
      if (picked.isEmpty) return const <String>[];

      final List<String> paths = <String>[];
      for (final XFile file in picked.take(maxCount)) {
        paths.add(await _persistFile(file));
      }
      return paths;
    } on PlatformException catch (e) {
      if (_isPermissionError(e)) {
        throw const PhotoPermissionDeniedException('相册');
      }
      return const <String>[];
    }
  }

  static bool _isPermissionError(PlatformException e) {
    final String code = e.code.toLowerCase();
    return code.contains('denied') || code.contains('permission');
  }

  Future<String> _persistFile(XFile source) async {
    final Directory docsDir = await getApplicationDocumentsDirectory();
    final Directory photoDir = Directory('${docsDir.path}/shop_photos');
    if (!photoDir.existsSync()) {
      await photoDir.create(recursive: true);
    }

    final String ext = _extractExtension(source.path);
    final String destPath = '${photoDir.path}/${_uuid.v4()}$ext';
    await File(source.path).copy(destPath);
    return destPath;
  }

  static String _extractExtension(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return '.jpg';
    final String ext = path.substring(dot).toLowerCase();
    if (ext.length > 6 || ext.contains('/') || ext.contains('\\')) {
      return '.jpg';
    }
    return ext;
  }
}

final Provider<PhotoStorageService> photoStorageServiceProvider =
    Provider<PhotoStorageService>((Ref ref) => LocalPhotoStorageService());
