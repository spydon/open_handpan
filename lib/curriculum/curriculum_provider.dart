import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../instrument/scales/d_kurd.dart';
import '../progress/progress.dart';
import 'adapt.dart';
import 'content/d_kurd_10/curriculum.dart';
import 'models.dart';

/// The D Kurd 9 path is the D Kurd 10 path without the top C5.
final dKurd9Curriculum = adaptCurriculum(
  dKurd10Curriculum,
  from: dKurd10,
  to: dKurd9,
);

final curriculumRegistry = <String, Curriculum>{
  dKurd10Curriculum.scaleId: dKurd10Curriculum,
  dKurd9Curriculum.scaleId: dKurd9Curriculum,
};

final curriculumProvider = Provider<Curriculum>(
  (ref) => curriculumRegistry[ref.watch(selectedScaleIdProvider)]!,
);
