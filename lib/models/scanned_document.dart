class ScannedDocument {

  ScannedDocument({

    required this.id,

    required this.name,

    required this.filePath,

    required this.createdAt,

    required this.pageCount,

    required this.fileSizeBytes,

    this.pageImagePaths = const [],

    this.isEncrypted = false,

    this.storageType = 'pdf',

    this.encryptedPath = '',

    this.originalExtension,

    this.lastOpenedAt,

  });



  final String id;

  String name;

  String filePath;

  final DateTime createdAt;

  final int pageCount;

  final int fileSizeBytes;

  final List<String> pageImagePaths;

  final bool isEncrypted;

  final String storageType;

  final String encryptedPath;

  final String? originalExtension;

  final DateTime? lastOpenedAt;



  bool get hasPageImages => pageImagePaths.isNotEmpty;

  String get effectiveStoragePath {
    if (encryptedPath.isNotEmpty) return encryptedPath;
    return filePath;
  }



  Map<String, dynamic> toJson() {

    return {

      'id': id,

      'name': name,

      'filePath': filePath,

      'createdAt': createdAt.toIso8601String(),

      'pageCount': pageCount,

      'fileSizeBytes': fileSizeBytes,

      'pageImagePaths': pageImagePaths,

      'isEncrypted': isEncrypted,

      'storageType': storageType,

      'encryptedPath': encryptedPath,

      'originalExtension': originalExtension,

      'lastOpenedAt': lastOpenedAt?.toIso8601String(),

    };

  }



  factory ScannedDocument.fromJson(Map<String, dynamic> json) {

    final paths = json['pageImagePaths'];

    final filePath = json['filePath'] as String;

    final isEncrypted = json['isEncrypted'] as bool? ??

        filePath.endsWith('.borascan');

    return ScannedDocument(

      id: json['id'] as String,

      name: json['name'] as String,

      filePath: filePath,

      createdAt: DateTime.parse(json['createdAt'] as String),

      pageCount: json['pageCount'] as int,

      fileSizeBytes: json['fileSizeBytes'] as int,

      pageImagePaths: paths is List

          ? paths.map((e) => e as String).toList()

          : const [],

      isEncrypted: isEncrypted,

      storageType: json['storageType'] as String? ??

          (isEncrypted ? 'borascan' : 'pdf'),

      encryptedPath: json['encryptedPath'] as String? ??

          (isEncrypted ? filePath : ''),

      originalExtension: json['originalExtension'] as String?,

      lastOpenedAt: json['lastOpenedAt'] != null

          ? DateTime.tryParse(json['lastOpenedAt'] as String)

          : null,

    );

  }



  ScannedDocument copyWith({

    String? id,

    String? name,

    String? filePath,

    DateTime? createdAt,

    int? pageCount,

    int? fileSizeBytes,

    List<String>? pageImagePaths,

    bool? isEncrypted,

    String? storageType,

    String? encryptedPath,

    String? originalExtension,

    DateTime? lastOpenedAt,

  }) {

    return ScannedDocument(

      id: id ?? this.id,

      name: name ?? this.name,

      filePath: filePath ?? this.filePath,

      createdAt: createdAt ?? this.createdAt,

      pageCount: pageCount ?? this.pageCount,

      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,

      pageImagePaths: pageImagePaths ?? this.pageImagePaths,

      isEncrypted: isEncrypted ?? this.isEncrypted,

      storageType: storageType ?? this.storageType,

      encryptedPath: encryptedPath ?? this.encryptedPath,

      originalExtension: originalExtension ?? this.originalExtension,

      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,

    );

  }

}

