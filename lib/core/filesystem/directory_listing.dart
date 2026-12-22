import 'file_entry.dart';

class DirectoryListing {
  const DirectoryListing({
    required this.path,
    required this.entries,
    required this.loadedAt,
  });

  final String path;
  final List<FileEntry> entries;
  final DateTime loadedAt;
}
