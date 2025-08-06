import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:NotodoList/consts/colors.dart';
import 'package:NotodoList/riverpod/schedule_provider.dart';
import 'package:NotodoList/riverpod/selected_provider.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:NotodoList/utils/locale_utils.dart';

class MainCalendar extends ConsumerWidget {
  final CalendarFormat calendarFormat;
  final void Function(CalendarFormat) onFormatChanged;
  final DateTime focusedDay;
  final void Function(DateTime) onPageChanged;

  const MainCalendar({
    Key? key,
    required this.calendarFormat,
    required this.onFormatChanged,
    required this.focusedDay,
    required this.onPageChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final l10n = AppLocalizations.of(context)!;
    return TableCalendar(
      onDaySelected: (selectedDay, focusedDay) {
        ref.read(selectedDateProvider.notifier).state = selectedDay;
        onPageChanged(selectedDay);
      },
      locale: LocaleUtils.getCalendarLocale(),
      firstDay: DateTime.utc(2010, 10, 16),
      lastDay: DateTime.utc(2030, 3, 14),
      focusedDay: focusedDay,
      eventLoader: (day) {
        final events = ref.watch(calendarEventProvider(day));
        return events.maybeWhen(
          orElse: () => [],
          data: (data) => data,
        );
      },
      calendarFormat: calendarFormat,
      onFormatChanged: onFormatChanged,
      headerStyle: HeaderStyle(
          titleCentered: true,
          formatButtonVisible: false,
          titleTextStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16.0),
          )),
      selectedDayPredicate: (date) {
        return date.year == selectedDate.year &&
            date.month == selectedDate.month &&
            date.day == selectedDate.day;
      },
      onPageChanged: onPageChanged,
      calendarBuilders: CalendarBuilders(
        dowBuilder: (context, day) {
          final text = DateFormat.E().format(day);

          final color = (day.weekday == DateTime.sunday)
              ? Colors.red
              : (day.weekday == DateTime.saturday)
                  ? Colors.blue
                  : null;

          return Center(
            child: Text(
              text,
              style: TextStyle(color: color),
            ),
          );
        },
        markerBuilder: (context, day, events) {
          if (events.isEmpty) return SizedBox();
          return Positioned(
              bottom: 1,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  events.length,
                  (index) {
                    final event = events[index] as Map<String, dynamic>;
                    final color = event['color'] as Color;
                    return Container(
                      margin: EdgeInsets.symmetric(horizontal: ResponsiveUtils.getResponsiveWidth(context, 1.0)),
                      width: ResponsiveUtils.getResponsiveWidth(context, 6.0),
                      height: ResponsiveUtils.getResponsiveHeight(context, 6.0),
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    );
                  },
                ),
              ));
        },
        defaultBuilder: (context, day, focusedDay) {
          final color = (day.weekday == DateTime.sunday
              ? Colors.red
              : (day.weekday == DateTime.saturday)
                  ? Colors.blue
                  : Colors.black);

          // SideDish 개수 표시용
          return Stack(
            children: [
              Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(color: color),
                ),
              ),
              // 우측 상단에 SideDish 개수 뱃지 표시
              Positioned(
                top: ResponsiveUtils.getResponsiveHeight(context, 2),
                right: ResponsiveUtils.getResponsiveWidth(context, 6),
                child: Consumer(
                  builder: (context, ref, _) {
                    final countAsync = ref.watch(sideDishCountProvider(day));
                    return countAsync.maybeWhen(
                      data: (count) {
                        if (count == 0) return SizedBox.shrink();
                        return Container(
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.yellow.shade700,
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 10)),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 10),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                      orElse: () => SizedBox.shrink(),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      availableCalendarFormats: {
        CalendarFormat.month: l10n.month,
        CalendarFormat.week: l10n.week,
      },
    );
  }
}
