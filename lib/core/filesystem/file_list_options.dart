enum FileSortField { name, size, modifiedAt, type }

class FileListOptions {
  const FileListOptions({
    this.showHidden = false,
    this.query = '',
    this.sortField = FileSortField.name,
    this.ascending = true,
  });

  final bool showHidden;
  final String query;
  final FileSortField sortField;
  final bool ascending;

  FileListOptions copyWith({
    bool? showHidden,
    String? query,
    FileSortField? sortField,
    bool? ascending,
  }) {
    return FileListOptions(
      showHidden: showHidden ?? this.showHidden,
      query: query ?? this.query,
      sortField: sortField ?? this.sortField,
      ascending: ascending ?? this.ascending,
    );
  }
}
