import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../progress/progress.dart';
import 'content/d_kurd_10/curriculum.dart';
import 'models.dart';

final curriculumRegistry = <String, Curriculum>{
  dKurd10Curriculum.scaleId: dKurd10Curriculum,
};

final curriculumProvider = Provider<Curriculum>(
  (ref) => curriculumRegistry[ref.watch(selectedScaleIdProvider)]!,
);
