import '../../data/models/paper_template_model.dart';

/// The 15 free paper templates (PLAN.md Sections 1 & 4).
///
/// All 12 [PaperTemplateType]s are covered; the extra 3 are width/variant
/// combinations (lined-wide, grid-small, planner-weekly). These are static
/// configuration - the canvas renders them in Phase 4.
class PaperTemplates {
  PaperTemplates._();

  static const PaperTemplateModel blank = PaperTemplateModel(
    id: 'paper_blank',
    nameTh: 'กระดาษเปล่า',
    type: 'blank', // PaperTemplateType.blank
  );

  static const PaperTemplateModel lined = PaperTemplateModel(
    id: 'paper_lined',
    nameTh: 'เส้นบรรทัด',
    type: 'lined', // PaperTemplateType.lined
  );

  static const PaperTemplateModel linedWide = PaperTemplateModel(
    id: 'paper_lined_wide',
    nameTh: 'เส้นบรรทัดกว้าง',
    type: 'lined', // PaperTemplateType.lined
  );

  static const PaperTemplateModel grid = PaperTemplateModel(
    id: 'paper_grid',
    nameTh: 'ตาราง',
    type: 'grid', // PaperTemplateType.grid
  );

  static const PaperTemplateModel gridSmall = PaperTemplateModel(
    id: 'paper_grid_small',
    nameTh: 'ตารางเล็ก',
    type: 'grid', // PaperTemplateType.grid
  );

  static const PaperTemplateModel dot = PaperTemplateModel(
    id: 'paper_dot',
    nameTh: 'จุด',
    type: 'dot', // PaperTemplateType.dot
  );

  static const PaperTemplateModel eyeCare = PaperTemplateModel(
    id: 'paper_eye_care',
    nameTh: 'ถนอมสายตา',
    type: 'eyeCare', // PaperTemplateType.eyeCare
  );

  static const PaperTemplateModel dark = PaperTemplateModel(
    id: 'paper_dark',
    nameTh: 'พื้นหลังเข้ม',
    type: 'dark', // PaperTemplateType.dark
  );

  static const PaperTemplateModel cornell = PaperTemplateModel(
    id: 'paper_cornell',
    nameTh: 'คอร์เนลล์',
    type: 'cornell', // PaperTemplateType.cornell
  );

  static const PaperTemplateModel music = PaperTemplateModel(
    id: 'paper_music',
    nameTh: 'โน้ตดนตรี',
    type: 'music', // PaperTemplateType.music
  );

  static const PaperTemplateModel engineering = PaperTemplateModel(
    id: 'paper_engineering',
    nameTh: 'วิศวกรรม',
    type: 'engineering', // PaperTemplateType.engineering
  );

  static const PaperTemplateModel vocab = PaperTemplateModel(
    id: 'paper_vocab',
    nameTh: 'ศัพท์',
    type: 'vocab', // PaperTemplateType.vocab
  );

  static const PaperTemplateModel planner = PaperTemplateModel(
    id: 'paper_planner',
    nameTh: 'วางแผน',
    type: 'planner', // PaperTemplateType.planner
    isHyperlinked: true,
  );

  static const PaperTemplateModel plannerWeekly = PaperTemplateModel(
    id: 'paper_planner_weekly',
    nameTh: 'วางแผนรายสัปดาห์',
    type: 'planner', // PaperTemplateType.planner
    isHyperlinked: true,
  );

  static const PaperTemplateModel decorative = PaperTemplateModel(
    id: 'paper_decorative',
    nameTh: 'ตกแต่ง',
    type: 'decorative', // PaperTemplateType.decorative
  );

  /// All 15 templates, in display order.
  static const List<PaperTemplateModel> all = <PaperTemplateModel>[
    blank,
    lined,
    linedWide,
    grid,
    gridSmall,
    dot,
    eyeCare,
    dark,
    cornell,
    music,
    engineering,
    vocab,
    planner,
    plannerWeekly,
    decorative,
  ];

  static PaperTemplateModel byId(String? id) {
    for (final template in all) {
      if (template.id == id) return template;
    }
    return blank;
  }
}
