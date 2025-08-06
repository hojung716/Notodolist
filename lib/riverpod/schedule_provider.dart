import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:NotodoList/model/schedule.dart';
import 'package:flutter/material.dart'; // Added for Colors

final scheduleListProvider =
    FutureProvider.family<List<ScheduleModel>, DateTime>((ref, selectedDate) async {
  final formattedDate =
      '${selectedDate.year}${selectedDate.month.toString().padLeft(2, '0')}${selectedDate.day.toString().padLeft(2, '0')}';
  final userId = Supabase.instance.client.auth.currentUser?.id;
  final result = await Supabase.instance.client
      .from('Todo')
      .select()
      .eq('date', formattedDate)
      .eq('author', userId ?? ''); // 내 일정만
  return result.map((e) => ScheduleModel.fromJson(json: e)).toList();
});

// 달력용 이벤트 provider - todo와 notodo만 필터링하고 체크된 항목만 반환
final calendarEventProvider =
    FutureProvider.family<List<Map<String, dynamic>>, DateTime>((ref, selectedDate) async {
  final formattedDate =
      '${selectedDate.year}${selectedDate.month.toString().padLeft(2, '0')}${selectedDate.day.toString().padLeft(2, '0')}';
  final userId = Supabase.instance.client.auth.currentUser?.id;
  final result = await Supabase.instance.client
      .from('Todo')
      .select('id, what, category, isDone')
      .eq('date', formattedDate)
      .eq('author', userId ?? '')
      .or('category.eq.todo,category.eq.notodo');
  
  List<Map<String, dynamic>> events = [];
  
  for (final row in result) {
    final category = row['category']?.toString() ?? '';
    final isDone = row['isDone'] == true;
    final what = row['what']?.toString() ?? '';
    
    // 체크된 항목만 추가
    if (isDone && what.isNotEmpty) {
      events.add({
        'category': category,
        'color': category == 'todo' ? Colors.blue : Colors.red,
      });
    }
  }
  
  // 최대 2개까지만 반환
  return events.take(2).toList();
});


// final response = await Supabase.instance.client
//   .from('Todo')
//   .select('id, content, start_time, date, author, created_at, category, what, why, how, when');

// 날짜별 SideDish(내용이 있는 일반 일정)의 개수 provider
final sideDishCountProvider = FutureProvider.family<int, DateTime>((ref, selectedDate) async {
  final formattedDate =
      '${selectedDate.year}${selectedDate.month.toString().padLeft(2, '0')}${selectedDate.day.toString().padLeft(2, '0')}';
  final userId = Supabase.instance.client.auth.currentUser?.id;
  final result = await Supabase.instance.client
      .from('Todo')
      .select('content')
      .eq('date', formattedDate)
      .eq('author', userId ?? '');
  // 내용이 있는 일반 일정만 카운트 (category가 todo/notodo가 아닌 것)
  int count = 0;
  for (final row in result) {
    final content = row['content']?.toString() ?? '';
    final category = row['category']?.toString() ?? '';
    if (content.trim().isNotEmpty && category != 'todo' && category != 'notodo') {
      count++;
    }
  }
  return count;
});
