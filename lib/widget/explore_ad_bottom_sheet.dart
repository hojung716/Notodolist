import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/consts/theme_colors.dart';
import 'package:NotodoList/utils/ad_utils.dart';
import 'package:NotodoList/screens/exploreScreen.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:math' as math;

class ExploreAdBottomSheet extends StatefulWidget {
  final String? theme;
  
  const ExploreAdBottomSheet({super.key, this.theme});

  @override
  State<ExploreAdBottomSheet> createState() => _ExploreAdBottomSheetState();
}

class _ExploreAdBottomSheetState extends State<ExploreAdBottomSheet>
    with TickerProviderStateMixin {
  bool _isLoading = false;
  late AnimationController _breathingController;
  late AnimationController _gradientController;
  late AnimationController _particleController;
  late AnimationController _buttonPulseController;
  late AnimationController _touchEffectController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  List<Particle> _particles = [];
  List<TouchEffect> _touchEffects = [];

  @override
  void initState() {
    super.initState();
    _breathingController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _gradientController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();

    _particleController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();

    _buttonPulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _touchEffectController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _initParticles();
    _playBackgroundSound();
  }

  void _initParticles() {
    for (int i = 0; i < 15; i++) {
      _particles.add(Particle(
        x: math.Random().nextDouble() * 300,
        y: math.Random().nextDouble() * 200,
        size: math.Random().nextDouble() * 3 + 1,
        speed: math.Random().nextDouble() * 2 + 0.5,
      ));
    }
  }

  Future<void> _playBackgroundSound() async {
    try {
      // 부드러운 배경음악 (옵션)
      // await _audioPlayer.play(AssetSource('sounds/ambient.mp3'));
    } catch (e) {
      // 사운드 파일이 없어도 무시
    }
  }

  Future<void> _playButtonSound() async {
    try {
      // 버튼 클릭 사운드 (옵션)
      // await _audioPlayer.play(AssetSource('sounds/button_click.mp3'));
    } catch (e) {
      // 사운드 파일이 없어도 무시
    }
  }

  void _addTouchEffect(Offset position) {
    setState(() {
      _touchEffects.add(TouchEffect(
        x: position.dx,
        y: position.dy,
        timestamp: DateTime.now(),
      ));
    });
    _touchEffectController.forward().then((_) {
      _touchEffectController.reset();
    });
  }

  @override
  void dispose() {
    _breathingController.dispose();
    _gradientController.dispose();
    _particleController.dispose();
    _buttonPulseController.dispose();
    _touchEffectController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _breathingController,
            _gradientController,
            _particleController,
          ]),
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    ThemeColors.getBottomSheetBackgroundColor(widget.theme ?? ThemeColors.brown),
                    ThemeColors.getBottomSheetBackgroundColor(widget.theme ?? ThemeColors.brown).withOpacity(0.8),
                    ThemeColors.getBottomSheetBackgroundColor(widget.theme ?? ThemeColors.brown),
                  ],
                  stops: [
                    0.0,
                    0.5 + 0.3 * math.sin(_gradientController.value * 2 * math.pi),
                    1.0,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // 파티클 효과
                  ..._particles.map((particle) => _buildParticle(particle)),
                  
                  // 터치 효과
                  ..._touchEffects.map((effect) => _buildTouchEffect(effect)),
                  
                  // 메인 콘텐츠
                  Container(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 호흡 애니메이션이 있는 수정구슬
                        Transform.scale(
                          scale: 1.0 + 0.05 * math.sin(_breathingController.value * 2 * math.pi),
                          child: Shimmer.fromColors(
                            baseColor: Colors.white.withOpacity(0.3),
                            highlightColor: Colors.white.withOpacity(0.8),
                            child: Icon(
                              Icons.psychology,
                              color: ThemeColors.getBottomSheetTextColor(widget.theme ?? ThemeColors.brown),
                              size: 48,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // 제목
                        Text(
                          l10n.exploreAdTitle,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: ThemeColors.getBottomSheetTextColor(widget.theme ?? ThemeColors.brown),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        
                        // 설명
                        Text(
                          l10n.exploreAdDescription,
                          style: TextStyle(
                            fontSize: 16,
                            color: ThemeColors.getBottomSheetTextColor(widget.theme ?? ThemeColors.brown).withOpacity(0.9),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        
                        // 버튼들
                        Row(
                          children: [
                            // 취소 버튼
                            Expanded(
                              child: GestureDetector(
                                onTapDown: (details) => _addTouchEffect(details.localPosition),
                                child: OutlinedButton(
                                  onPressed: () {
                                    _playButtonSound();
                                    Navigator.of(context).pop();
                                  },
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: ThemeColors.getBottomSheetCancelBorderColor(widget.theme ?? ThemeColors.brown)),
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    backgroundColor: Colors.transparent,
                                  ),
                                  child: Text(
                                    l10n.cancel,
                                    style: TextStyle(
                                      color: ThemeColors.getBottomSheetTextColor(widget.theme ?? ThemeColors.brown),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            
                            // 탐방하기 버튼 (CTA)
                            Expanded(
                              child: GestureDetector(
                                onTapDown: (details) => _addTouchEffect(details.localPosition),
                                child: AnimatedBuilder(
                                  animation: _buttonPulseController,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: 1.0 + 0.1 * _buttonPulseController.value,
                                      child: ElevatedButton(
                                        onPressed: _isLoading ? null : () {
                                          _playButtonSound();
                                          _buttonPulseController.forward().then((_) {
                                            _buttonPulseController.reverse();
                                          });
                                          _watchAdAndNavigate();
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: ThemeColors.getBottomSheetCtaColor(widget.theme ?? ThemeColors.brown),
                                          foregroundColor: ThemeColors.getBottomSheetCtaTextColor(widget.theme ?? ThemeColors.brown),
                                          padding: const EdgeInsets.symmetric(vertical: 16),
                                          elevation: 8 + 4 * _buttonPulseController.value,
                                          shadowColor: ThemeColors.getBottomSheetCtaColor(widget.theme ?? ThemeColors.brown).withOpacity(0.5),
                                        ),
                                        child: _isLoading
                                            ? SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor: AlwaysStoppedAnimation<Color>(ThemeColors.getBottomSheetCtaTextColor(widget.theme ?? ThemeColors.brown)),
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    l10n.exploreNow,
                                                    style: TextStyle(fontWeight: FontWeight.w600),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Icon(
                                                    Icons.arrow_forward,
                                                    size: 16,
                                                    color: ThemeColors.getBottomSheetCtaTextColor(widget.theme ?? ThemeColors.brown),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildParticle(Particle particle) {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        final progress = (_particleController.value + particle.speed) % 1.0;
        final y = particle.y - (progress * 200);
        
        return Positioned(
          left: particle.x,
          top: y < -20 ? 200 : y,
          child: Opacity(
            opacity: 0.6,
            child: Container(
              width: particle.size,
              height: particle.size,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withOpacity(0.5),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTouchEffect(TouchEffect effect) {
    return AnimatedBuilder(
      animation: _touchEffectController,
      builder: (context, child) {
        final scale = 1.0 + _touchEffectController.value * 2;
        final opacity = 1.0 - _touchEffectController.value;
        
        return Positioned(
          left: effect.x - 10,
          top: effect.y - 10,
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: opacity,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite,
                  color: Colors.red,
                  size: 12,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _watchAdAndNavigate() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 전면 광고 표시
      await AdUtils.showInterstitialAd(
        onAdDismissed: () {
          if (mounted) {
            Navigator.of(context).pop(); // bottom sheet 닫기
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ExploreScreen()),
            );
          }
        },
      );
    } catch (e) {
      if (mounted) {
        // 광고 로드 실패 시에도 explore 화면으로 이동
        Navigator.of(context).pop();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ExploreScreen()),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

class Particle {
  double x;
  double y;
  double size;
  double speed;

  Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
  });
}

class TouchEffect {
  double x;
  double y;
  DateTime timestamp;

  TouchEffect({
    required this.x,
    required this.y,
    required this.timestamp,
  });
} 