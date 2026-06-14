class SavedSignature {

  const SavedSignature({

    required this.id,

    required this.filePath,

    required this.createdAt,

    this.label,

    this.isEncrypted = false,

    this.encryptedPath = '',

  });



  final String id;

  final String filePath;

  final DateTime createdAt;

  final String? label;

  final bool isEncrypted;

  final String encryptedPath;



  String get effectiveStoragePath {

    if (isEncrypted && encryptedPath.isNotEmpty) return encryptedPath;

    return filePath;

  }

}

