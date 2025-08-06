import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:NotodoList/services/ad_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class AdUtils {
  // 광고 로딩 상태 관리
  static bool _isBannerAdLoaded = false;
  static bool _isInterstitialAdLoaded = false;
  static InterstitialAd? _interstitialAd;

  // 배너 광고 로딩 상태
  static bool get isBannerAdLoaded => _isBannerAdLoaded;
  
  // 전면 광고 로딩 상태
  static bool get isInterstitialAdLoaded => _isInterstitialAdLoaded;

  // 배너 광고 로딩 상태 설정
  static void setBannerAdLoaded(bool loaded) {
    _isBannerAdLoaded = loaded;
  }

  // 전면 광고 로딩 상태 설정
  static void setInterstitialAdLoaded(bool loaded) {
    _isInterstitialAdLoaded = loaded;
  }

  // 오늘의 one thing 공유 여부 확인 (todo 또는 notodo 중 하나라도 공유했는지)
  static Future<bool> hasSharedToday() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todoShared = prefs.getBool('shared_todo_$today') ?? false;
    final notodoShared = prefs.getBool('shared_notodo_$today') ?? false;
    return todoShared || notodoShared;
  }

  // 특정 타입의 one thing 공유 완료 표시
  static Future<void> markAsSharedToday(String type) async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await prefs.setBool('shared_${type}_$today', true);
    debugPrint('Marked as shared today for $type: $today');
  }

  // 특정 타입의 one thing 공유 취소 표시
  static Future<void> unmarkAsSharedToday(String type) async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await prefs.setBool('shared_${type}_$today', false);
    debugPrint('Unmarked as shared today for $type: $today');
  }

  // 전면 광고 로드
  static Future<void> loadInterstitialAd() async {
    if (_isInterstitialAdLoaded) return;

    AdService.loadInterstitialAd(
      callback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialAdLoaded = true;
          debugPrint('Interstitial ad loaded successfully');
        },
        onAdFailedToLoad: (error) {
          _isInterstitialAdLoaded = false;
          debugPrint('Interstitial ad failed to load: $error');
        },
      ),
    );
  }

  // 전면 광고 표시 (콜백 포함) - 공유 여부 확인 후 결정
  static Future<void> showInterstitialAd({VoidCallback? onAdDismissed}) async {
    // 오늘 공유했는지 확인
    final hasShared = await hasSharedToday();
    
    debugPrint('Checking if user shared today: $hasShared');
    
    if (hasShared) {
      // 오늘 공유했으면 광고 없이 바로 콜백 실행
      debugPrint('User shared today, skipping ad');
      onAdDismissed?.call();
      return;
    }

    if (!_isInterstitialAdLoaded || _interstitialAd == null) {
      debugPrint('Interstitial ad not loaded');
      // 광고가 로드되지 않았으면 바로 콜백 실행
      onAdDismissed?.call();
      return;
    }

    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _isInterstitialAdLoaded = false;
        _interstitialAd = null;
        // 광고가 닫힌 후 콜백 실행
        onAdDismissed?.call();
        // 새로운 광고 로드
        loadInterstitialAd();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Interstitial ad failed to show: $error');
        ad.dispose();
        _isInterstitialAdLoaded = false;
        _interstitialAd = null;
        // 광고 표시 실패 시에도 콜백 실행
        onAdDismissed?.call();
      },
    );

    await _interstitialAd!.show();
  }

  // 광고 리소스 정리
  static void dispose() {
    _interstitialAd?.dispose();
    _interstitialAd = null;
    _isInterstitialAdLoaded = false;
    _isBannerAdLoaded = false;
  }

  // 광고 표시 여부 결정 (예: 사용자가 광고를 구매했는지 등)
  static bool shouldShowAds() {
    // 여기에 광고 표시 로직을 추가할 수 있습니다
    // 예: 프리미엄 사용자 체크, 광고 차단 설정 등
    return true;
  }

  // 광고 로딩 실패 시 재시도
  static Future<void> retryLoadBannerAd() async {
    _isBannerAdLoaded = false;
    // 배너 광고는 위젯에서 자동으로 재시도되므로 여기서는 상태만 리셋
  }
} 