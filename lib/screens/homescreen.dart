import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';


import 'package:NotodoList/consts/theme_colors.dart';
import 'package:NotodoList/widget/SideDish.dart';
import 'package:NotodoList/widget/main_calendar.dart';

import 'package:NotodoList/riverpod/schedule_provider.dart';
import 'package:NotodoList/riverpod/selected_provider.dart';


import 'package:table_calendar/table_calendar.dart';
import 'package:NotodoList/widget/one_thing_container.dart';
import 'package:NotodoList/widget/one_thing_bottom_sheet.dart';
import 'package:NotodoList/widget/explore_ad_bottom_sheet.dart';
import 'package:NotodoList/widget/iphone_style_input.dart';


import 'package:NotodoList/utils/ad_utils.dart';
import 'package:NotodoList/screens/exploreScreen.dart';
import 'package:NotodoList/screens/settings_screen.dart';
import 'package:NotodoList/widget/banner_ad_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/widget/today_banner.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with TickerProviderStateMixin {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  double _verticalDragDy = 0.0;
  final Map<String, String> _todoWhatByDate = {};
  final Map<String, String> _notodoWhatByDate = {};
  final Map<String, bool> _todoCheckedByDate = {};
  final Map<String, bool> _notodoCheckedByDate = {};
  int _oneThingRefreshKey = 0;
  late AnimationController _swipeAnimationController;
  late Animation<double> _swipeAnimation;
  String _currentTheme = ThemeColors.brown; // 테마 상태 추가

  @override
  void initState() {
    super.initState();
    
    // 스와이프 애니메이션 초기화
    _swipeAnimationController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    );
    _swipeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _swipeAnimationController,
      curve: Curves.easeInOut,
    ));
    
    // 애니메이션 반복 실행
    _swipeAnimationController.repeat(reverse: true);
    
    // 테마 불러오기
    _loadCurrentTheme();
  }

  @override
  void dispose() {
    _swipeAnimationController.dispose();
    super.dispose();
  }

  // 현재 테마 불러오기
  Future<void> _loadCurrentTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      final userId = currentUser.id;
      final theme = prefs.getString('theme_$userId') ?? ThemeColors.brown;
      setState(() {
        _currentTheme = theme;
      });
    }
  }

  Future<void> _navigateToExplore() async {
    // bottom sheet로 광고 안내 후 전면 광고 표시
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => ExploreAdBottomSheet(theme: _currentTheme),
    );
  }

  Future<Map<String, dynamic>> _fetchOneThingWhat(DateTime date, [int refreshKey = 0]) async {
    final dateKey = "${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}";
    final supabase = Supabase.instance.client;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final todoRes = await supabase
        .from('Todo')
        .select('id, what, why, category, date, isDone')
        .eq('date', dateKey)
        .eq('author', userId ?? '') // null 방지
        .or('category.eq.todo,category.eq.notodo');
    String? todoWhat;
    String? notodoWhat;
    String? todoWhy;
    String? notodoWhy;
    bool todoDone = false;
    bool notodoDone = false;
    String? todoId;
    String? notodoId;
    for (final row in todoRes) {
      if (row['category'] == 'todo') {
        todoWhat = row['what'];
        todoWhy = row['why'];
        todoDone = row['isDone'] == true;
        todoId = row['id']?.toString();
      }
      if (row['category'] == 'notodo') {
        notodoWhat = row['what'];
        notodoWhy = row['why'];
        notodoDone = row['isDone'] == true;
        notodoId = row['id']?.toString();
      }
    }
    return {
      'todo': todoWhat ?? '',
      'notodo': notodoWhat ?? '',
      'todoWhy': todoWhy ?? '',
      'notodoWhy': notodoWhy ?? '',
      'todoDone': todoDone,
      'notodoDone': notodoDone,
      'todoId': todoId ?? '',
      'notodoId': notodoId ?? '',
    };
  }

  void _onVerticalSwipeChange(bool isUp, double dragDistance) {
    // dragDistance: 스크롤 누적 거리
    if (dragDistance.abs() > 120) { // 임계치(px)
      setState(() {
        if (isUp && _calendarFormat == CalendarFormat.month) {
          _calendarFormat = CalendarFormat.week;
        } else if (!isUp && _calendarFormat == CalendarFormat.week) {
          _calendarFormat = CalendarFormat.month;
        }
      });

      _verticalDragDy = 0.0; // 리셋
    }
  }

  void _onVerticalDrag(DragEndDetails details) {
    if (details.primaryVelocity == null) return;
    if (details.primaryVelocity! < 0) {
      // 위로 스와이프: month -> week
      if (_calendarFormat == CalendarFormat.month) {
        setState(() {
          _calendarFormat = CalendarFormat.week;
        });
      }
    } else if (details.primaryVelocity! > 0) {
      // 아래로 스와이프: week -> month
      if (_calendarFormat == CalendarFormat.week) {
        setState(() {
          _calendarFormat = CalendarFormat.month;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final dateKey = "${selectedDate.year}${selectedDate.month.toString().padLeft(2, '0')}${selectedDate.day.toString().padLeft(2, '0')}";
    final schedulesAsync = ref.watch(scheduleListProvider(selectedDate));

    return Scaffold(
      backgroundColor: ThemeColors.getAppBarColor(_currentTheme), // AppBar와 동일한 색상
          floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 설정 버튼
                    FloatingActionButton(
                      backgroundColor: ThemeColors.getSecondaryButtonColor(_currentTheme),
                      hoverElevation: 50,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                      child: Icon(
                        Icons.settings,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const SettingsScreen()),
                        ).then((_) {
                          // 설정 화면에서 돌아올 때 테마 새로고침
                          _loadCurrentTheme();
                        });
                      },
                    ),
                    SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 16)),
                    // Explore 버튼
                    FloatingActionButton(
                      backgroundColor: ThemeColors.getPrimaryButtonColor(_currentTheme),
                      hoverElevation: 50,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
                      child: Icon(
                        Icons.people_alt,
                        color: Colors.white,
                      ),
                      onPressed: _navigateToExplore,
                    ),
                    SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 16)),

                  ],
                )
              : null, // 키보드가 올라왔을 때는 FloatingActionButton 숨김
          body: Column(
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false, // 하단 safe area는 직접 처리
                  child: GestureDetector(
                    onVerticalDragEnd: _onVerticalDrag,
                    child: Column(
                      children: [
                        MainCalendar(
                          calendarFormat: _calendarFormat,
                          onFormatChanged: (format) {
                            setState(() {
                              _calendarFormat = format;
                            });
                          },
                          focusedDay: _focusedDay,
                          onPageChanged: (day) {
                            setState(() {
                              _focusedDay = day;
                            });
                          },
                        ),
                        SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 8)),
                        schedulesAsync.when(
                          data: (schedules) => Expanded(
                            child: Column(
                              children: [
                                TodayBanner(selectedDate: selectedDate, theme: _currentTheme),

                                FutureBuilder<Map<String, dynamic>>(
                                  future: _fetchOneThingWhat(selectedDate, _oneThingRefreshKey),
                                  builder: (context, snapshot) {
                                    final todoWhat = snapshot.data?['todo'] ?? '';
                                    final notodoWhat = snapshot.data?['notodo'] ?? '';
                                    final todoDone = snapshot.data?['todoDone'] ?? false;
                                    final notodoDone = snapshot.data?['notodoDone'] ?? false;
                                    final todoWhy = snapshot.data?['todoWhy'] ?? '';
                                    final notodoWhy = snapshot.data?['notodoWhy'] ?? '';
                                    final todoId = snapshot.data?['todoId'] ?? '';
                                    final notodoId = snapshot.data?['notodoId'] ?? '';
                                    // 날짜 비교 함수
                                    bool isSameDay(DateTime a, DateTime b) =>
                                      a.year == b.year && a.month == b.month && a.day == b.day;
                                    final now = DateTime.now();
                                    final today = DateTime(now.year, now.month, now.day);
                                    final isToday = isSameDay(selectedDate, today);
                                    final isPast = selectedDate.isBefore(today) && !isToday;
                                    final isFuture = selectedDate.isAfter(today) && !isToday;
                                    
                                    return Column(
                                      children: [
                                        OneThingContainer(
                                          id: todoId,
                                          type: 'todo',
                                          content: todoWhat.isNotEmpty ? todoWhat : null,
                                          isChecked: todoDone,
                                          isPastDate: isPast,
                                          isFutureDate: isFuture,
                                          isTodayDate: isToday,
                                          theme: _currentTheme,
                                          onChecked: (checked) async {
                                            final supabase = Supabase.instance.client;
                                            final userId = supabase.auth.currentUser?.id;
                                            if (userId != null) {
                                              await supabase
                                                  .from('Todo')
                                                  .update({'isDone': checked})
                                                  .eq('id', todoId)
                                                  .eq('author', userId); // 현재 사용자의 항목만 업데이트
                                            }
                                            setState(() { _oneThingRefreshKey++; });
                                            // 달력 이벤트 provider 새로고침
                                            ref.refresh(calendarEventProvider(selectedDate));
                                          },
                                          onHorizontalSwipe: (isLeft) {
                                            final notifier = ref.read(selectedDateProvider.notifier);
                                            if (isLeft) {
                                              // 왼쪽으로 스와이프 (다음날)
                                              notifier.state = selectedDate.add(Duration(days: 1));
                                            } else {
                                              // 오른쪽으로 스와이프 (이전날)
                                              notifier.state = selectedDate.subtract(Duration(days: 1));
                                            }
                                            // 달력의 focused 날짜도 함께 업데이트
                                            setState(() {
                                              _focusedDay = notifier.state;
                                            });
                                          },
                                          onTap: () async {
                                            if (isPast) {
                                              // 과거 날짜는 아무 동작도 하지 않음
                                              return;
                                            }
                                            if (!isToday) {
                                              // 미래 날짜는 입력 불가 - 커스텀 안내 UI
                                              showModalBottomSheet(
                                                context: context,
                                                backgroundColor: Colors.transparent,
                                                isScrollControlled: false,
                                                builder: (context) => _FutureDateInfoSheet(),
                                              );
                                              await Future.delayed(Duration(seconds: 2));
                                              if (Navigator.of(context).canPop()) {
                                                Navigator.of(context).pop();
                                              }
                                              return;
                                            }
                                            // 오늘 날짜만 입력/수정 가능 (selectedDate 기준!)
                                            final dateKey = "${selectedDate.year}${selectedDate.month.toString().padLeft(2, '0')}${selectedDate.day.toString().padLeft(2, '0')}";
                                            String? prevWhat = todoWhat;
                                            String? prevWhy = todoWhy;
                                            final supabase = Supabase.instance.client;
                                            final userId = supabase.auth.currentUser?.id;
                                            final res = await supabase
                                                .from('Todo')
                                                .select('id, what, why')
                                                .eq('date', dateKey)
                                                .eq('category', 'todo')
                                                .eq('author', userId ?? '')
                                                .limit(1)
                                                .maybeSingle();
                                            final recordId = res?['id']?.toString();
                                            await showModalBottomSheet(
                                              context: context,
                                              isScrollControlled: true,
                                              builder: (_) => OneThingBottomSheet(
                                                type: 'todo',
                                                initialWhat: prevWhat,
                                                initialWhy: prevWhy,
                                                theme: _currentTheme,
                                                onSaved: (what, why) async {
                                                  if (recordId != null) {
                                                    await supabase
                                                        .from('Todo')
                                                        .update({'what': what, 'why': why})
                                                        .eq('id', recordId)
                                                        .eq('author', userId ?? '');
                                                  } else {
                                                    await supabase
                                                        .from('Todo')
                                                        .insert({'what': what, 'why': why, 'category': 'todo', 'date': dateKey, 'author': userId});
                                                  }
                                                  setState(() { _oneThingRefreshKey++; }); // 새로고침
                                                  // 달력 이벤트 provider 새로고침
                                                  ref.refresh(calendarEventProvider(selectedDate));
                                                },
                                              ),
                                            );
                                          },
                                        ),
                                        OneThingContainer(
                                          id: notodoId,
                                          type: 'notodo',
                                          content: notodoWhat.isNotEmpty ? notodoWhat : null,
                                          isChecked: notodoDone,
                                          isPastDate: isPast,
                                          isFutureDate: isFuture,
                                          isTodayDate: isToday,
                                          theme: _currentTheme,
                                          onChecked: (checked) async {
                                            final supabase = Supabase.instance.client;
                                            final userId = supabase.auth.currentUser?.id;
                                            if (userId != null) {
                                              await supabase
                                                  .from('Todo')
                                                  .update({'isDone': checked})
                                                  .eq('id', notodoId)
                                                  .eq('author', userId); // 현재 사용자의 항목만 업데이트
                                            }
                                            setState(() { _oneThingRefreshKey++; });
                                            // 달력 이벤트 provider 새로고침
                                            ref.refresh(calendarEventProvider(selectedDate));
                                          },
                                          onHorizontalSwipe: (isLeft) {
                                            final notifier = ref.read(selectedDateProvider.notifier);
                                            if (isLeft) {
                                              // 왼쪽으로 스와이프 (다음날)
                                              notifier.state = selectedDate.add(Duration(days: 1));
                                            } else {
                                              // 오른쪽으로 스와이프 (이전날)
                                              notifier.state = selectedDate.subtract(Duration(days: 1));
                                            }
                                            // 달력의 focused 날짜도 함께 업데이트
                                            setState(() {
                                              _focusedDay = notifier.state;
                                            });
                                          },
                                          onTap: () async {
                                            if (isPast) {
                                              // 과거 날짜는 아무 동작도 하지 않음
                                              return;
                                            }
                                            if (!isToday) {
                                              // 미래 날짜는 입력 불가 - 커스텀 안내 UI
                                              showModalBottomSheet(
                                                context: context,
                                                backgroundColor: Colors.transparent,
                                                isScrollControlled: false,
                                                builder: (context) => _FutureDateInfoSheet(theme: _currentTheme),
                                              );
                                              await Future.delayed(Duration(seconds: 2));
                                              if (Navigator.of(context).canPop()) {
                                                Navigator.of(context).pop();
                                              }
                                              return;
                                            }
                                            // 오늘 날짜만 입력/수정 가능 (selectedDate 기준!)
                                            final dateKey = "${selectedDate.year}${selectedDate.month.toString().padLeft(2, '0')}${selectedDate.day.toString().padLeft(2, '0')}";
                                            String? prevWhat = notodoWhat;
                                            String? prevWhy = notodoWhy;
                                            final supabase = Supabase.instance.client;
                                            final userId = supabase.auth.currentUser?.id;
                                            final res = await supabase
                                                .from('Todo')
                                                .select('id, what, why')
                                                .eq('date', dateKey)
                                                .eq('category', 'notodo')
                                                .eq('author', userId ?? '')
                                                .limit(1)
                                                .maybeSingle();
                                            final recordId = res?['id']?.toString();
                                            await showModalBottomSheet(
                                              context: context,
                                              isScrollControlled: true,
                                              builder: (_) => OneThingBottomSheet(
                                                type: 'notodo',
                                                initialWhat: prevWhat,
                                                initialWhy: prevWhy,
                                                theme: _currentTheme,
                                                onSaved: (what, why) async {
                                                  if (recordId != null) {
                                                    await supabase
                                                        .from('Todo')
                                                        .update({'what': what, 'why': why})
                                                        .eq('id', recordId)
                                                        .eq('author', userId ?? '');
                                                  } else {
                                                    await supabase
                                                        .from('Todo')
                                                        .insert({'what': what, 'why': why, 'category': 'notodo', 'date': dateKey, 'author': userId});
                                                  }
                                                  setState(() { _oneThingRefreshKey++; }); // 새로고침
                                                  // 달력 이벤트 provider 새로고침
                                                  ref.refresh(calendarEventProvider(selectedDate));
                                                },
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                // Month 뷰일 때는 스와이프 안내, Week 뷰일 때는 SideDish 표시
                                if (_calendarFormat == CalendarFormat.month)
                                  Expanded(
                                    child: Container(
                                      color: ThemeColors.getBackgroundColor(_currentTheme),
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            // 스와이프 모션 아이콘 (애니메이션 적용)
                                            AnimatedBuilder(
                                              animation: _swipeAnimation,
                                              builder: (context, child) {
                                                return Transform.translate(
                                                  offset: Offset(0, -10 * _swipeAnimation.value),
                                                  child: Container(
                                                    padding: EdgeInsets.all(16),
                                                    decoration: BoxDecoration(
                                                      color: Colors.white,
                                                      borderRadius: BorderRadius.circular(50),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: Colors.black.withOpacity(0.1),
                                                          blurRadius: 10,
                                                          offset: Offset(0, 2),
                                                        ),
                                                      ],
                                                    ),
                                                    child: Icon(
                                                      Icons.keyboard_arrow_up,
                                                      size: 40,
                                                      color: ThemeColors.getTextColor(_currentTheme),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                            SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 14)),
                                     
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  // Week 뷰: SideDish만 표시
                                  Expanded(
                                    child: SideDish(
                                      selectedDate: selectedDate,
                                      theme: _currentTheme, // 테마 전달
                                      onVerticalSwipeChange: (isUp, dragDistance) {
                                        _onVerticalSwipeChange(isUp, dragDistance);
                                      },
                                      onHorizontalSwipe: (isLeft) {
                                        final notifier = ref.read(selectedDateProvider.notifier);
                                        if (isLeft) {
                                          // 왼쪽으로 스와이프 (다음날)
                                          notifier.state = selectedDate.add(Duration(days: 1));
                                        } else {
                                          // 오른쪽으로 스와이프 (이전날)
                                          notifier.state = selectedDate.subtract(Duration(days: 1));
                                        }
                                        // 달력의 focused 날짜도 함께 업데이트
                                        setState(() {
                                          _focusedDay = notifier.state;
                                        });
                                      },
                                    ),
                                  ),

                              ],
                            ),
                          ),
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (err, stack) => Center(child: Text('에러: \n' + err.toString())),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Week 뷰일 때만 입력 위젯 표시 (광고 바로 위)
              if (_calendarFormat == CalendarFormat.week)
                Container(
                  margin: ResponsiveUtils.getResponsiveEdgeInsetsMargin(context, horizontal: 16, vertical: 8),
                  child: IPhoneStyleInput(
                    selectedDate: selectedDate,
                    theme: _currentTheme,
                    onInputComplete: () {
                      // 입력 완료 후 필요한 작업
                    },
                  ),
                ),

              // Google AdMob 배너 광고
              BannerAdWidget(theme: _currentTheme),
            ],
          ),
        
      
    );
  } 
} 

// 미래 날짜 안내용 커스텀 BottomSheet 위젯
class _FutureDateInfoSheet extends StatelessWidget {
  final String? theme; // 테마 파라미터 추가
  
  const _FutureDateInfoSheet({this.theme}); // 생성자 추가
  
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Padding(
      padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 32, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 16,
              offset: Offset(0, 8),
            ),
          ],
        ),
        padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_clock, color: ThemeColors.getIconColor(theme ?? ThemeColors.brown), size: 48),
            SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 16)),
            Text(
              l10n.futureDateTitle,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: ThemeColors.getTextColor(theme ?? ThemeColors.brown),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 10)),
            Text(
              l10n.futureDateMessage,
              style: TextStyle(fontSize: 15, color: ThemeColors.getTextColor(theme ?? ThemeColors.brown).withOpacity(0.6)),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 8)),
            Icon(Icons.keyboard_arrow_down_rounded, color: ThemeColors.getIconColor(theme ?? ThemeColors.brown).withOpacity(0.3), size: ResponsiveUtils.getResponsiveIconSize(context, 32)),
          ],
        ),
      ),
    );
  }
}

