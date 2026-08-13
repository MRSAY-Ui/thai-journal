import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/services/hive_service.dart';
import '../../../data/models/notebook_model.dart';
import '../../../data/models/page_model.dart';
import '../../../data/models/paper_template_model.dart';
import '../../../data/models/stroke_model.dart';
import '../../providers/bookshelf_provider.dart';
import '../../providers/canvas_provider.dart';
import '../../providers/paper_provider.dart';
import '../../providers/tab_session_provider.dart';
import '../canvas/canvas_screen.dart';
import '../canvas/widgets/paper_painter.dart';
import '../canvas/widgets/stroke_painter.dart';

/// Phase 4 book mode: flips notebook pages with a 350ms page-turn animation
/// (PLAN.md: `cubic(0.32, 0.72, 0, 1)`) and shows page thickness on the side.
///
/// The incoming page rotates in from the spine with perspective + a moving
/// shadow; the current page shows a stack of "page edges" on the right whose
/// depth represents how many pages remain.
class BookModeScreen extends ConsumerStatefulWidget {
  const BookModeScreen({
    super.key,
    required this.notebookId,
  });

  final String notebookId;

  @override
  ConsumerState<BookModeScreen> createState() => _BookModeScreenState();
}

class _BookModeScreenState extends ConsumerState<BookModeScreen>
    with TickerProviderStateMixin {
  late final PageController _pageController;

  /// Animation driving the page-turn flip (350ms, cubic(0.32,0.72,0,1)).
  late final AnimationController _flipController;
  late final Animation<double> _flip;

  int _currentIndex = 0;

  /// Direction of the last flip (+1 forward, -1 backward) - flips the
  /// incoming page from the correct side.
  int _flipDirection = 1;

  /// Whether a flip is mid-animation (tapping is ignored while turning).
  bool _flipping = false;

  @override
  void initState() {
    super.initState();
    final int initial =
        ref.read(tabSessionProvider).activeNotebookId == widget.notebookId
            ? ref.read(tabSessionProvider).activePageIndex
            : 0;
    _currentIndex = initial;
    _pageController = PageController(initialPage: initial);
    _flipController = AnimationController(
      vsync: this,
      duration: AppConstants.pageFlipDuration,
    );
    _flip = CurvedAnimation(
      parent: _flipController,
      curve: const Cubic(0.32, 0.72, 0, 1),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  void _turnTo(int index, int total) {
    if (_flipping) return;
    final int clamped = index.clamp(0, total - 1);
    if (clamped == _currentIndex) return;
    _flipping = true;
    _flipDirection = clamped > _currentIndex ? 1 : -1;
    _currentIndex = clamped;
    ref.read(tabSessionProvider.notifier).setActivePage(clamped);
    _flipController.forward(from: 0).whenComplete(() {
      if (mounted) _flipping = false;
    });
  }

  void _turnPage(int delta, int total) => _turnTo(_currentIndex + delta, total);

  @override
  Widget build(BuildContext context) {
    final bookshelf = ref.watch(bookshelfProvider);
    final NotebookModel? notebook = bookshelf.notebookById(widget.notebookId);
    final l10n = AppLocalizations.of(context);

    if (notebook == null || notebook.pageIds.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.bookshelfTitle)),
        body: const Center(child: Text('—')),
      );
    }

    final List<PageModel> pages = <PageModel>[
      for (final id in notebook.pageIds)
        if (HiveService.pageBox.get(id) != null) HiveService.pageBox.get(id)!,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(notebook.titleTh),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.canvasMode,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _openCanvas(pages[_currentIndex].id),
          ),
          IconButton(
            tooltip: l10n.newPage,
            icon: const Icon(Icons.post_add_outlined),
            onPressed: () async {
              final String pageId =
                  await ref.read(bookshelfProvider.notifier).addPage(widget.notebookId);
              if (pageId.isNotEmpty && mounted) {
                _openCanvas(pageId);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              children: <Widget>[
                // ---- Page thickness stack (right edge) ------------------------
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: _PageThickness(
                    remaining: math.max(0, notebook.pageIds.length - _currentIndex - 1),
                  ),
                ),
                // ---- The flip surface ----------------------------------------
                PageView.builder(
                  controller: _pageController,
                  itemCount: pages.length,
                  onPageChanged: (index) {
                    if (index == _currentIndex) return;
                    _currentIndex = index;
                    ref.read(tabSessionProvider.notifier).setActivePage(index);
                  },
                  itemBuilder: (context, index) {
                    final PageModel page = pages[index];
                    return _FlipPage(
                      animation: _flip,
                      direction: _flipDirection,
                      isIncoming: index == _currentIndex && _flipping,
                      child: _BookPage(
                        pageId: page.id,
                        onTap: () => _openCanvas(page.id),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          // ---- Page navigation footer -----------------------------------------
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  IconButton(
                    tooltip: l10n.undo,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _currentIndex > 0
                        ? () => _turnPage(-1, pages.length)
                        : null,
                  ),
                  Text(
                    l10n.pageCount(_currentIndex + 1, pages.length),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  IconButton(
                    tooltip: l10n.redo,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _currentIndex < pages.length - 1
                        ? () => _turnPage(1, pages.length)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openCanvas(String pageId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CanvasScreen(
          notebookId: widget.notebookId,
          pageId: pageId,
        ),
      ),
    );
  }
}

/// The animated page-turn surface (PLAN.md Phase 4: 350ms cubic flip).
///
/// When [isIncoming] flips true the animation runs from 0..1; the page
/// rotates from the spine (rotateY ~±90°) with perspective and a shadow that
/// sweeps across as it lands.
class _FlipPage extends StatelessWidget {
  const _FlipPage({
    required this.animation,
    required this.direction,
    required this.isIncoming,
    required this.child,
  });

  final Animation<double> animation;
  final int direction;
  final bool isIncoming;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        // Pages that are not the one being flipped stay flat.
        if (!isIncoming) {
          return child;
        }
        final double t = animation.value;
        // rotateY from ~85° to 0 around the spine edge.
        final double angle = (1 - t) * (85 * math.pi / 180) * direction;
        final Matrix4 transform = Matrix4.identity()
          ..setEntry(3, 2, 0.0015) // perspective
          ..rotateY(angle);
        return Transform(
          alignment: direction > 0 ? Alignment.centerLeft : Alignment.centerRight,
          transform: transform,
          child: Stack(
            children: <Widget>[
              child,
              // Sweeping page shadow.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: direction > 0
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        end: direction > 0
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        colors: <Color>[
                          Colors.black.withValues(alpha: 0.35 * (1 - t)),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Stacked paper edges on the right edge - the "thickness" of the unread
/// pages (capped at 40 strips for performance).
class _PageThickness extends StatelessWidget {
  const _PageThickness({required this.remaining});

  final int remaining;

  @override
  Widget build(BuildContext context) {
    final int strips = remaining.clamp(0, 40);
    if (strips == 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: Container(
        width: 18,
        alignment: Alignment.centerLeft,
        child: Stack(
          children: <Widget>[
            for (int i = 0; i < strips; i++)
              Positioned(
                left: i.toDouble(),
                top: 6,
                bottom: 6,
                child: Container(
                  width: 1.5,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface.withValues(
                          alpha: 0.9 - (i / strips) * 0.4,
                        ),
                    border: Border(
                      right: BorderSide(
                        color: Colors.black.withValues(alpha: 0.06 + i * 0.004),
                        width: 1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A single static book page: paper template + strokes (no editing).
class _BookPage extends ConsumerWidget {
  const _BookPage({required this.pageId, required this.onTap});

  final String pageId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canvas = ref.watch(canvasProvider(pageId));
    final template = ref.watch(paperProvider(canvas.paperTemplateId));

    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        // Keep an A4-ish book feel on wide/desktop screens: cap the page at
        // 720px and center it instead of stretching edge to edge.
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Container(
              decoration: BoxDecoration(
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x24000000),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _BookPagePainter(
                    template: template,
                    strokes: canvas.strokes,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookPagePainter extends CustomPainter {
  _BookPagePainter({required this.template, required this.strokes});

  final PaperTemplateModel template;
  final List<StrokeModel> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    PaperPainter(template: template).paint(canvas, size);
    StrokePainter(strokes: strokes).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_BookPagePainter oldDelegate) =>
      oldDelegate.template.type != template.type ||
      oldDelegate.strokes != strokes;
}
