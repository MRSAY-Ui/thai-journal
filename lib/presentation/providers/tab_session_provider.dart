import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/hive_service.dart';
import '../../data/models/tab_session_model.dart';

/// Persists the multi-tab state to Hive (PLAN.md Section 2 - tabSessionProvider).
final tabSessionRepositoryProvider = Provider<TabSessionRepository>((ref) {
  return TabSessionRepository();
});

class TabSessionRepository {
  static const String _key = 'current';

  TabSessionModel load() => HiveService.tabSessionBox.get(_key) ?? TabSessionModel.empty();

  Future<void> save(TabSessionModel session) =>
      HiveService.tabSessionBox.put(_key, session);
}

/// GoodNotes-style multi-tab top bar state (PLAN.md Phase 5 - 40px bar).
class TabSessionNotifier extends StateNotifier<TabSessionModel> {
  TabSessionNotifier(this._repo) : super(TabSessionModel.empty()) {
    _load();
  }

  final TabSessionRepository _repo;

  Future<void> _load() async {
    state = _repo.load();
  }

  /// Opens a notebook in a new tab (or focuses it when already open).
  Future<void> open(String notebookId, {int pageIndex = 0}) async {
    final List<String> ids = List<String>.of(state.openNotebookIds);
    if (!ids.contains(notebookId)) ids.add(notebookId);
    state = TabSessionModel(
      openNotebookIds: ids,
      activeNotebookId: notebookId,
      activePageIndex: pageIndex,
    );
    await _repo.save(state);
  }

  Future<void> switchTo(String notebookId) async {
    state = TabSessionModel(
      openNotebookIds: state.openNotebookIds,
      activeNotebookId: notebookId,
      activePageIndex: state.activePageIndex,
    );
    await _repo.save(state);
  }

  Future<void> closeTab(String notebookId) async {
    final List<String> ids = List<String>.of(state.openNotebookIds)..remove(notebookId);
    String? active = state.activeNotebookId;
    if (active == notebookId) {
      active = ids.isEmpty ? null : ids.last;
    }
    state = TabSessionModel(
      openNotebookIds: ids,
      activeNotebookId: active,
      activePageIndex: 0,
    );
    await _repo.save(state);
  }

  Future<void> setActivePage(int index) async {
    state = TabSessionModel(
      openNotebookIds: state.openNotebookIds,
      activeNotebookId: state.activeNotebookId,
      activePageIndex: index,
    );
    await _repo.save(state);
  }

  Future<void> clear() async {
    state = TabSessionModel.empty();
    await _repo.save(state);
  }
}

final tabSessionProvider = StateNotifierProvider<TabSessionNotifier, TabSessionModel>(
  (ref) => TabSessionNotifier(ref.watch(tabSessionRepositoryProvider)),
);
