import 'package:flutter_riverpod/flutter_riverpod.dart';

final selectedDateProvider=StateProvider<DateTime>((ref) {
  final now=DateTime.now();
  return DateTime.utc(now.year,now.month,now.day);
  });




