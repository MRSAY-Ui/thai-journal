import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/paper_templates.dart';
import '../../data/models/paper_template_model.dart';

/// All 15 free templates (PLAN.md Section 4) - the paper picker sheet lists
/// these and the canvas painter renders the selected one.
final paperTemplatesProvider = Provider<List<PaperTemplateModel>>(
  (ref) => PaperTemplates.all,
);

/// Resolves a template by id without rebuilding canvas strokes
/// (PLAN.md Section 2 - paperProvider).
final paperProvider = Provider.family<PaperTemplateModel, String>(
  (ref, templateId) => PaperTemplates.byId(templateId),
);
