import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'dart:async';
import 'dart:io';

class AdService {
  static const String _testBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  
  // 실제 광고 ID (배포시 사용)
  static const String _productionBannerAdUnitId = 'ca-app-pub-5382637942532332/8241140377';
  static const String _productionInterstitialAdUnitId = 'ca-app-pub-5382637942532332/5699238522';
  
  static bool _isInitialized = false;
  static int _bannerRetryCount = 0;
  static const int _maxRetryCount = 5; // 재시도 횟수 증가
  static Timer? _healthCheckTimer;
  static DateTime? _lastSuccessfulAdLoad;
  static bool _isNetworkAvailable = true;
  static Timer? _networkCheckTimer;
  static Timer? _autoRecoveryTimer;
  static int _consecutiveFailures = 0;
  static const int _maxConsecutiveFailures = 5;
  
  // 개발 모드인지 확인
  static bool get isDebugMode {
    return kDebugMode;
  }
  
  // 배너 광고 ID 반환
  static String get bannerAdUnitId {
    return isDebugMode ? _testBannerAdUnitId : _productionBannerAdUnitId;
  }
  
  // 전면 광고 ID 반환
  static String get interstitialAdUnitId {
    return isDebugMode ? _testInterstitialAdUnitId : _productionInterstitialAdUnitId;
  }
  
  // 네트워크 연결 상태 확인
  static Future<bool> _checkNetworkConnectivity() async {
    try {
      final result = await InternetAddress.lookup('google.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException catch (_) {
      return false;
    }
  }
  
  // 네트워크 상태 모니터링 시작
  static void _startNetworkMonitoring() {
    _networkCheckTimer?.cancel();
    _networkCheckTimer = Timer.periodic(Duration(minutes: 5), (timer) async {
      final isConnected = await _checkNetworkConnectivity();
      if (_isNetworkAvailable != isConnected) {
        _isNetworkAvailable = isConnected;
        debugPrint('Network connectivity changed: $_isNetworkAvailable');
        
        // 네트워크가 복구되면 광고 서비스 재초기화
        if (isConnected && !_isInitialized) {
          debugPrint('Network restored, initializing ad service...');
          _consecutiveFailures = 0; // 네트워크 복구 시 실패 카운트 리셋
          initialize();
        }
      }
    });
  }
  
  // 자동 복구 타이머 시작
  static void _startAutoRecoveryTimer() {
    _autoRecoveryTimer?.cancel();
    _autoRecoveryTimer = Timer.periodic(Duration(minutes: 15), (timer) {
      if (_isNetworkAvailable && _isInitialized) {
        _checkAndRecoverAdService();
      }
    });
  }
  
  // 광고 서비스 상태 확인 및 복구
  static void _checkAndRecoverAdService() {
    if (!_isNetworkAvailable || !_isInitialized) {
      return; // 네트워크가 없거나 초기화되지 않았으면 체크하지 않음
    }
    
    final now = DateTime.now();
    final timeSinceLastAd = _lastSuccessfulAdLoad != null 
        ? now.difference(_lastSuccessfulAdLoad!).inMinutes 
        : 999;
    
    debugPrint('Auto recovery check - Time since last ad: ${timeSinceLastAd} minutes');
    debugPrint('Consecutive failures: $_consecutiveFailures');
    
    // 30분 이상 광고 로드가 없거나 연속 실패가 많으면 강제 재초기화
    if (timeSinceLastAd > 30 || _consecutiveFailures >= _maxConsecutiveFailures) {
      debugPrint('Auto recovery triggered - reinitializing ad service...');
      _forceReinitializeAdService();
    }
  }
  
  // 강제 재초기화
  static Future<void> _forceReinitializeAdService() async {
    try {
      debugPrint('Force reinitializing AdService...');
      _isInitialized = false;
      _bannerRetryCount = 0;
      _consecutiveFailures = 0;
      
      // 네트워크 연결 재확인
      _isNetworkAvailable = await _checkNetworkConnectivity();
      if (!_isNetworkAvailable) {
        debugPrint('No network connectivity, skipping force reinitialization');
        return;
      }
      
      await MobileAds.instance.initialize();
      _isInitialized = true;
      _lastSuccessfulAdLoad = DateTime.now();
      debugPrint('AdService force reinitialized successfully');
    } catch (e) {
      debugPrint('AdService force reinitialization failed: $e');
    }
  }
  
  // 광고 초기화
  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    // 네트워크 연결 확인
    _isNetworkAvailable = await _checkNetworkConnectivity();
    if (!_isNetworkAvailable) {
      debugPrint('No network connectivity, skipping ad service initialization');
      return; // 네트워크가 없으면 초기화하지 않고 종료
    }
    
    try {
      debugPrint('Initializing AdService...');
      await MobileAds.instance.initialize();
      _isInitialized = true;
      _lastSuccessfulAdLoad = DateTime.now();
      _consecutiveFailures = 0;
      debugPrint('AdService initialized successfully');
      debugPrint('Using ad unit ID: $bannerAdUnitId');
      
      // 광고 상태 체크 타이머 시작
      _startHealthCheckTimer();
      
      // 네트워크 모니터링 시작
      _startNetworkMonitoring();
      
      // 자동 복구 타이머 시작
      _startAutoRecoveryTimer();
    } catch (e) {
      debugPrint('AdService initialization failed: $e');
      _isInitialized = false;
    }
  }
  
  // 광고 상태 체크 타이머 시작
  static void _startHealthCheckTimer() {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = Timer.periodic(Duration(minutes: 5), (timer) {
      _checkAdServiceHealth();
    });
  }
  
  // 광고 서비스 상태 체크
  static void _checkAdServiceHealth() {
    if (!_isNetworkAvailable || !_isInitialized) {
      return; // 네트워크가 없거나 초기화되지 않았으면 체크하지 않음
    }
    
    final now = DateTime.now();
    final timeSinceLastAd = _lastSuccessfulAdLoad != null 
        ? now.difference(_lastSuccessfulAdLoad!).inMinutes 
        : 999;
    
    debugPrint('AdService health check - Time since last ad: ${timeSinceLastAd} minutes');
    debugPrint('Consecutive failures: $_consecutiveFailures');
    
    // 20분 이상 광고 로드가 없으면 서비스 재초기화
    if (timeSinceLastAd > 20) {
      debugPrint('AdService health check - Reinitializing due to long time without ads');
      _reinitializeAdService();
    }
  }
  
  // 광고 서비스 재초기화
  static Future<void> _reinitializeAdService() async {
    try {
      debugPrint('Reinitializing AdService...');
      _isInitialized = false;
      _bannerRetryCount = 0;
      
      // 네트워크 연결 재확인
      _isNetworkAvailable = await _checkNetworkConnectivity();
      if (!_isNetworkAvailable) {
        debugPrint('No network connectivity, skipping reinitialization');
        return;
      }
      
      await MobileAds.instance.initialize();
      _isInitialized = true;
      _lastSuccessfulAdLoad = DateTime.now();
      debugPrint('AdService reinitialized successfully');
    } catch (e) {
      debugPrint('AdService reinitialization failed: $e');
    }
  }
  
  // 배너 광고 생성 (개선된 재시도 로직 포함)
  static BannerAd createBannerAd({
    AdSize size = AdSize.banner,
    AdRequest? request,
    BannerAdListener? listener,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: size,
      request: request ?? const AdRequest(),
      listener: listener ?? BannerAdListener(
        onAdLoaded: (ad) {
          debugPrint('Banner ad loaded successfully');
          _bannerRetryCount = 0; // 성공시 재시도 카운트 리셋
          _consecutiveFailures = 0; // 성공시 연속 실패 카운트 리셋
          _lastSuccessfulAdLoad = DateTime.now();
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner ad failed to load: $error');
          _bannerRetryCount++;
          _consecutiveFailures++;
          
          // 개선된 재시도 로직
          if (_bannerRetryCount < _maxRetryCount) {
            final delaySeconds = _bannerRetryCount * 5; // 점진적 지연
            debugPrint('Retrying banner ad load after $delaySeconds seconds... (attempt $_bannerRetryCount/$_maxRetryCount)');
            Future.delayed(Duration(seconds: delaySeconds), () {
              if (_isInitialized && _isNetworkAvailable) {
                createBannerAd(size: size, request: request, listener: listener).load();
              }
            });
          } else {
            debugPrint('Banner ad failed after $_maxRetryCount attempts, resetting...');
            _bannerRetryCount = 0;
            // 최대 재시도 후 서비스 재초기화
            Future.delayed(Duration(seconds: 30), () {
              _reinitializeAdService();
            });
          }
          
          ad.dispose();
        },
        onAdOpened: (ad) => debugPrint('Banner ad opened'),
        onAdClosed: (ad) => debugPrint('Banner ad closed'),
      ),
    );
  }
  
  // 전면 광고 로드 (개선된 재시도 로직 포함)
  static void loadInterstitialAd({
    AdRequest? request,
    InterstitialAdLoadCallback? callback,
  }) {
    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: request ?? const AdRequest(),
      adLoadCallback: callback ?? InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('Interstitial ad loaded successfully');
          _consecutiveFailures = 0; // 성공시 연속 실패 카운트 리셋
          _lastSuccessfulAdLoad = DateTime.now();
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('Interstitial ad dismissed');
              ad.dispose();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('Interstitial ad failed to show: $error');
              ad.dispose();
            },
          );
        },
        onAdFailedToLoad: (error) {
          debugPrint('Interstitial ad failed to load: $error');
          _consecutiveFailures++;
          // 재시도 로직
          Future.delayed(Duration(seconds: 5), () {
            if (_isInitialized && _isNetworkAvailable) {
              loadInterstitialAd(request: request, callback: callback);
            }
          });
        },
      ),
    );
  }
  
  // 광고 로드 상태 확인
  static bool get isInitialized => _isInitialized;
  
  // 네트워크 연결 상태 확인
  static bool get isNetworkAvailable => _isNetworkAvailable;
  
  // 마지막 성공적인 광고 로드 시간
  static DateTime? get lastSuccessfulAdLoad => _lastSuccessfulAdLoad;
  
  // 연속 실패 횟수
  static int get consecutiveFailures => _consecutiveFailures;
  
  // 광고 서비스 정리
  static void dispose() {
    _healthCheckTimer?.cancel();
    _networkCheckTimer?.cancel();
    _autoRecoveryTimer?.cancel();
    _isInitialized = false;
    _bannerRetryCount = 0;
    _consecutiveFailures = 0;
    _lastSuccessfulAdLoad = null;
  }
  
  // 테스트 광고 로드 (개발용)
  static void loadTestAds() {
    if (!_isInitialized) {
      debugPrint('AdService not initialized. Call initialize() first.');
      return;
    }
    
    // 테스트 배너 광고 로드
    final bannerAd = createBannerAd();
    bannerAd.load();
    
    // 테스트 전면 광고 로드
    loadInterstitialAd();
  }
} 