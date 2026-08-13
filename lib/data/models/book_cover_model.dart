import 'package:hive/hive.dart';

/// Title fonts allowed on notebook covers (PLAN.md Section 2 - BookCoverModel).
const List<String> kCoverTitleFonts = <String>['Mali', 'Itim', 'Charm'];

/// Banner styles for the cover (Phase 2 renders these).
const List<String> kCoverBannerStyles = <String>['none', 'top', 'bottom', 'center'];

/// Texture keys rendered procedurally by BookCover3D (Phase 2).
const List<String> kCoverTextureIds = <String>['none', 'kraft', 'linen', 'blackboard'];

/// TypeID 12 - 3D book cover configuration (PLAN.md Section 2).
///
/// The Phase 2 bookshelf renders covers as 3 layers + a soft shadow
/// (0 8px 24px) driven by these values.
@HiveType(typeId: 12)
class BookCoverModel {
  /// Texture key: 'kraft', 'linen', 'blackboard' or 'none'.
  @HiveField(0)
  final String textureId;

  /// ARGB base color of the cover paper.
  @HiveField(1)
  final int baseColor;

  /// One of [kCoverTitleFonts]: 'Mali', 'Itim' or 'Charm'.
  @HiveField(2)
  final String titleFont;

  /// One of [kCoverBannerStyles]: 'none', 'top', 'bottom', 'center'.
  @HiveField(3)
  final String bannerStyle;

  /// Sticker ids placed on the cover (Phase 6 sticker packs).
  @HiveField(4)
  final List<String> stickerIdsOnCover;

  const BookCoverModel({
    required this.textureId,
    required this.baseColor,
    required this.titleFont,
    required this.bannerStyle,
    required this.stickerIdsOnCover,
  });

  /// Default kraft-paper cover in warm cream with a Mali title.
  factory BookCoverModel.defaults() => const BookCoverModel(
        textureId: 'kraft',
        baseColor: 0xFFF5EFE6,
        titleFont: 'Mali',
        bannerStyle: 'none',
        stickerIdsOnCover: <String>[],
      );

  BookCoverModel copyWith({
    String? textureId,
    int? baseColor,
    String? titleFont,
    String? bannerStyle,
    List<String>? stickerIdsOnCover,
  }) =>
      BookCoverModel(
        textureId: textureId ?? this.textureId,
        baseColor: baseColor ?? this.baseColor,
        titleFont: titleFont ?? this.titleFont,
        bannerStyle: bannerStyle ?? this.bannerStyle,
        stickerIdsOnCover: stickerIdsOnCover ?? this.stickerIdsOnCover,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'textureId': textureId,
        'baseColor': baseColor,
        'titleFont': titleFont,
        'bannerStyle': bannerStyle,
        'stickerIdsOnCover': stickerIdsOnCover,
      };

  factory BookCoverModel.fromJson(Map<String, dynamic> json) => BookCoverModel(
        textureId: json['textureId'] as String? ?? 'kraft',
        baseColor: json['baseColor'] as int? ?? 0xFFF5EFE6,
        titleFont: json['titleFont'] as String? ?? 'Mali',
        bannerStyle: json['bannerStyle'] as String? ?? 'none',
        stickerIdsOnCover: ((json['stickerIdsOnCover'] as List?) ?? const []).cast<String>(),
      );

  @override
  String toString() =>
      'BookCoverModel(texture:$textureId, #${baseColor.toRadixString(16)}, font:$titleFont)';
}

/// TypeAdapter for [BookCoverModel] - TypeID 12 (PLAN.md Section 2 registry).
class BookCoverModelAdapter extends TypeAdapter<BookCoverModel> {
  @override
  final int typeId = 12;

  @override
  BookCoverModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return BookCoverModel(
      textureId: fields[0] as String? ?? 'kraft',
      baseColor: fields[1] as int? ?? 0xFFF5EFE6,
      titleFont: fields[2] as String? ?? 'Mali',
      bannerStyle: fields[3] as String? ?? 'none',
      stickerIdsOnCover: (fields[4] as List?)?.cast<String>() ?? <String>[],
    );
  }

  @override
  void write(BinaryWriter writer, BookCoverModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.textureId)
      ..writeByte(1)
      ..write(obj.baseColor)
      ..writeByte(2)
      ..write(obj.titleFont)
      ..writeByte(3)
      ..write(obj.bannerStyle)
      ..writeByte(4)
      ..write(obj.stickerIdsOnCover);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is BookCoverModelAdapter && other.typeId == typeId;
}
