import 'zip_downloader_native.dart'
if (dart.library.html) 'zip_downloader_web.dart' as zip_impl;

import '../models/virtual_file.dart';

class ZipDownloader {
  static Future<String> createZip(List<VirtualFile> files, String projectName) =>
      zip_impl.createZip(files, projectName);
}