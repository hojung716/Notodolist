import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:NotodoList/services/ad_service.dart';
import 'package:NotodoList/consts/theme_colors.dart';
import 'dart:async';

class BannerAdWidget extends StatefulWidget {
  final String? theme; // 테마 파라미터 추가
  
  const BannerAdWidget({
    Key? key, 
    this.theme,
  }) : super(key: key);

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  Timer? _refreshTimer;
  Timer? _retryTimer;
  DateTime? _lastAdLoadTime;
  static int _instanceCounter = 0;
  late final int _instanceId;
  late final String _uniqueKey;
  int _retryCount = 0;
  static const int _maxRetryCount = 10; // 재시도 횟수 증가
  bool _showFallbackMessage = false;
  String _lastError = '';

  @override
  void initState() {
    super.initState();
    _instanceId = ++_instanceCounter;
    _uniqueKey = 'banner_ad_${_instanceId}_${DateTime.now().millisecondsSinceEpoch}';
    _loadAd();
    _startRefreshTimer();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _retryTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  void _loadAd() {
    // 이미 로딩 중이면 중복 로드 방지
    if (_isLoading) return;
    
    // AdService가 초기화되지 않았으면 재초기화 시도
    if (!AdService.isInitialized) {
      debugPrint('AdService not initialized, attempting to reinitialize...');
      AdService.initialize().then((_) {
        if (mounted) {
          _loadAd();
        }
      });
      return;
    }
    
    // 네트워크 연결 확인
    if (!AdService.isNetworkAvailable) {
      debugPrint('No network connectivity, delaying ad load...');
      _showFallbackMessage = true;
      setState(() {});
      
      // 30초 후 네트워크 재확인
      Timer(Duration(seconds: 30), () {
        if (mounted) {
          _loadAd();
        }
      });
      return;
    }
    
    debugPrint('Loading banner ad... (attempt ${_retryCount + 1}/$_maxRetryCount)');
    _isLoading = true;
    _showFallbackMessage = false;
    
    // 이전 광고 정리
    if (_bannerAd != null) {
      _bannerAd!.dispose();
      _bannerAd = null;
    }

    setState(() {
      _isLoaded = false;
    });

    // 광고 로드 타임아웃 설정 (15초로 증가)
    Timer? timeoutTimer;
    timeoutTimer = Timer(Duration(seconds: 15), () {
      if (mounted && _isLoading) {
        setState(() {
          _isLoading = false;
          _showFallbackMessage = true;
          _lastError = 'Timeout';
        });
        debugPrint('Banner ad load timeout');
        _bannerAd?.dispose();
        _bannerAd = null;
        
        // 타임아웃 후 재시도
        _scheduleRetry();
      }
    });

    _bannerAd = AdService.createBannerAd(
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          timeoutTimer?.cancel(); // 타임아웃 타이머 취소
          if (mounted) {
            setState(() {
              _isLoaded = true;
              _isLoading = false;
              _lastAdLoadTime = DateTime.now();
              _retryCount = 0; // 성공시 재시도 카운트 리셋
              _showFallbackMessage = false;
              _lastError = '';
            });
            debugPrint('Banner ad loaded successfully at ${_lastAdLoadTime}');
          }
        },
        onAdFailedToLoad: (ad, error) {
          timeoutTimer?.cancel(); // 타임아웃 타이머 취소
          if (mounted) {
            setState(() {
              _isLoaded = false;
              _isLoading = false;
              _showFallbackMessage = true;
              _lastError = error.message ?? 'Unknown error';
            });
          }
          debugPrint('Banner ad failed to load: $error');
          ad.dispose();
          
          // 재시도 로직
          _scheduleRetry();
        },
      ),
    );
    
    _bannerAd?.load();
  }

  void _scheduleRetry() {
    _retryCount++;
    
    if (_retryCount < _maxRetryCount) {
      // 점진적 지연 시간 (5초부터 시작해서 최대 60초까지)
      final delaySeconds = (_retryCount * 5).clamp(5, 60);
      debugPrint('Scheduling banner ad retry in $delaySeconds seconds... (attempt $_retryCount/$_maxRetryCount)');
      
      _retryTimer?.cancel();
      _retryTimer = Timer(Duration(seconds: delaySeconds), () {
        if (mounted && !_isLoading) {
          _loadAd();
        }
      });
    } else {
      debugPrint('Banner ad failed after $_maxRetryCount attempts, resetting...');
      _retryCount = 0;
      
      // 최대 재시도 후 2분 후 다시 시도
      _retryTimer?.cancel();
      _retryTimer = Timer(Duration(minutes: 2), () {
        if (mounted) {
          _retryCount = 0;
          _loadAd();
        }
      });
    }
  }

  void _startRefreshTimer() {
    _refreshTimer = Timer.periodic(Duration(minutes: 2), (timer) {
      if (mounted && !_isLoading) {
        debugPrint('Scheduled banner ad refresh...');
        _loadAd();
      } else if (!mounted) {
        timer.cancel();
      }
    });
  }

  void _manualRetry() {
    if (!_isLoading) {
      debugPrint('Manual retry triggered by user');
      _retryCount = 0;
      _loadAd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTheme = widget.theme ?? ThemeColors.brown;
    
    // 광고가 로드되지 않았거나 로딩 중인 경우
    if (!_isLoaded || _bannerAd == null) {
      return Container(
        width: double.infinity,
        color: ThemeColors.getBackgroundColor(currentTheme),
        child: SafeArea(
          top: false,
          child: Container(
            height: 50,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isLoading ? 'Loading...' : 'Preparing...',
                    style: TextStyle(color: Colors.grey),
                  ),
                  if (_showFallbackMessage && !_isLoading) ...[
                    SizedBox(height: 2),
                    GestureDetector(
                      onTap: _manualRetry,
                      child: Text(
                        'Tap to retry',
                        style: TextStyle(
                          color: Colors.blue,
                          fontSize: 10,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                  if (kDebugMode) ...[
                    SizedBox(height: 2),
                    Text(
                      'AdUnitId: ${AdService.bannerAdUnitId}',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    Text(
                      'Retry: $_retryCount/$_maxRetryCount',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    if (_lastError.isNotEmpty)
                      Text(
                        'Error: $_lastError',
                        style: TextStyle(color: Colors.red, fontSize: 10),
                      ),
                    if (AdService.lastSuccessfulAdLoad != null)
                      Text(
                        'Last success: ${AdService.lastSuccessfulAdLoad!.difference(DateTime.now()).inMinutes.abs()}min ago',
                        style: TextStyle(color: Colors.grey, fontSize: 10),
                      ),
                    Text(
                      'Network: ${AdService.isNetworkAvailable ? 'OK' : 'No'}',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    // 광고가 로드된 경우
    return Container(
      width: double.infinity,
      color: ThemeColors.getBackgroundColor(currentTheme),
      child: SafeArea(
        top: false,
        child: Container(
          width: _bannerAd!.size.width.toDouble(),
          height: _bannerAd!.size.height.toDouble(),
          child: AdWidget(
            key: ValueKey(_uniqueKey),
            ad: _bannerAd!,
          ),
        ),
      ),
    );
  }
} 