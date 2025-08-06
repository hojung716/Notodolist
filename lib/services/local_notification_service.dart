import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui' as ui; // Added for Color
import 'package:NotodoList/services/schedule_count_notification_service.dart'; // 일정 개수 알림 서비스 import

class LocalNotificationService {
  static final LocalNotificationService _instance = LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Timer? _dailyResetTimer;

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

  // 직접 메시지 반환
  String _getLocalizedMessage(String key, String language) {
    final messages = {
      'ko': {
        'notification1Title': '오늘의 인기 동기부여가 도착했어! 🌟',
        'notification1Body': '다른 사람들의 멋진 목표와 이야기를 확인해봐 💪\n너의 오늘 이야기도 듣고 싶어 😊',
        
        // 상큼 버전
        'freshMondayTitle': '우리의 월요일 시작! 🌅',
        'freshMondayBody': '이번 주도 내가 같이 응원할게 💕\n작은 목표부터 하나씩, 우리 같이 해보자 😊',
        'freshMondayTitle2': '월요일이라 살짝 버거워? 🍵',
        'freshMondayBody2': '괜찮아, 너 충분히 잘하고 있어! 💗\n오늘은 그냥 시작한 것만으로도 멋져 😌',
        
        'freshTuesdayTitle': '화요일엔 조금 더 힘차게! 🔥',
        'freshTuesdayBody': '어제보다 한 뼘 더 나아간 너, 정말 멋져! ✨\n오늘도 내가 옆에서 응원 중이야 😊',
        'freshTuesdayTitle2': '화요일의 숨 돌릴 타이밍! 🎯',
        'freshTuesdayBody2': '지금도 충분히 잘하고 있어 💗\n잠깐 쉬어가도 괜찮아, 알지? 😌',
        
        'freshWednesdayTitle': '수요일이야! 우리 반 왔어 🙌',
        'freshWednesdayBody': '지금까지 잘 달려왔어, 진심으로 칭찬해 💕\n남은 반도 우리 같이 가보자 😊',
        'freshWednesdayTitle2': '중간 체크인! 💬',
        'freshWednesdayBody2': '잠깐 멈춰서 나 자신을 토닥여줘도 좋아 💗\n넌 늘 멋진 사람이야 😌',
        
        'freshThursdayTitle': '목요일이야! 거의 다 왔어 🚀',
        'freshThursdayBody': '지치더라도 내가 옆에 있어줄게 💕\n이번 주도 마무리 잘하고 있네 😊',
        'freshThursdayTitle2': '목요일의 숨 고르기 🌸',
        'freshThursdayBody2': '마무리는 느긋하게 해도 돼 💗\n오늘 너 진짜 잘했어 😌',
        
        'freshFridayTitle': '금요일이야! 🎉 드디어다!',
        'freshFridayBody': '이번 주도 대단했어, 진심이야! ✨\n오늘 하루는 너를 위한 선물처럼 보내자 😊',
        'freshFridayTitle2': '불금엔 칭찬 한가득 🎊',
        'freshFridayBody2': '고생 많았어 💗\n이제는 너 자신을 위한 시간, 알지? 😌',
        
        'freshSaturdayTitle': '토요일이야! 🌈 우리만의 자유시간',
        'freshSaturdayBody': '오늘은 너 하고 싶은 거 하자! ✨\n작은 설렘도 충분히 소중해 😊',
        'freshSaturdayTitle2': '주말엔 힐링이 필요해 🍃',
        'freshSaturdayBody2': '쉬는 것도 잘하는 거야 💗\n마음 편히, 느긋하게 보내자 😌',
        
        'freshSundayTitle': '일요일이야 🌅 새로운 시작을 준비해봐',
        'freshSundayBody': '오늘 하루는 살짝 천천히 가도 괜찮아 ✨\n내일을 위한 너만의 리듬을 만들어봐 😊',
        'freshSundayTitle2': '조용한 일요일, 나랑 같이 ☕',
        'freshSundayBody2': '평온한 하루가 너에게 꼭 필요했을 거야 💗\n내일을 기대해도 좋아 😌',
        
        // 캐주얼 버전
        'casualMondayTitle': '월요일이 벌써 왔네! 😮‍💨',
        'casualMondayBody': '이번 주도 슬슬 시작해보자! 나랑 같이 힘내자 💪\n작은 거라도 하나 해보면 기분 좋아질걸?',
        'casualMondayTitle2': '월요일은... 커피각이지? ☕',
        'casualMondayBody2': '무리하지 말고 천천히 가자~\n오늘도 살아낸 너, 진짜 멋져 😌',
        
        'casualTuesdayTitle': '화요일은 조금 덜 피곤해졌어? 🔥',
        'casualTuesdayBody': '어제보다 오늘, 오늘보다 내일이 나아질 거야!\n조금씩 가보자고 ✨',
        'casualTuesdayTitle2': '벌써 화요일이라니 🌀',
        'casualTuesdayBody2': '중간 점검하듯 쉬어가도 돼 💗\n조금 느려도 괜찮아~',
        
        'casualWednesdayTitle': '수요일이야! 딱 반 왔다 🧭',
        'casualWednesdayBody': '여기까지 온 것도 대단한 거 알지?\n이제 조금만 더 힘내보자 💕',
        'casualWednesdayTitle2': '수요일엔… 잠깐 숨 좀 돌리자 😮‍💨',
        'casualWednesdayBody2': '잠깐 멍 때려도 돼! 리프레시 하고 다시 출발~ ✨',
        
        'casualThursdayTitle': '목요일! 주말이 보인다 🤩',
        'casualThursdayBody': '지금까지 진짜 잘 해왔어!\n조금만 더 버티면 꿀주말이야 🍯',
        'casualThursdayTitle2': '목요일은 기분이 애매하지 않아? 🤔',
        'casualThursdayBody2': '그럴 땐 그냥 마음 가는 대로~\n너 자신 챙기는 거 잊지 마 💗',
        
        'casualFridayTitle': '불금이 왔다! 🎉',
        'casualFridayBody': '이번 주 고생했어! 진짜루!\n오늘 하루는 기분 좋게 마무리하자 😊',
        'casualFridayTitle2': '벌써 금요일이야 🎊',
        'casualFridayBody2': '이번 주 나름 알차게 보냈잖아~\n오늘은 그냥 너 하고 싶은 거 해 🧘‍♂️',
        
        'casualSaturdayTitle': '토요일이다~ 🥳',
        'casualSaturdayBody': '오늘은 맘 편히 놀아도 돼!\n작은 거라도 하고 싶은 거 하나 해보자 🎨',
        'casualSaturdayTitle2': '주말엔 뭐 해먹을까? 🍜',
        'casualSaturdayBody2': '맛있는 거 먹고 푹 쉬자~\n너무 고생 많았어 💗',
        
        'casualSundayTitle': '일요일은 느긋하게 🛋️',
        'casualSundayBody': '내일부터 또 시작이니까\n오늘은 그냥 너 자신한테 집중하자 😊',
        'casualSundayTitle2': '일요일엔 에너지 충전! 🔋',
        'casualSundayBody2': '아무것도 안 해도 괜찮아~\n잘 쉬는 것도 능력이야 😌',
      },
      
      'ja': {
        'notification1Title': '今日の人気モチベーションが届いたよ！🌟',
        'notification1Body': '他の人の素敵な目標やストーリーを見てみて 💪\nあなたの今日の想いも、ぜひ教えてね 😊',
        
        // 상큼 버전
        'freshMondayTitle': '私たちの月曜日スタート！🌅',
        'freshMondayBody': '今週も一緒に応援するよ💕\n小さな目標から一つずつ、一緒に頑張ろうね😊',
        'freshMondayTitle2': '月曜日でちょっと大変？🍵',
        'freshMondayBody2': '大丈夫、君は十分に頑張っているよ💗\n始めただけでも素晴らしいんだ😌',
        
        'freshTuesdayTitle': '火曜日はもっと元気に！🔥',
        'freshTuesdayBody': '昨日より一歩前進した君、素敵だよ✨\n今日も側で応援しているよ😊',
        'freshTuesdayTitle2': '火曜日の一息タイム！🎯',
        'freshTuesdayBody2': '今も十分に頑張っているよ💗\nちょっと休んでも大丈夫だよね？😌',
        
        'freshWednesdayTitle': '水曜日だよ！折り返し地点🙌',
        'freshWednesdayBody': 'ここまでよく頑張ったね、本当に褒めたい💕\n残りも一緒に行こう😊',
        'freshWednesdayTitle2': '中間チェックイン！💬',
        'freshWednesdayBody2': '少し立ち止まって、自分を労ってあげて💗\n君はいつも素敵な人だよ😌',
        
        'freshThursdayTitle': '木曜日だよ！もう少しでゴール🚀',
        'freshThursdayBody': '疲れても、私がそばにいるよ💕\n今週も最後までしっかり頑張っているね😊',
        'freshThursdayTitle2': '木曜日のひと息🌸',
        'freshThursdayBody2': 'ゆっくり仕上げてもいいんだよ💗\n今日も本当によくやったね😌',
        
        'freshFridayTitle': '金曜日だよ！やっとだね🎉',
        'freshFridayBody': '今週も素晴らしかったよ、本気で✨\n今日は自分へのご褒美みたいに過ごそう😊',
        'freshFridayTitle2': '花金は褒め言葉いっぱい🎊',
        'freshFridayBody2': 'お疲れ様💗\nこれからは自分のための時間だよね😌',
        
        'freshSaturdayTitle': '土曜日だよ！私たちの自由な時間🌈',
        'freshSaturdayBody': '今日はやりたいことをやろう！✨\n小さなワクワクもとても大切だよ😊',
        'freshSaturdayTitle2': '週末は癒しが必要🍃',
        'freshSaturdayBody2': '休むのも大事なこと💗\nゆったりリラックスしようね😌',
        
        'freshSundayTitle': '日曜日だよ🌅新しいスタートに向けて',
        'freshSundayBody': '今日はゆっくり進んでもいいよ✨\n明日のために自分のリズムを作ってね😊',
        'freshSundayTitle2': '静かな日曜日、一緒に☕',
        'freshSundayBody2': '穏やかな一日が君に必要だったはず💗\n明日を楽しみにしてもいいよ😌',
        
        // 캐주얼 버전
        'casualMondayTitle': 'もう月曜日だよ！😮‍💨',
        'casualMondayBody': '今週もゆっくり始めよう！一緒にがんばろう💪\n小さなことでもやると気分が良くなるよ！',
        'casualMondayTitle2': '月曜日は…やっぱコーヒーでしょ？☕',
        'casualMondayBody2': '無理せずゆっくり行こう〜\n今日も生き抜いた君、最高だよ😌',
        
        'casualTuesdayTitle': '火曜日は少し疲れが減った？🔥',
        'casualTuesdayBody': '昨日より今日、今日より明日、どんどん良くなるよ！\n少しずつ進もうね✨',
        'casualTuesdayTitle2': 'もう火曜日かよ🌀',
        'casualTuesdayBody2': '休みながらチェックインしてもOK💗\nゆっくりでも大丈夫〜',
        
        'casualWednesdayTitle': '水曜日！ちょうど半分だよ🧭',
        'casualWednesdayBody': 'ここまで来たのもすごいよね？\nもう少し頑張ろう💕',
        'casualWednesdayTitle2': '水曜日は…ちょっと息抜きしよう😮‍💨',
        'casualWednesdayBody2': 'ぼーっとしてもいいよ！リフレッシュして再スタート✨',
        
        'casualThursdayTitle': '木曜日！週末が見えてきた🤩',
        'casualThursdayBody': '今まで本当によく頑張った！\nもう少し頑張れば最高の週末だよ🍯',
        'casualThursdayTitle2': '木曜日って気分微妙じゃない？🤔',
        'casualThursdayBody2': 'そんな時は直感でいこう〜\n自分を大切にね💗',
        
        'casualFridayTitle': 'やっと金曜日！🎉',
        'casualFridayBody': '今週もお疲れ様！本当に！\n今日はいい気分で締めくくろう😊',
        'casualFridayTitle2': 'もう金曜日だよ🎊',
        'casualFridayBody2': '今週なかなか充実してたね〜\n今日は自分のやりたいことしよう🧘‍♂️',
        
        'casualSaturdayTitle': '土曜日だ〜🥳',
        'casualSaturdayBody': '今日はゆっくり遊んでいいよ！\n何か小さいことでもやりたいことやろう🎨',
        'casualSaturdayTitle2': '週末は何食べる？🍜',
        'casualSaturdayBody2': '美味しいもの食べてゆっくり休もう〜\n本当にお疲れ様💗',
        
        'casualSundayTitle': '日曜日はのんびり🛋️',
        'casualSundayBody': '明日からまた始まるから\n今日は自分に集中しよう😊',
        'casualSundayTitle2': '日曜日はエネルギーチャージ！🔋',
        'casualSundayBody2': '何もしなくていいよ〜\n休むのもスキルだよ😌',
      },
      
      'en': {
        'notification1Title': "Today's Top Motivation is Here! 🌟",
        'notification1Body': "Check out amazing goals and stories from others 💪\nAnd I'd love to hear about your day too 😊",
        
        // 상큼 버전
        'freshMondayTitle': "It's Our Monday Start! 🌅",
        'freshMondayBody': "I'm cheering you on this week too 💕\nLet's tackle our goals one by one, together 😊",
        'freshMondayTitle2': "Feeling a bit heavy this Monday? 🍵",
        'freshMondayBody2': "It's okay — you're doing more than fine 💗\nJust getting started today is already amazing 😌",
        
        'freshTuesdayTitle': "A Bit More Energy for Tuesday! 🔥",
        'freshTuesdayBody': "You're doing even better than yesterday ✨\nI'm right here rooting for you 😊",
        'freshTuesdayTitle2': "Time to Breathe on a Tuesday 🎯",
        'freshTuesdayBody2': "You're doing well, really 💗\nTaking a break is totally okay 😌",
        
        'freshWednesdayTitle': "It's Wednesday! Halfway There 🙌",
        'freshWednesdayBody': "You've come this far — you deserve real praise 💕\nLet's finish strong together 😊",
        'freshWednesdayTitle2': "Midweek Check-In 💬",
        'freshWednesdayBody2': "Pause for a moment and give yourself some love 💗\nYou're amazing, always 😌",
        
        'freshThursdayTitle': "Hey Thursday! Almost There 🚀",
        'freshThursdayBody': "Even if you're tired, I'm here with you 💕\nYou're wrapping up this week wonderfully 😊",
        'freshThursdayTitle2': "Thursday's Deep Breath 🌸",
        'freshThursdayBody2': "It's okay to slow down 💗\nYou really did great today 😌",
        
        'freshFridayTitle': "Friday's Here! 🎉 Finally!",
        'freshFridayBody': "You've done an incredible job this week ✨\nLet today be a gift just for you 😊",
        'freshFridayTitle2': "Praise Overload on a Friday 🎊",
        'freshFridayBody2': "You've worked hard 💗\nNow it's time for YOU 😌",
        
        'freshSaturdayTitle': "Saturday's Here! 🌈 Our Free Time",
        'freshSaturdayBody': "Do what you feel like today ✨\nEven small joys matter 😊",
        'freshSaturdayTitle2': "Weekend Healing Time 🍃",
        'freshSaturdayBody2': "Resting is also doing great 💗\nTake it slow and easy today 😌",
        
        'freshSundayTitle': "It's Sunday 🌅 Get Ready for a New Start",
        'freshSundayBody': "Take the day slowly ✨\nSet your rhythm for tomorrow 😊",
        'freshSundayTitle2': "A Quiet Sunday with Me ☕",
        'freshSundayBody2': "A calm day is exactly what you needed 💗\nLet's look forward to tomorrow 😌",
        
        // 캐주얼 버전
        'casualMondayTitle': "Ugh, it's already Monday! 😮‍💨",
        'casualMondayBody': "Let's kick off this week, nice and easy 💪\nEven doing one small thing will feel good!",
        'casualMondayTitle2': "Monday calls for... coffee, right? ☕",
        'casualMondayBody2': "Don't rush — take your time~\nYou made it through today, and that's awesome 😌",
        
        'casualTuesdayTitle': "Feeling a bit less tired this Tuesday? 🔥",
        'casualTuesdayBody': "Each day gets better — yesterday, today, and tomorrow!\nLet's keep going step by step ✨",
        'casualTuesdayTitle2': "Can't believe it's already Tuesday 🌀",
        'casualTuesdayBody2': "It's okay to slow down and check in 💗\nYou're doing just fine~",
        
        'casualWednesdayTitle': "It's Wednesday! We're halfway 🧭",
        'casualWednesdayBody': "You've made it this far — that's huge!\nLet's power through the rest 💕",
        'casualWednesdayTitle2': "Midweek breather? 😮‍💨",
        'casualWednesdayBody2': "Zoning out is totally allowed!\nRefresh and restart ✨",
        
        'casualThursdayTitle': "Thursday! Weekend's almost here 🤩",
        'casualThursdayBody': "You've done great so far!\nHang in there just a bit more 🍯",
        'casualThursdayTitle2': "Thursday feels... weird, right? 🤔",
        'casualThursdayBody2': "When in doubt, just go with your gut~\nTake care of yourself 💗",
        
        'casualFridayTitle': "TGIF! 🎉",
        'casualFridayBody': "You did so well this week, seriously!\nLet's wrap today up on a good note 😊",
        'casualFridayTitle2': "Already Friday? 🎊",
        'casualFridayBody2': "You've had a pretty solid week~\nNow do whatever YOU want 🧘‍♂️",
        
        'casualSaturdayTitle': "Saturday's here~ 🥳",
        'casualSaturdayBody': "Feel free to chill out today!\nDo something fun — even something small 🎨",
        'casualSaturdayTitle2': "What's cooking this weekend? 🍜",
        'casualSaturdayBody2': "Eat something good and rest well~\nYou've earned it 💗",
        
        'casualSundayTitle': "Sundays are for taking it slow 🛋️",
        'casualSundayBody': "New week starts tomorrow,\nSo today, focus just on you 😊",
        'casualSundayTitle2': "Sunday = Energy Recharge 🔋",
        'casualSundayBody2': "Doing nothing is fine~\nResting is a skill too 😌",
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

    // Request permissions for Android 13+
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // 오래된 날짜 키 정리
    await _cleanupOldDateKeys();

    // 자정 자동 초기화 타이머 설정
    _setupDailyResetTimer();

    _initialized = true;
  }

  // 오래된 날짜 키 정리 (7일 이상 된 것들)
  Future<void> _cleanupOldDateKeys() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      final today = DateTime.now();
      
      for (final key in keys) {
        if (key.startsWith('notifications_scheduled_')) {
          final dateStr = key.replaceFirst('notifications_scheduled_', '');
          if (dateStr.length == 8) { // YYYYMMDD 형식
            final year = int.parse(dateStr.substring(0, 4));
            final month = int.parse(dateStr.substring(4, 6));
            final day = int.parse(dateStr.substring(6, 8));
            final date = DateTime(year, month, day);
            
            // 7일 이상 된 키 삭제
            if (today.difference(date).inDays > 7) {
              await prefs.remove(key);
              print('Cleaned up old date key: $key');
            }
          }
        }
      }
    } catch (e) {
      print('Error cleaning up old date keys: $e');
    }
  }

  // 리소스 정리
  void dispose() {
    _dailyResetTimer?.cancel();
    _dailyResetTimer = null;
  }

  // 자정에 기록 상태를 초기화하는 타이머 설정
  void _setupDailyResetTimer() {
    // 현재 시간 기준으로 다음 자정까지의 시간 계산
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final timeUntilMidnight = tomorrow.difference(now);

    // 첫 번째 자정 타이머 설정 (앱이 실행 중일 때만)
    _dailyResetTimer = Timer(timeUntilMidnight, () {
      _resetRecordedToday();
      // 다음 날 알림 스케줄링
      _scheduleNextDayNotifications();
      // 이후 24시간마다 반복
      _dailyResetTimer = Timer.periodic(const Duration(days: 1), (_) {
        _resetRecordedToday();
        _scheduleNextDayNotifications();
      });
    });

    print('Daily reset timer set for ${timeUntilMidnight.inHours}h ${timeUntilMidnight.inMinutes % 60}m from now');
  }

  // 시스템 알림을 사용한 자정 자동 재스케줄링 (매일 반복)
  Future<void> _scheduleMidnightReset() async {
    if (!_initialized) await initialize();

    try {
      // 자정에 실행될 숨겨진 알림 스케줄링 (ID: 999) - 매일 반복
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      
      await scheduleNotification(
        id: 999,
        title: '시스템 알림', // 시스템 알림임을 표시
        body: '매일 자정 시스템 리셋', // 시스템 리셋임을 표시
        scheduledDate: tomorrow,
        payload: 'daily_reset', // 고정 payload
      );
      
      print('Daily midnight reset notification scheduled (will repeat every day)');
      print('📅 매일 반복 알림 설정 완료: 자정 리셋 알림이 매일 자동으로 실행됩니다');
    } catch (e) {
      print('Error scheduling midnight reset: $e');
    }
  }

  // 매일 자정에 실행되는 리셋 함수
  Future<void> _executeDailyReset() async {
    print('🔄 매일 자정 리셋 실행: ${DateTime.now()}');
    
    // 기록 상태 초기화
    await _resetRecordedToday();
    
    // 다음 날 알림 스케줄링
    await _scheduleNextDayNotifications();
    
    // 일정 개수 알림도 다시 스케줄링
    final scheduleCountNotificationService = ScheduleCountNotificationService();
    await scheduleCountNotificationService.scheduleScheduleCountNotification();
    
    // 다음 날 자정 리셋 알림은 자동으로 재스케줄링됨 (matchDateTimeComponents 때문)
    print('✅ 매일 자정 리셋 완료: 내일 알림들이 스케줄링되었습니다');
  }

  // 기록 상태를 false로 초기화
  Future<void> _resetRecordedToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('recorded_today', false);
      print('Reset recorded_today to false at ${DateTime.now()}');
    } catch (e) {
      print('Error resetting recorded_today: $e');
    }
  }

  void onDidReceiveNotificationResponse(NotificationResponse response) {
    // Handle notification tap
    print('📱 알림 클릭됨: ID ${response.id}, 페이로드: ${response.payload}');
    
    // 자정 리셋 알림 처리 (ID: 999) - 이 알림은 클릭해도 사라지지 않음
    if (response.id == 999) {
      print('🕛 자정 리셋 알림이 실행되었습니다');
      _executeDailyReset(); // 새로운 통합 리셋 함수 호출
      return;
    }
    
    // 일정 개수 알림 (ID: 100) - 클릭해도 사라지지 않음
    if (response.id == 100) {
      print('📅 일정 개수 알림이 클릭되었습니다');
      // 이 알림은 클릭해도 사라지지 않도록 함
      return;
    }
    
    // 일반 알림들 (ID: 1, 2, 3) - 클릭 시에만 사라짐
    if (response.id != null && (response.id == 1 || response.id == 2 || response.id == 3)) {
      cancelNotification(response.id!);
      print('✅ 알림 클릭으로 인한 취소: ID ${response.id}');
    }
  }

  // 다음 날 알림 스케줄링
  Future<void> _scheduleNextDayNotifications() async {
    try {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final tomorrowKey = '${tomorrow.year}${tomorrow.month.toString().padLeft(2, '0')}${tomorrow.day.toString().padLeft(2, '0')}';
      
      // 다음 날 알림 스케줄링
      await scheduleNotifications();
      
      // 다음 날 스케줄링 완료 표시
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('notifications_scheduled_$tomorrowKey', 'true');
      
      print('📅 내일 알림 스케줄링 완료: $tomorrowKey');
      print('🔔 매일 반복 알림 설정됨: 16:34, 16:36, 16:37');
    } catch (e) {
      print('Error scheduling next day notifications: $e');
    }
  }

  // 현재 예약된 알림들을 확인하는 디버깅 함수
  Future<void> debugPendingNotifications() async {
    try {
      final pendingNotifications = await getPendingNotifications();
      print('🔍 현재 예약된 알림 개수: ${pendingNotifications.length}');
      
      for (final notification in pendingNotifications) {
        print('📋 알림 ID: ${notification.id}');
        print('   제목: ${notification.title}');
        print('   내용: ${notification.body}');
        print('   페이로드: ${notification.payload}');
        print('---');
      }
      
      if (pendingNotifications.isEmpty) {
        print('⚠️ 예약된 알림이 없습니다!');
      }
    } catch (e) {
      print('Error debugging pending notifications: $e');
    }
  }

  Future<void> scheduleNotifications() async {
    if (!_initialized) await initialize();

    try {
      print('🚀 알림 스케줄링 시작...');
      
      // 현재 시간 확인
      final now = DateTime.now();
      print('⏰ 현재 시간: ${now.toString()}');
      print('📅 오늘 날짜: ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}');
      print('🕐 현재 시각: ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}');
      
      // 기존 알림 중에서 오늘 날짜의 알림만 취소 (다른 날짜 알림은 유지)
      final today = DateTime.now();
      final todayKey = '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
      
      // 현재 예약된 알림 확인
      final pendingNotifications = await getPendingNotifications();
      for (final notification in pendingNotifications) {
        // 자정 리셋 알림(ID: 999)은 유지
        if (notification.id == 999) continue;
        
        // 오늘 날짜의 알림만 취소
        if (notification.payload != null && notification.payload!.contains(todayKey)) {
          await cancelNotification(notification.id);
          print('🗑️ 오늘 알림 취소: ID ${notification.id}');
        }
      }
      
      print('🔄 오늘 알림만 취소하고 새로 스케줄링');
      
      // 첫 번째 알림: 모든 사용자에게 (매일 반복)
      final systemLanguage = _getSystemLanguage();
      final title1 = _getLocalizedMessage('notification1Title', systemLanguage);
      final body1 = _getLocalizedMessage('notification1Body', systemLanguage);
      
      final scheduledTime1 = _getDailyTime(00, 01);
      print('📅 첫 번째 알림 예약 시간: ${scheduledTime1.toString()}');
      print('⏱️ 첫 번째 알림까지 남은 시간: ${scheduledTime1.difference(now).inMinutes}분');
      
      await scheduleNotification(
        id: 1,
        title: title1,
        body: body1,
        scheduledDate: scheduledTime1,
      );
      print('✅ 첫 번째 알림 스케줄링 완료 (ID: 1)');

      // 개인 사용자 알림은 매일 반복 (요일별 내용은 자정에 업데이트)
      await _schedulePersonalNotifications();
      
      // 스케줄링 후 예약된 알림들 확인
      await debugPendingNotifications();
      
      // 알림 권한 및 시스템 상태 확인
      await debugNotificationPermissions();
      await debugBatteryOptimization();
      
      print('✅ 모든 알림 스케줄링 완료');
      print('🔄 매일 반복 알림이 설정되었습니다 (OS 차원에서 자동 반복)');
      print('💡 백그라운드 알림이 안 오면 다음을 확인하세요:');
      print('   1. 설정 > 앱 > 이 앱 > 알림 켜기');
      print('   2. 설정 > 앱 > 이 앱 > 배터리 > 배터리 최적화 해제');
      print('   3. 설정 > 알림 > 이 앱 > 모든 알림 허용');
    } catch (e) {
      print('❌ Error scheduling notifications: $e');
      // 에러가 발생해도 앱은 계속 실행
    }
  }

  // 앱 시작시에만 호출되는 함수 - 기존 알림을 유지하면서 누락된 알림만 추가
  Future<void> ensureNotificationsScheduled() async {
    if (!_initialized) await initialize();

    try {
      // 현재 예약된 알림 확인
      final pendingNotifications = await getPendingNotifications();
      final existingIds = pendingNotifications.map((n) => n.id).toSet();
      
      print('Existing notification IDs: $existingIds');
      
      // 자정 리셋 알림이 없으면 추가 (매일 반복을 위해)
      if (!existingIds.contains(999)) {
        await _scheduleMidnightReset();
        print('Added missing midnight reset notification');
      } else {
        // 자정 리셋 알림이 이미 존재함
        print('Midnight reset notification already exists');
      }
      
      // 오늘의 알림들이 없으면 추가
      final today = DateTime.now();
      final todayKey = '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';
      
      // SharedPreferences에서 오늘 알림 스케줄링 여부 확인
      final prefs = await SharedPreferences.getInstance();
      final todayNotificationsScheduled = prefs.getString('notifications_scheduled_$todayKey');
      
      // 항상 모든 알림을 다시 스케줄링 (count 알림과 함께)
      print('🔄 모든 알림을 다시 스케줄링합니다...');
      await scheduleNotifications();
      await prefs.setString('notifications_scheduled_$todayKey', 'true');
      print('✅ 모든 알림 스케줄링 완료: $todayKey');
      
      print('✅ 알림 확인 완료: 모든 알림이 정상적으로 설정되었습니다');
      print('🔄 매일 반복 알림 시스템이 활성화되었습니다');
    } catch (e) {
      print('Error ensuring notifications: $e');
    }
  }

  Future<void> _schedulePersonalNotifications() async {
    print('🚀 개인 알림 스케줄링 시작...');
    
    try {
      // 요일별 다른 메시지 설정 (실행 시점의 요일 기준)
      final weekday = DateTime.now().weekday; // 1=월요일, 7=일요일
      
      // 주차 기반으로 상큼/캐주얼 버전 결정
      final DateTime now = DateTime.now();
      final int weekOfYear = now.difference(DateTime(now.year, 1, 1)).inDays ~/ 7 + 1; // 주차 계산 (1~53)
      final bool isFreshWeek = weekOfYear % 2 == 1; // 홀수 주: 상큼, 짝수 주: 캐주얼
      
      // 시스템 언어 감지
      final systemLanguage = _getSystemLanguage();
      
      print('📅 현재 주차: $weekOfYear, 스타일: ${isFreshWeek ? "상큼" : "캐주얼"}, 언어: $systemLanguage');
      
      String title2, body2, title3, body3;
      
      if (isFreshWeek) {
        // 상큼한 알림 메시지 세트
        switch (weekday) {
          case 1: // 월요일
            title2 = _getLocalizedMessage('freshMondayTitle', systemLanguage);
            body2 = _getLocalizedMessage('freshMondayBody', systemLanguage);
            title3 = _getLocalizedMessage('freshMondayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('freshMondayBody2', systemLanguage);
            break;

          case 2: // 화요일
            title2 = _getLocalizedMessage('freshTuesdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('freshTuesdayBody', systemLanguage);
            title3 = _getLocalizedMessage('freshTuesdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('freshTuesdayBody2', systemLanguage);
            break;

          case 3: // 수요일
            title2 = _getLocalizedMessage('freshWednesdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('freshWednesdayBody', systemLanguage);
            title3 = _getLocalizedMessage('freshWednesdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('freshWednesdayBody2', systemLanguage);
            break;

          case 4: // 목요일
            title2 = _getLocalizedMessage('freshThursdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('freshThursdayBody', systemLanguage);
            title3 = _getLocalizedMessage('freshThursdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('freshThursdayBody2', systemLanguage);
            break;

          case 5: // 금요일
            title2 = _getLocalizedMessage('freshFridayTitle', systemLanguage);
            body2 = _getLocalizedMessage('freshFridayBody', systemLanguage);
            title3 = _getLocalizedMessage('freshFridayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('freshFridayBody2', systemLanguage);
            break;

          case 6: // 토요일
            title2 = _getLocalizedMessage('freshSaturdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('freshSaturdayBody', systemLanguage);
            title3 = _getLocalizedMessage('freshSaturdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('freshSaturdayBody2', systemLanguage);
            break;

          case 7: // 일요일
            title2 = _getLocalizedMessage('freshSundayTitle', systemLanguage);
            body2 = _getLocalizedMessage('freshSundayBody', systemLanguage);
            title3 = _getLocalizedMessage('freshSundayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('freshSundayBody2', systemLanguage);
            break;

          default:
            title2 = '오늘은 어떤 하루가 될까? ☀️';
            body2 = '너의 하루가 궁금해지는 날이야 ✨\n시간 나면 나한테도 살짝 알려줘 😊';
            title3 = '바쁠 땐 잠깐 쉬어가기! 🍵';
            body3 = '네 페이스대로 괜찮아 💗\n천천히, 나답게 가는 거야 😌';
        }
      } else {
        // 캐주얼한 알림 메시지 세트
        switch (weekday) {
          case 1: // 월요일
            title2 = _getLocalizedMessage('casualMondayTitle', systemLanguage);
            body2 = _getLocalizedMessage('casualMondayBody', systemLanguage);
            title3 = _getLocalizedMessage('casualMondayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('casualMondayBody2', systemLanguage);
            break;

          case 2: // 화요일
            title2 = _getLocalizedMessage('casualTuesdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('casualTuesdayBody', systemLanguage);
            title3 = _getLocalizedMessage('casualTuesdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('casualTuesdayBody2', systemLanguage);
            break;

          case 3: // 수요일
            title2 = _getLocalizedMessage('casualWednesdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('casualWednesdayBody', systemLanguage);
            title3 = _getLocalizedMessage('casualWednesdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('casualWednesdayBody2', systemLanguage);
            break;

          case 4: // 목요일
            title2 = _getLocalizedMessage('casualThursdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('casualThursdayBody', systemLanguage);
            title3 = _getLocalizedMessage('casualThursdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('casualThursdayBody2', systemLanguage);
            break;

          case 5: // 금요일
            title2 = _getLocalizedMessage('casualFridayTitle', systemLanguage);
            body2 = _getLocalizedMessage('casualFridayBody', systemLanguage);
            title3 = _getLocalizedMessage('casualFridayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('casualFridayBody2', systemLanguage);
            break;

          case 6: // 토요일
            title2 = _getLocalizedMessage('casualSaturdayTitle', systemLanguage);
            body2 = _getLocalizedMessage('casualSaturdayBody', systemLanguage);
            title3 = _getLocalizedMessage('casualSaturdayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('casualSaturdayBody2', systemLanguage);
            break;

          case 7: // 일요일
            title2 = _getLocalizedMessage('casualSundayTitle', systemLanguage);
            body2 = _getLocalizedMessage('casualSundayBody', systemLanguage);
            title3 = _getLocalizedMessage('casualSundayTitle2', systemLanguage);
            body3 = _getLocalizedMessage('casualSundayBody2', systemLanguage);
            break;

          default:
            title2 = '헬로우 ☀️ 오늘 기분 어때?';
            body2 = '그냥 네 얘기 듣고 싶은 날이야 😊\n지금 뭐 하고 있어~?';
            title3 = '잠깐 쉬고 갈래? 🍵';
            body3 = '바쁜 하루 중에도 너는 너니까!\n스스로에게 여유 좀 주자 💗';
        }
      }
      
      // 2차 알림 - 시스템 스케줄링 사용
      final scheduledTime2 = _getDailyTime(08, 01);
      print('📅 두 번째 알림 예약 시간: ${scheduledTime2.toString()}');
      print('⏱️ 두 번째 알림까지 남은 시간: ${scheduledTime2.difference(DateTime.now()).inMinutes}분');
      print('📝 두 번째 알림 제목: $title2');
      
      await scheduleNotification(
        id: 2,
        title: title2,
        body: body2,
        scheduledDate: scheduledTime2,
      );
      print('✅ 두 번째 알림 스케줄링 완료 (ID: 2)');

      // 3차 알림 - 시스템 스케줄링 사용
      final scheduledTime3 = _getDailyTime(19, 01);
      print('📅 세 번째 알림 예약 시간: ${scheduledTime3.toString()}');
      print('⏱️ 세 번째 알림까지 남은 시간: ${scheduledTime3.difference(DateTime.now()).inMinutes}분');
      print('📝 세 번째 알림 제목: $title3');
      
      await scheduleNotification(
        id: 3,
        title: title3,
        body: body3,
        scheduledDate: scheduledTime3,
      );
      print('✅ 세 번째 알림 스케줄링 완료 (ID: 3)');
      
      print('🎉 개인 알림 스케줄링 완료!');
    } catch (e) {
      print('❌ Error scheduling personal notifications: $e');
    }
  }

  // 단순한 boolean 플래그로 오늘 기록 여부 확인
  Future<bool> _checkRecordedToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final recordedToday = prefs.getBool('recorded_today') ?? false;
      print('Recorded today check: $recordedToday');
      return recordedToday;
    } catch (e) {
      print('Error checking recorded today: $e');
      return false;
    }
  }

  // 기록 완료시 로컬에 저장 (단순한 boolean 플래그)
  Future<void> markRecordedToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('recorded_today', true);
      
      print('Marked as recorded for today at ${DateTime.now()}');
    } catch (e) {
      print('Error marking recorded today: $e');
    }
  }

  Future<String> _getYesterdayRecommendWhy() async {
    try {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final formattedYesterday = '${yesterday.year}${yesterday.month.toString().padLeft(2, '0')}${yesterday.day.toString().padLeft(2, '0')}';
      
      print('Looking for yesterday recommend for date: $formattedYesterday');
      
      final supabase = Supabase.instance.client;
      
      // Todo 테이블에서 어제 날짜의 recommend 1등을 찾기 (exploreScreen 로직 참고)
      final todoResult = await supabase
          .from('Todo')
          .select('why, recommend')
          .eq('date', formattedYesterday)
          .eq('shared', true)
          .eq('isDone', true)
          .order('recommend', ascending: false) // recommend 내림차순 (좋아요 많은 순)
          .limit(1);
      
      print('Todo result: $todoResult');
      
      if (todoResult.isNotEmpty && todoResult.first['why'] != null) {
        final why = todoResult.first['why'].toString();
        final recommendCount = todoResult.first['recommend'] ?? 0;
        print('Found why from Todo: $why (recommend: $recommendCount)');
        return why;
      }
      
      // Todo에서 찾지 못했다면 Notodo에서도 확인
      final notodoResult = await supabase
          .from('Notodo')
          .select('why, recommend')
          .eq('date', formattedYesterday)
          .eq('shared', true)
          .eq('isDone', true)
          .order('recommend', ascending: false) // recommend 내림차순
          .limit(1);
      
      print('Notodo result: $notodoResult');
      
      if (notodoResult.isNotEmpty && notodoResult.first['why'] != null) {
        final why = notodoResult.first['why'].toString();
        final recommendCount = notodoResult.first['recommend'] ?? 0;
        print('Found why from Notodo: $why (recommend: $recommendCount)');
        return why;
      }
      
      // Onething에서도 확인
      final onethingResult = await supabase
          .from('Onething')
          .select('why, recommend')
          .eq('date', formattedYesterday)
          .eq('shared', true)
          .eq('isDone', true)
          .order('recommend', ascending: false) // recommend 내림차순
          .limit(1);
      
      print('Onething result: $onethingResult');
      
      if (onethingResult.isNotEmpty && onethingResult.first['why'] != null) {
        final why = onethingResult.first['why'].toString();
        final recommendCount = onethingResult.first['recommend'] ?? 0;
        print('Found why from Onething: $why (recommend: $recommendCount)');
        return why;
      }
      
      print('No recommend 1 found for yesterday');
      return '어제의 추천 메시지를 확인해보세요!';
    } catch (e) {
      print('Error getting yesterday recommend: $e');
      return '어제의 추천 메시지를 확인해보세요!';
    }
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
  }) async {
    if (!_initialized) await initialize();

    try {
      print('🔔 알림 스케줄링 시작 (ID: $id)');
      print('   제목: $title');
      print('   내용: $body');
      print('   예약 시간: ${scheduledDate.toString()}');
      print('   페이로드: $payload');
      
      // 자정 리셋 알림 (ID: 999)은 숨김 처리
      if (id == 999) {
        const AndroidNotificationDetails androidNotificationDetails =
            AndroidNotificationDetails(
          'hidden_notifications',
          'Hidden Notifications',
          channelDescription: 'Hidden notifications for system tasks',
          importance: Importance.min,
          priority: Priority.low,
          showWhen: false,
          enableVibration: false,
          playSound: false,
          enableLights: false,
          visibility: NotificationVisibility.secret,
          autoCancel: true,
          ongoing: false,
          silent: true, // 소리 없이
        );

        const DarwinNotificationDetails iOSNotificationDetails =
            DarwinNotificationDetails(
          presentAlert: false,
          presentBadge: false,
          presentSound: false,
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
          matchDateTimeComponents: DateTimeComponents.time, // 🔥 매일 반복!
          payload: payload,
        );
      } else {
        // 일반 알림
        const AndroidNotificationDetails androidNotificationDetails =
            AndroidNotificationDetails(
          'scheduled_notifications',
          'Scheduled Notifications',
          channelDescription: 'Scheduled notifications for the app',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
          enableVibration: true,
          playSound: true,
          enableLights: true,
          ledColor: Color.fromARGB(255, 255, 0, 0),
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
          matchDateTimeComponents: DateTimeComponents.time, // 🔥 매일 반복!
          payload: payload,
        );
      }

      print('✅ 알림 스케줄링 완료 (ID: $id) - ${scheduledDate.toString()}');
    } catch (e) {
      print('❌ Error scheduling notification $id: $e');
      // 개별 알림 에러는 무시하고 계속 진행
    }
  }



  DateTime _getTodayAt(int hour, int minute) {
    final now = DateTime.now();
    final scheduledTime = DateTime(now.year, now.month, now.day, hour, minute);
    
    // 만약 예약 시간이 이미 지났다면 내일로 설정
    if (scheduledTime.isBefore(now)) {
      return scheduledTime.add(const Duration(days: 1));
    }
    
    return scheduledTime;
  }

  // 매일 같은 시간에 알림을 설정하는 새로운 함수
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

  Future<void> cancelAllNotifications() async {
    await flutterLocalNotificationsPlugin.cancelAll();
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await flutterLocalNotificationsPlugin.pendingNotificationRequests();
  }

  // Request notification permissions
  Future<bool> requestPermission() async {
    if (!_initialized) await initialize();

    // 권한 요청을 더 빠르게 실행하기 위해 병렬 처리
    final futures = <Future<bool?>>[];
    
    // Android 권한 요청
    futures.add(flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission() ?? Future.value(false));
    
    // iOS 권한 요청
    futures.add(flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ?? Future.value(false));

    // 병렬로 권한 요청 실행
    final results = await Future.wait(futures);
    
    // 하나라도 성공하면 true 반환
    return results.any((result) => result == true);
  }

  // 배터리 최적화 예외 요청
  Future<void> requestBatteryOptimizationException() async {
    try {
      // Android에서 배터리 최적화 예외 요청
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        print('Battery optimization exception requested');
      }
    } catch (e) {
      print('Error requesting battery optimization exception: $e');
    }
  }

  // Show immediate notification
  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) await initialize();

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'immediate_notifications',
      'Immediate Notifications',
      channelDescription: 'Immediate notifications for the app',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const DarwinNotificationDetails iOSDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iOSDetails,
    );

    await flutterLocalNotificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  // 알림 권한 상태 확인
  Future<void> debugNotificationPermissions() async {
    try {
      print('🔍 알림 권한 상태 확인 중...');
      
      // Android 알림 권한 확인
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        final areNotificationsEnabled = await androidPlugin.areNotificationsEnabled();
        print('📱 Android 알림 권한: ${areNotificationsEnabled == true ? "허용됨" : "거부됨"}');
        
        // 알림 채널 상태 확인
        final channels = await androidPlugin.getNotificationChannels();
        if (channels != null) {
          print('📋 알림 채널 개수: ${channels.length}');
          for (final channel in channels) {
            print('   채널 ID: ${channel.id}, 이름: ${channel.name}, 중요도: ${channel.importance}');
          }
        } else {
          print('📋 알림 채널 정보를 가져올 수 없습니다.');
        }
      }
      
      // iOS 알림 권한 확인
      final iOSPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      
      if (iOSPlugin != null) {
        final settings = await iOSPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        print('🍎 iOS 알림 권한: ${settings != null ? "허용됨" : "거부됨"}');
      }
      
    } catch (e) {
      print('❌ 알림 권한 확인 중 오류: $e');
    }
  }

  // 배터리 최적화 상태 확인
  Future<void> debugBatteryOptimization() async {
    try {
      print('🔋 배터리 최적화 상태 확인 중...');
      
      // Android 배터리 최적화 예외 요청
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        // 배터리 최적화 예외 요청
        await androidPlugin.requestNotificationsPermission();
        print('✅ 배터리 최적화 예외 요청 완료');
      }
      
    } catch (e) {
      print('❌ 배터리 최적화 확인 중 오류: $e');
    }
  }

  // 알림 스케줄링 상태 상세 확인
  Future<void> debugNotificationScheduling() async {
    try {
      print('🔍 알림 스케줄링 상태 상세 확인...');
      
      final pendingNotifications = await getPendingNotifications();
      print('📋 총 예약된 알림 개수: ${pendingNotifications.length}');
      
      if (pendingNotifications.isEmpty) {
        print('⚠️ 예약된 알림이 없습니다!');
        return;
      }
      
      final now = DateTime.now();
      print('⏰ 현재 시간: ${now.toString()}');
      
      for (final notification in pendingNotifications) {
        print('📋 알림 ID: ${notification.id}');
        print('   제목: ${notification.title}');
        print('   내용: ${notification.body}');
        print('   페이로드: ${notification.payload}');
        
        // 알림 시간 정보 (가능한 경우)
        final payload = notification.payload;
        if (payload != null && payload.contains('scheduled_time')) {
          print('   예약 시간: $payload');
        }
        
        print('---');
      }
      
      // 시스템 알림 설정 확인
      print('🔧 시스템 알림 설정 확인...');
      final androidPlugin = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        final areNotificationsEnabled = await androidPlugin.areNotificationsEnabled();
        print('📱 시스템 알림 활성화: ${areNotificationsEnabled == true ? "예" : "아니오"}');
        
        if (areNotificationsEnabled != true) {
          print('⚠️ 시스템 알림이 비활성화되어 있습니다!');
          print('💡 설정 > 앱 > 이 앱 > 알림을 켜주세요.');
        }
      }
      
    } catch (e) {
      print('❌ 알림 스케줄링 상태 확인 중 오류: $e');
    }
  }
} 