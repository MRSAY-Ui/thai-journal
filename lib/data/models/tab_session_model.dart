import 'package:hive/hive.dart';

/// TypeID 13 - GoodNotes-style multi-tab session state (PLAN.md Section 2).
///
/// Persisted so open tabs and the active page survive restarts. Phase 5
/// renders the 40px multi-tab top bar from this model.
@HiveType(typeId: 13)
class TabSessionModel {
  /// Notebook ids currently open as tabs (most recent last).
  @HiveField(0)
  final List<String> openNotebookIds;

  /// The focused tab, or null when no notebook is open.
  @HiveField(1)
  final String? activeNotebookId;

  /// Page index shown inside the active tab.
  @HiveField(2)
  final int activePageIndex;

  const TabSessionModel({
    required this.openNotebookIds,
    required this.activeNotebookId,
    required this.activePageIndex,
  });

  /// Empty session (no open tabs).
  factory TabSessionModel.empty() => const TabSessionModel(
        openNotebookIds: <String>[],
        activeNotebookId: null,
        activePageIndex: 0,
      );

  TabSessionModel copyWith({
    List<String>? openNotebookIds,
    String? Function()? activeNotebookId,
    int? activePageIndex,
  }) =>
      TabSessionModel(
        openNotebookIds: openNotebookIds ?? this.openNotebookIds,
        activeNotebookId: activeNotebookId != null ? activeNotebookId() : this.activeNotebookId,
        activePageIndex: activePageIndex ?? this.activePageIndex,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'openNotebookIds': openNotebookIds,
        'activeNotebookId': activeNotebookId,
        'activePageIndex': activePageIndex,
      };

  factory TabSessionModel.fromJson(Map<String, dynamic> json) => TabSessionModel(
        openNotebookIds: ((json['openNotebookIds'] as List?) ?? const []).cast<String>(),
        activeNotebookId: json['activeNotebookId'] as String?,
        activePageIndex: json['activePageIndex'] as int? ?? 0,
      );

  @override
  String toString() => 'TabSessionModel(${openNotebookIds.length} tabs, '
      'active:$activeNotebookId, page:$activePageIndex)';
}

/// TypeAdapter for [TabSessionModel] - TypeID 13 (PLAN.md Section 2 registry).
class TabSessionModelAdapter extends TypeAdapter<TabSessionModel> {
  @override
  final int typeId = 13;

  @override
  TabSessionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return TabSessionModel(
      openNotebookIds: (fields[0] as List?)?.cast<String>() ?? <String>[],
      activeNotebookId: fields[1] as String?,
      activePageIndex: fields[2] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, TabSessionModel obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.openNotebookIds)
      ..writeByte(1)
      ..write(obj.activeNotebookId)
      ..writeByte(2)
      ..write(obj.activePageIndex);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is TabSessionModelAdapter && other.typeId == typeId;
}
