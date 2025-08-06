import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:NotodoList/firebase_options.dart'; // Commented out since file doesn't exist
import 'package:NotodoList/screens/auth_screen.dart';
import 'package:NotodoList/screens/splash_screen.dart';


import 'package:NotodoList/services/ad_service.dart'; // 광고 서비스 import
import 'package:NotodoList/utils/ad_utils.dart'; // 광고 유틸리티 import
// import 'package:NotodoList/services/fcm_service.dart'; // FCM 서비스 import
import 'package:NotodoList/services/local_notification_service.dart'; // 로컬 알림 서비스 import
import 'package:NotodoList/services/schedule_count_notification_service.dart'; // 일정 개수 알림 서비스 import

import 'package:NotodoList/utils/locale_utils.dart';
import 'dart:async'; // Timer 추가



void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 필수 초기화만 먼저 실행
  await initializeDateFormatting();
  
  // Supabase 초기화 (필수)
  await Supabase.initialize(
      url: 'https://ytpmfbbvbglqrnvocmky.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inl0cG1mYmJ2YmdscXJudm9jbWt5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTE2ODA1MDcsImV4cCI6MjA2NzI1NjUwN30.dvWTSaIuG4_tAoeomsnMg2MljwNAM9VhUxBjZpjlg4M');

  // 로컬 알림 서비스 초기화 (권한 요청을 위해)
  final notificationService = LocalNotificationService();
  await notificationService.initialize();
  
  // 일정 개수 알림 서비스 초기화
  final scheduleCountNotificationService = ScheduleCountNotificationService();
  await scheduleCountNotificationService.initialize();
  
  // 알림 권한 요청을 즉시 실행 (백그라운드에서)
  await notificationService.requestPermission();
  
  // 앱 시작 시 누락된 알림만 추가 (기존 알림은 유지)
  print('🔄 앱 시작 시 누락된 알림만 확인하고 추가합니다...');
  await notificationService.ensureNotificationsScheduled();
  await scheduleCountNotificationService.ensureScheduleCountNotificationScheduled();
  
  // 백그라운드에서 알림이 계속 작동하도록 추가 설정
  await notificationService.requestBatteryOptimizationException();

  final session = Supabase.instance.client.auth.currentSession;

  // 앱을 먼저 실행
  runApp(ProviderScope(
      child: MaterialApp(
    debugShowCheckedModeBanner: false,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [
      Locale('ko'), // 한국어
      Locale('ja'), // 일본어
      Locale('en'), // 영어
    ],
    locale: Locale(LocaleUtils.getSystemLocale()), // 시스템 언어에 따른 로케일 설정
    home: session != null ? SplashScreen() : AuthScreen(), // 로그인된 경우에만 스플래시
  )));

  // 백그라운드에서 무거운 초기화 작업 실행
  _initializeBackgroundServices();
}

// 백그라운드에서 초기화 작업 실행
Future<void> _initializeBackgroundServices() async {
  try {
    // Firebase 초기화 (중복 초기화 방지)
    try {
      await Firebase.initializeApp(
        // options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e) {
      // 이미 초기화된 경우 무시
      if (e.toString().contains('duplicate-app')) {
        print('Firebase already initialized, skipping...');
      } else {
        rethrow;
      }
    }

    // Google AdMob 초기화 (Firebase 초기화 후)
    await _initializeAdService();
    
    // 전면 광고 미리 로드
    await AdUtils.loadInterstitialAd();
    
    // // FCM 초기화
    // await FCMService.initialize();

      // 로컬 알림 서비스는 이미 초기화됨, 알림 스케줄링만 실행
  final notificationService = LocalNotificationService();
  
  // 디버깅: 알림 상태 상세 확인
  await notificationService.debugNotificationPermissions();
  await notificationService.debugBatteryOptimization();
  await notificationService.debugNotificationScheduling();
    
    // 배터리 최적화 예외 요청
    await notificationService.requestBatteryOptimizationException();
    
    // 백그라운드에서 누락된 알림만 확인하고 추가 (에러가 발생해도 앱은 계속 실행)
    try {
      print('🔄 백그라운드에서 누락된 알림만 확인하고 추가...');
      await notificationService.ensureNotificationsScheduled();
      
      // 일정 개수 알림도 확인하고 추가
      final scheduleCountNotificationService = ScheduleCountNotificationService();
      await scheduleCountNotificationService.ensureScheduleCountNotificationScheduled();
      
      print('✅ 백그라운드 알림 확인 완료');
    } catch (e) {
      print('백그라운드 알림 확인 실패: $e');
      // 에러가 발생해도 앱은 계속 실행
    }
  } catch (e) {
    print('Background initialization failed: $e');
  }
}

// 광고 서비스 초기화 함수
Future<void> _initializeAdService() async {
  try {
    debugPrint('Initializing AdService in main...');
    await AdService.initialize();
    
    // 앱 생명주기 이벤트 리스너 추가
    WidgetsBinding.instance.addObserver(
      _AppLifecycleObserver(),
    );
    
    debugPrint('AdService initialized successfully in main');
  } catch (e) {
    debugPrint('AdService initialization failed in main: $e');
    // 초기화 실패 시 30초 후 재시도
    Timer(Duration(seconds: 30), () {
      _initializeAdService();
    });
  }
}

// 앱 생명주기 관찰자
class _AppLifecycleObserver extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    switch (state) {
      case AppLifecycleState.resumed:
        debugPrint('App resumed - checking ad service...');
        // 앱이 포그라운드로 돌아올 때 광고 서비스 상태 확인
        if (!AdService.isInitialized) {
          debugPrint('AdService not initialized, reinitializing...');
          AdService.initialize();
        }
        // 기존 알림을 유지하면서 누락된 알림만 확인
        _checkNotificationsAsync();
        break;
      case AppLifecycleState.paused:
        debugPrint('App paused');
        break;
      case AppLifecycleState.detached:
        debugPrint('App detached - ensuring notifications persist');
        // 앱이 완전히 종료될 때도 알림이 계속 작동하도록 보장
        _ensureNotificationsPersist();
        break;
      case AppLifecycleState.hidden:
        debugPrint('App hidden');
        break;
      case AppLifecycleState.inactive:
        debugPrint('App inactive');
        break;
    }
  }

  // 알림 확인을 위한 별도 async 메서드
  void _checkNotificationsAsync() async {
    try {
      await LocalNotificationService().ensureNotificationsScheduled();
    } catch (e) {
      print('앱 재개시 알림 확인 실패: $e');
    }
  }

  // 앱 종료 시 알림 지속성 보장
  void _ensureNotificationsPersist() async {
    try {
      await LocalNotificationService().scheduleNotifications();
      await ScheduleCountNotificationService().scheduleScheduleCountNotification();
      print('✅ 앱 종료 시 알림 지속성 보장 완료');
    } catch (e) {
      print('앱 종료 시 알림 보장 실패: $e');
    }
  }
}
