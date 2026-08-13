import 'package:hive/hive.dart';

/// App theme modes (PLAN.md Section 2 - AppSettingsModel.theme).
enum AppThemeMode {
  /// Warm cream canvas #FDF6E3 - the default theme.
  warm,

  /// Pure light theme.
  light,

  /// Dark theme (canvas #1C1C1E).
  dark;

  String get wire => name;

  static AppThemeMode fromWire(String? value) {
    for (final mode in AppThemeMode.values) {
      if (mode.name == value) return mode;
    }
    return AppThemeMode.warm;
  }
}

/// TypeID 6 - Global application settings (PLAN.md Section 2).
///
/// Persisted under a single key in the `settings` Hive box. The default
/// instance enables warm mode (#FDF6E3 canvas), the Sarabun Thai body font,
/// ballpoint as the default pen, haptics on, Thai language, and Buddhist Era
/// (พ.ศ.) dates.
@HiveType(typeId: 6)
class AppSettingsModel {
  /// One of [AppThemeMode] wire values. Default: `warm`.
  @HiveField(0)
  final String themeMode;

  /// Font family name, one of AppConstants.fontFamilyOptions
  /// ('Sarabun', 'Mali', 'Itim', 'Charm'). Default: 'Sarabun'.
  @HiveField(1)
  final String fontFamily;

  /// One of PenType wire values (lib/data/models/stroke_model.dart).
  /// Default: 'ballpoint'.
  @HiveField(2)
  final String defaultPenType;

  @HiveField(3)
  final bool hapticsEnabled;

  /// ISO language code. Default: 'th' (the app UI is 100% Thai).
  @HiveField(4)
  final String language;

  /// When true, dates render as Buddhist Era (พ.ศ. = ค.ศ. + 543).
  @HiveField(5)
  final bool buddhistEraEnabled;

  const AppSettingsModel({
    required this.themeMode,
    required this.fontFamily,
    required this.defaultPenType,
    required this.hapticsEnabled,
    required this.language,
    required this.buddhistEraEnabled,
  });

  AppThemeMode get mode => AppThemeMode.fromWire(themeMode);

  /// Factory defaults per PLAN.md Phase 1: warm #FDF6E3, Sarabun, ballpoint,
  /// haptics on, Thai, Buddhist Era on.
  /// (`'warm'` is the literal wire value of [AppThemeMode.warm].)
  factory AppSettingsModel.defaults() => const AppSettingsModel(
        themeMode: 'warm',
        fontFamily: 'Sarabun',
        defaultPenType: 'ballpoint',
        hapticsEnabled: true,
        language: 'th',
        buddhistEraEnabled: true,
      );

  AppSettingsModel copyWith({
    String? themeMode,
    String? fontFamily,
    String? defaultPenType,
    bool? hapticsEnabled,
    String? language,
    bool? buddhistEraEnabled,
  }) =>
      AppSettingsModel(
        themeMode: themeMode ?? this.themeMode,
        fontFamily: fontFamily ?? this.fontFamily,
        defaultPenType: defaultPenType ?? this.defaultPenType,
        hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
        language: language ?? this.language,
        buddhistEraEnabled: buddhistEraEnabled ?? this.buddhistEraEnabled,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'themeMode': themeMode,
        'fontFamily': fontFamily,
        'defaultPenType': defaultPenType,
        'hapticsEnabled': hapticsEnabled,
        'language': language,
        'buddhistEraEnabled': buddhistEraEnabled,
      };

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) => AppSettingsModel(
        themeMode: json['themeMode'] as String? ?? AppThemeMode.warm.wire,
        fontFamily: json['fontFamily'] as String? ?? 'Sarabun',
        defaultPenType: json['defaultPenType'] as String? ?? 'ballpoint',
        hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
        language: json['language'] as String? ?? 'th',
        buddhistEraEnabled: json['buddhistEraEnabled'] as bool? ?? true,
      );

  @override
  String toString() =>
      'AppSettingsModel(theme:$themeMode, font:$fontFamily, pen:$defaultPenType, '
      'haptics:$hapticsEnabled, lang:$language, be:$buddhistEraEnabled)';
}

/// TypeAdapter for [AppSettingsModel] - TypeID 6 (PLAN.md Section 2 registry).
class AppSettingsModelAdapter extends TypeAdapter<AppSettingsModel> {
  @override
  final int typeId = 6;

  @override
  AppSettingsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AppSettingsModel(
      themeMode: fields[0] as String? ?? AppThemeMode.warm.wire,
      fontFamily: fields[1] as String? ?? 'Sarabun',
      defaultPenType: fields[2] as String? ?? 'ballpoint',
      hapticsEnabled: fields[3] as bool? ?? true,
      language: fields[4] as String? ?? 'th',
      buddhistEraEnabled: fields[5] as bool? ?? true,
    );
  }

  @override
  void write(BinaryWriter writer, AppSettingsModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.themeMode)
      ..writeByte(1)
      ..write(obj.fontFamily)
      ..writeByte(2)
      ..write(obj.defaultPenType)
      ..writeByte(3)
      ..write(obj.hapticsEnabled)
      ..writeByte(4)
      ..write(obj.language)
      ..writeByte(5)
      ..write(obj.buddhistEraEnabled);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is AppSettingsModelAdapter && other.typeId == typeId;
}
