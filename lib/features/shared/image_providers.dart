import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/image_repository.dart';

final imageRepositoryProvider = Provider<ImageRepository>(
  (ref) => ImageRepository(),
);
