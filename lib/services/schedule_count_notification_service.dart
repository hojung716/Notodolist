import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui' as ui;

class ScheduleCountNotificationService {
  static final ScheduleCountNotificationService _instance = ScheduleCountNotificationService._internal();
  factory ScheduleCountNotificationService() => _instance;
  ScheduleCountNotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // 시스템 언어 감지
  String _getSystemLanguage() {
    final locale = ui.window.locale;
    final languageCode = locale.languageCode.toLowerCase();
    
    if (languageCode == 'ko') {
      return 'ko';
    } else if (languageCode == 'ja') {
      return 'ja';
    } else {
      return 'en';
    }
  }

  // 다국어 메시지 반환
  String _getLocalizedMessage(String key, String language) {
    final messages = {
      'ko': {
        'scheduleCountTitle': '오늘의 일정 📅',
        'scheduleCountBody': '오늘은 {count}개의 일정이 예정되어 있습니다',
        'noScheduleTitle': '오늘의 일정 📅',
        'noScheduleBody': '오늘은 예정된 일정이 없습니다. 새로운 목표를 설정해보세요!',
      },
      'ja': {
        'scheduleCountTitle': '今日の予定 📅',
        'scheduleCountBody': '今日は{count}個の予定があります',
        'noScheduleTitle': '今日の予定 📅',
        'noScheduleBody': '今日は予定がありません。新しい目標を設定してみましょう！',
      },
      'en': {
        'scheduleCountTitle': 'Today\'s Schedule 📅',
        'scheduleCountBody': 'You have {count} items scheduled for today',
        'noScheduleTitle': 'Today\'s Schedule 📅',
        'noScheduleBody': 'No items scheduled for today. Set a new goal!',
      },
    };
    
    return messages[language]?[key] ?? messages['en']![key] ?? key;
  }

  Future<void> initialize() async {
    if (_initialized) return;

    // Initialize timezone
    tz.initializeTimeZones();

    // Android initialization settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // Combined initialization settings
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    // Initialize the plugin
    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: onDidReceiveNotificationResponse,
    );

    _initialized = true;
    print('✅ ScheduleCountNotificationService 초기화 완료');
  }

  void onDidReceiveNotificationResponse(NotificationResponse response) {
    print('📅 일정 개수 알림이 클릭되었습니다!');
    print('   알림 ID: ${response.id}');
    print('   페이로드: ${response.payload}');
    print('   실행 시간: ${DateTime.now().toString()}');
    
    // 일정 개수 알림은 클릭해도 사라지지 않도록 함
    print('📅 일정 개수 알림은 클릭해도 유지됩니다');
  }

  // 오늘 날짜의 Todo 테이블 개수 확인
  Future<int> _getTodayScheduleCount() async {
    try {
      final supabase = Supabase.instance.client;
      final currentUser = supabase.auth.currentUser;
      
      if (currentUser == null) {
        print('❌ 사용자가 로그인되지 않았습니다');
        return 0;
      }

      final today = DateTime.now();
      final todayKey = '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
      
      print('📅 오늘 날짜 키: $todayKey');
      print('👤 현재 사용자 ID: ${currentUser.id}');

      // Todo 테이블에서 오늘 날짜의 content 개수 확인
      final todoResult = await supabase
          .from('Todo')
          .select('id, content')
          .eq('date', todayKey)
          .eq('author', currentUser.id)
          .not('content', 'is', null); // content가 null이 아닌 것만 카운트

      final totalCount = todoResult.length;
      
      print('📊 오늘 일정 개수:');
      print('   Todo: ${todoResult.length}개');
      print('   총합: $totalCount개');
      
      // 디버깅: 실제 내용 확인
      if (todoResult.isNotEmpty) {
        print('📋 오늘 저장된 Todo 내용:');
        for (int i = 0; i < todoResult.length; i++) {
          final todo = todoResult[i];
          print('   ${i + 1}. content: ${todo['content']}');
        }
      }

      return totalCount;
    } catch (e) {
      print('❌ 일정 개수 확인 중 오류: $e');
      return 0;
    }
  }

  // 일정 개수 알림 스케줄링
  Future<void> scheduleScheduleCountNotification() async {
    if (!_initialized) await initialize();

    try {
      // 오늘 일정 개수 확인
      final scheduleCount = await _getTodayScheduleCount();
      
      // 시스템 언어 감지
      final systemLanguage = _getSystemLanguage();
      
      String title, body;
      
      // 일정이 있으면 개수 표시, 없으면 "일정 없음" 메시지
      if (scheduleCount > 0) {
        title = _getLocalizedMessage('scheduleCountTitle', systemLanguage);
        body = _getLocalizedMessage('scheduleCountBody', systemLanguage)
            .replaceAll('{count}', scheduleCount.toString());
      } else {
        title = _getLocalizedMessage('noScheduleTitle', systemLanguage);
        body = _getLocalizedMessage('noScheduleBody', systemLanguage);
      }

      print('📅 일정 개수 알림 스케줄링:');
      print('   제목: $title');
      print('   내용: $body');
      print('   일정 개수: $scheduleCount개');

      // 오전 10시에 알림 스케줄링 (시간 변경됨)
      final scheduledTime = _getDailyTime(07, 01);
      
      await scheduleNotification(
        id: 100, // 일정 개수 알림 전용 ID
        title: title,
        body: body,
        scheduledDate: scheduledTime,
        payload: 'schedule_count_$scheduleCount',
      );

      print('✅ 일정 개수 알림 스케줄링 완료 (ID: 100)');
    } catch (e) {
      print('❌ 일정 개수 알림 스케줄링 중 오류: $e');
    }
  }

  // 매일 같은 시간에 알림을 설정하는 함수
  DateTime _getDailyTime(int hour, int minute) {
    final now = DateTime.now();
    final scheduledTime = DateTime(now.year, now.month, now.day, hour, minute);
    
    print('⏰ _getDailyTime 호출: ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}');
    print('   현재 시간: ${now.toString()}');
    print('   오늘 예약 시간: ${scheduledTime.toString()}');
    
    // 만약 예약 시간이 이미 지났다면 내일로 설정
    if (scheduledTime.isBefore(now)) {
      final tomorrowTime = scheduledTime.add(const Duration(days: 1));
      print('   ⚠️ 오늘 시간이 지남 -> 내일로 설정: ${tomorrowTime.toString()}');
      return tomorrowTime;
    }
    
    print('   ✅ 오늘 시간으로 설정: ${scheduledTime.toString()}');
    return scheduledTime;
  }

  // 알림 스케줄링 함수
  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    if (!_initialized) await initialize();

    try {
      print('🔔 일정 개수 알림 스케줄링 시작 (ID: $id)');
      print('   제목: $title');
      print('   내용: $body');
      print('   예약 시간: ${scheduledDate.toString()}');
      print('   페이로드: $payload');
      
      const AndroidNotificationDetails androidNotificationDetails =
          AndroidNotificationDetails(
        'schedule_count_notifications',
        'Schedule Count Notifications',
        channelDescription: 'Notifications for daily schedule count',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
        enableLights: true,
        ledColor: Color.fromARGB(255, 0, 150, 136), // 청록색
        ledOnMs: 1000,
        ledOffMs: 500,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        autoCancel: true,
        ongoing: false,
        // 🔥 백그라운드 알림을 위한 강화된 설정
        fullScreenIntent: true, // 전체화면 인텐트 허용
        timeoutAfter: null, // 자동 삭제 비활성화
        // 🔥 백그라운드 실행 보장
        channelShowBadge: true,
        onlyAlertOnce: false,
      );

      const DarwinNotificationDetails iOSNotificationDetails =
          DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidNotificationDetails,
        iOS: iOSNotificationDetails,
      );

      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time, // 매일 반복!
        payload: payload,
      );

      print('✅ 일정 개수 알림 스케줄링 완료 (ID: $id) - ${scheduledDate.toString()}');
    } catch (e) {
      print('❌ Error scheduling schedule count notification $id: $e');
    }
  }

  // 모든 일정 개수 알림 취소
  Future<void> cancelAllScheduleCountNotifications() async {
    await flutterLocalNotificationsPlugin.cancel(100);
    print('🗑️ 일정 개수 알림 취소됨 (ID: 100)');
  }



  // 배터리 최적화 예외 요청 및 알림 권한 확인
  Future<void> requestBatteryOptimizationException() async {
    try {
      print('🔋 배터리 최적화 예외 요청 중...');
      
      // Android 알림 권한 확인
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        // 알림 권한 요청
        await androidPlugin.requestNotificationsPermission();
        
        // 배터리 최적화 예외 요청
        final areNotificationsEnabled = await androidPlugin.areNotificationsEnabled();
        print('📱 알림 권한 상태: ${areNotificationsEnabled == true ? "허용됨" : "거부됨"}');
        
        if (areNotificationsEnabled != true) {
          print('⚠️ 알림 권한이 거부되었습니다!');
          print('💡 설정 > 앱 > 이 앱 > 알림을 켜주세요.');
        }
      }
      
      print('✅ 배터리 최적화 예외 요청 완료');
    } catch (e) {
      print('❌ 배터리 최적화 예외 요청 중 오류: $e');
    }
  }

  // 앱 시작시 일정 개수 알림 스케줄링
  Future<void> ensureScheduleCountNotificationScheduled() async {
    if (!_initialized) await initialize();

    try {
      // 현재 예약된 알림 확인
      final pendingNotifications = await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      final hasScheduleCountNotification = pendingNotifications.any((n) => n.id == 100);
      
      if (!hasScheduleCountNotification) {
        print('📅 일정 개수 알림이 없어서 새로 스케줄링합니다');
        await scheduleScheduleCountNotification();
      } else {
        print('📅 일정 개수 알림이 이미 스케줄링되어 있습니다');
        
        // 기존 알림이 있더라도 내용을 업데이트 (일정 개수가 변경되었을 수 있음)
        print('🔄 기존 알림 내용을 최신 일정 개수로 업데이트합니다');
        await scheduleScheduleCountNotification();
      }
    } catch (e) {
      print('❌ 일정 개수 알림 확인 중 오류: $e');
      // 오류가 발생해도 기본 알림은 스케줄링 시도
      try {
        await scheduleScheduleCountNotification();
      } catch (retryError) {
        print('❌ 재시도도 실패: $retryError');
      }
    }
  }

  // 디버깅: 현재 예약된 알림 확인
  Future<void> debugPendingNotifications() async {
    try {
      final pendingNotifications = await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      print('🔍 현재 예약된 일정 개수 알림 개수: ${pendingNotifications.where((n) => n.id == 100).length}');
      
      for (final notification in pendingNotifications.where((n) => n.id == 100)) {
        print('📋 일정 개수 알림 ID: ${notification.id}');
        print('   제목: ${notification.title}');
        print('   내용: ${notification.body}');
        print('   페이로드: ${notification.payload}');
        print('---');
      }
    } catch (e) {
      print('❌ 일정 개수 알림 디버깅 중 오류: $e');
    }
  }
} 