enum FileBookmarkSide { local, remote }

class FileBookmark {
  const FileBookmark({
    required this.id,
    required this.profileId,
    required this.side,
    required this.label,
    required this.location,
  });

  final String id;
  final String? profileId;
  final FileBookmarkSide side;
  final String label;
  final String location;
}
