import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'amap_lbs_service.dart';

part 'lbs_provider.g.dart';

@Riverpod(keepAlive: true)
LbsService lbsService(Ref ref) => AmapWebLbsService();
