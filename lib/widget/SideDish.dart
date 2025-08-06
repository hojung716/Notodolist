import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:NotodoList/riverpod/schedule_provider.dart';
import 'package:NotodoList/riverpod/selected_provider.dart';
import 'package:NotodoList/widget/schedule.dart';
import 'package:flutter_swipe_action_cell/flutter_swipe_action_cell.dart';
import 'package:NotodoList/model/schedule.dart';
import 'package:NotodoList/widget/edit_schedule_dialog.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/consts/theme_colors.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:NotodoList/utils/user_utils.dart';

class SideDish extends ConsumerStatefulWidget {
  const SideDish({
    super.key,
    required this.selectedDate,
    this.onVerticalSwipeChange,
    this.onHorizontalSwipe,
    this.theme, // 테마 파라미터 추가
  });

  final DateTime selectedDate;
  final void Function(bool isUp, double dragDistance)? onVerticalSwipeChange;
  final void Function(bool isLeft)? onHorizontalSwipe;
  final String? theme; // 테마 파라미터 추가

  @override
  ConsumerState<SideDish> createState() => _SideDishState();
}

class _SideDishState extends ConsumerState<SideDish> {
  double _verticalDragDy = 0.0;
  ScrollDirection? _lastDirection;
  final Map<String, bool> _checkedMap = {};

  @override
  Widget build(BuildContext context) {
    final schedulesAsync = ref.watch(scheduleListProvider(widget.selectedDate));
    final l10n = AppLocalizations.of(context)!;

    return schedulesAsync.when(
      data: (schedules) {
        // content가 있는 것만 SideDish로 사용
        final onlySideDish = schedules.where((s) => s.content.trim().isNotEmpty).toList();
        // 체크된 항목은 마지막으로 이동
        final checked = <ScheduleModel>[];
        final unchecked = <ScheduleModel>[];
        for (final s in onlySideDish) {
          final isDone = s.isDone || _checkedMap[s.id] == true;
          if (isDone) {
            checked.add(s);
          } else {
            unchecked.add(s);
          }
        }
        final displayList = [...unchecked, ...checked];
        
        return Container(
          color: ThemeColors.getBackgroundColor(widget.theme ?? ThemeColors.brown),
          child: GestureDetector(
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity == null) return;
              if (details.primaryVelocity! < 0) {
                // 왼쪽으로 스와이프 (다음날)
                widget.onHorizontalSwipe?.call(true);
              } else if (details.primaryVelocity! > 0) {
                // 오른쪽으로 스와이프 (이전날)
                widget.onHorizontalSwipe?.call(false);
              }
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification) {
                  final dy = notification.scrollDelta ?? 0.0;
                  final direction = dy > 0 ? ScrollDirection.reverse : ScrollDirection.forward;
                  if (_lastDirection != null && _lastDirection != direction) {
                    _verticalDragDy = 0.0;
                  }
                  _verticalDragDy += dy;
                  _lastDirection = direction;
                  widget.onVerticalSwipeChange?.call(direction == ScrollDirection.reverse, _verticalDragDy);
                } else if (notification is UserScrollNotification && notification.direction == ScrollDirection.idle) {
                  _verticalDragDy = 0.0;
                  _lastDirection = null;
                }
                return false;
              },
              child: ListView.builder(
                itemCount: displayList.length,
                itemBuilder: (context, index) {
                  final schedule = displayList[index];
                  final checked = schedule.isDone || _checkedMap[schedule.id] == true;
                  return SwipeActionCell(
                    key: ObjectKey(schedule.id),
                    trailingActions: [
                      SwipeAction(
                        onTap: (CompletionHandler handler) async {
                          final confirmed = await showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(l10n.deleteConfirm),
                              content: Text(l10n.deleteConfirmMessage),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(false),
                                  child: Text(l10n.cancel),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(context).pop(true),
                                  child: Text(l10n.delete),
                                ),
                              ],
                            ),
                          );
                          if (confirmed) {
                            final userId = Supabase.instance.client.auth.currentUser?.id;
                            if (userId != null) {
                              await Supabase.instance.client
                                  .from('Todo')
                                  .delete()
                                  .match({'id': schedule.id, 'author': userId});
                            }
                            ref.refresh(scheduleListProvider(widget.selectedDate));
                            ref.refresh(sideDishCountProvider(widget.selectedDate));
                          }
                          handler(false); // 닫기
                        },
                        color: Colors.red,
                        icon: Icon(Icons.delete_forever, color: Colors.white),
                      ),
                    ],
                    child: GestureDetector(
                      onTap: () async {
                        final result = await showDialog(
                          context: context,
                          barrierDismissible: false,
                          builder: (context) => EditScheduleDialog(schedule: schedule, theme: widget.theme),
                        );
                        if (result == true) {
                          ref.refresh(scheduleListProvider(widget.selectedDate));
                          ref.refresh(sideDishCountProvider(widget.selectedDate));
                        }
                      },
                      child: Container(
                        margin: ResponsiveUtils.getResponsiveEdgeInsetsMargin(context, horizontal: 8, vertical: 4),
                        padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: checked ? Colors.grey[200] : Colors.white,
                          borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 8)),
                          border: Border.all(
                            color: checked ? Colors.grey[400]! : ThemeColors.getIconColor(widget.theme ?? ThemeColors.brown),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: checked,
                              onChanged: (val) async {
                                final newVal = val ?? false;
                                setState(() {
                                  _checkedMap[schedule.id] = newVal;
                                });
                                final userId = Supabase.instance.client.auth.currentUser?.id;
                                if (userId != null) {
                                  await Supabase.instance.client
                                      .from('Todo')
                                      .update({'isDone': newVal})
                                      .eq('id', schedule.id)
                                      .eq('author', userId);
                                }
                                ref.refresh(scheduleListProvider(widget.selectedDate));
                                ref.refresh(sideDishCountProvider(widget.selectedDate));
                              },
                              activeColor: ThemeColors.getTextColor(widget.theme ?? ThemeColors.brown),
                            ),
                            Expanded(
                              child: Text(
                                schedule.content,
                                style: TextStyle(
                                  color: checked ? Colors.grey[700] : ThemeColors.getTextColor(widget.theme ?? ThemeColors.brown),
                                  fontWeight: FontWeight.bold,
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
                                  decoration: checked ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text(l10n.failedToLoadSchedule)),
    );
  }
}
