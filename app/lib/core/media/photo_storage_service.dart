import 'dart:io';

import 'package:dio/dio.dart';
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

  Future<List<String>> downloadRemotePhotos(
    List<String> urls, {
    int maxCount = 3,
  });
}

/// Persists camera/gallery/remote photos into the app's documents directory.
class LocalPhotoStorageService implements PhotoStorageService {
  LocalPhotoStorageService({
    ImagePicker? picker,
    Uuid? uuid,
    Dio? dio,
    Future<Directory> Function()? documentsDirectoryProvider,
  }) : _picker = picker ?? ImagePicker(),
       _uuid = uuid ?? const Uuid(),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 6),
               receiveTimeout: const Duration(seconds: 10),
             ),
           ),
       _documentsDirectoryProvider =
           documentsDirectoryProvider ?? getApplicationDocumentsDirectory;

  final ImagePicker _picker;
  final Uuid _uuid;
  final Dio _dio;
  final Future<Directory> Function() _documentsDirectoryProvider;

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

  @override
  Future<List<String>> downloadRemotePhotos(
    List<String> urls, {
    int maxCount = 3,
  }) async {
    if (maxCount <= 0 || urls.isEmpty) return const <String>[];

    final List<String> candidates = <String>[];
    for (final String raw in urls) {
      final String trimmed = raw.trim();
      final Uri? parsed = Uri.tryParse(trimmed);
      if (parsed == null ||
          (parsed.scheme != 'http' && parsed.scheme != 'https')) {
        continue;
      }
      if (!candidates.contains(trimmed)) {
        candidates.add(trimmed);
      }
    }
    if (candidates.isEmpty) return const <String>[];

    final Directory photoDir = await _ensurePhotoDirectory();
    final List<String> initialBatch =
        candidates.take(maxCount).toList(growable: false);
    final List<String?> initialResults = await Future.wait<String?>(
      initialBatch.map((String url) => _downloadSinglePhoto(url, photoDir)),
    );

    final List<String> saved = <String>[
      for (final String? path in initialResults) ?path,
    ];

    if (saved.length < maxCount && candidates.length > initialBatch.length) {
      for (final String url in candidates.skip(initialBatch.length)) {
        if (saved.length >= maxCount) break;
        final String? path = await _downloadSinglePhoto(url, photoDir);
        if (path != null) {
          saved.add(path);
        }
      }
    }

    return saved;
  }

  Future<String?> _downloadSinglePhoto(String url, Directory photoDir) async {
    try {
      final Response<List<int>> res = await _dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
        ),
      );
      final List<int>? bytes = res.data;
      if (res.statusCode != 200 || bytes == null || bytes.isEmpty) {
        return null;
      }

      final String contentType =
          res.headers.value(Headers.contentTypeHeader)?.toLowerCase() ?? '';
      if (contentType.isNotEmpty &&
          !contentType.startsWith('image/') &&
          !contentType.contains('octet-stream')) {
        return null;
      }

      final String ext = _resolveRemoteExtension(url, contentType);
      final String destPath = '${photoDir.path}/${_uuid.v4()}$ext';
      await File(destPath).writeAsBytes(bytes, flush: true);
      return destPath;
    } on Object {
      return null;
    }
  }

  static bool _isPermissionError(PlatformException e) {
    final String code = e.code.toLowerCase();
    return code.contains('denied') || code.contains('permission');
  }

  Future<Directory> _ensurePhotoDirectory() async {
    final Directory docsDir = await _documentsDirectoryProvider();
    final Directory photoDir = Directory('${docsDir.path}/shop_photos');
    if (!photoDir.existsSync()) {
      await photoDir.create(recursive: true);
    }
    return photoDir;
  }

  Future<String> _persistFile(XFile source) async {
    final Directory photoDir = await _ensurePhotoDirectory();
    final String ext = _extractExtension(source.path);
    final String destPath = '${photoDir.path}/${_uuid.v4()}$ext';
    await File(source.path).copy(destPath);
    return destPath;
  }

  static String _resolveRemoteExtension(String url, String contentType) {
    if (contentType.contains('png')) return '.png';
    if (contentType.contains('webp')) return '.webp';
    if (contentType.contains('gif')) return '.gif';
    if (contentType.contains('jpeg') || contentType.contains('jpg')) {
      return '.jpg';
    }
    final Uri? parsed = Uri.tryParse(url);
    return _extractExtension(parsed?.path ?? url);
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
