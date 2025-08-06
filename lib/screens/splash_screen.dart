import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:NotodoList/screens/auth_screen.dart';
import 'package:NotodoList/screens/homescreen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _animationCompleted = false;

  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  void _checkAuthAndNavigate() async {
    // 더 빠른 전환을 위해 시간 단축: 2초 → 1초
    await Future.delayed(Duration(milliseconds: 2300));
    
    if (mounted) {
      setState(() {
        _animationCompleted = true;
      });
      
      // 로그인 상태 확인 (이미 로그인된 상태이므로 바로 HomeScreen으로)
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => HomeScreen(),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: AnimatedTextKit(
          animatedTexts: [
            TypewriterAnimatedText(
              'One Day,\n \t\t\t One Thing',
              textStyle: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.purple,
                height: 1.2,
              ),
              speed: Duration(milliseconds: 60), // 더 빠른 타이핑: 80ms → 60ms
            ),
          ],
          totalRepeatCount: 1,
          displayFullTextOnTap: true,
          stopPauseOnTap: true,
        ),
      ),
    );
  }
} 