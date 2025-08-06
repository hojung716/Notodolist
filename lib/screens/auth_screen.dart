import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:NotodoList/screens/homescreen.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  // 사용자 국가 정보 가져오기 (완전 무료)
  Future<String> _getUserCountry() async {
    try {
      // 방법 1: 완전 무료 httpbin.org 사용
      final response = await http.get(Uri.parse('http://httpbin.org/headers'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final headers = data['headers'] as Map<String, dynamic>?;
        final acceptLanguage = headers?['Accept-Language'] as String?;
        
        if (acceptLanguage != null) {
          // Accept-Language 헤더에서 국가 코드 추출
          final languages = acceptLanguage.split(',');
          for (final lang in languages) {
            final parts = lang.trim().split('-');
            if (parts.length > 1) {
              final countryCode = parts[1].toUpperCase();
              print('httpbin 기반 국가 추정: $countryCode');
              return countryCode;
            }
          }
        }
      }
    } catch (e) {
      print('httpbin 기반 국가 추정 실패: $e');
    }

    try {
      // 방법 2: 디바이스 로케일 기반 국가 추정
      final locale = Platform.localeName;
      final countryCode = locale.split('_').last.toUpperCase();
      print('디바이스 로케일 기반 국가 추정: $countryCode');
      return countryCode;
    } catch (e) {
      print('디바이스 로케일 기반 국가 추정 실패: $e');
    }

    // 기본값
    return 'KR';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0),
        child: Column(
          children: [
            // 상단 여백
            SizedBox(height: 100),

            // 중간 상단에 애니메이션 텍스트
            Expanded(
              child: Center(
                child: AnimatedTextKit(
                  animatedTexts: [
                    TypewriterAnimatedText(
                      'One Day,\n \t\t\t One Thing',
                      textStyle: TextStyle(
                        fontSize: 35,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                        height: 1.2,
                      ),
                      speed: Duration(milliseconds: 140),
                    ),
                  ],
                  repeatForever: true,
                  // totalRepeatCount: 3,
                  displayFullTextOnTap: true,
                  stopPauseOnTap: true,
                ),
              ),
            ),

            // 하단에 구글 로그인 버튼
            Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewPadding.bottom + 32),
              child: _GoogleSignInButton(
                onPressed: () {
                  onGoogleLoginPressed(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  onGoogleLoginPressed(BuildContext context) async {
    try {
      print('=== 네이티브 Google 로그인 시작 ===');

      // Google Sign In 초기화
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
        serverClientId:
            '617770932255-p6ptbobmhqlqutm2t196vpgdotkslhpv.apps.googleusercontent.com', // 새로운 웹 클라이언트 ID
      );

      // 기존 로그인 해제 (계정 선택 화면이 나오도록)
      await googleSignIn.signOut();
      
      // 네이티브 Google 로그인 실행
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        print('Google 로그인 취소됨');
        return;
      }

      print('Google 로그인 성공: ${googleUser.email}');

      // Google 인증 토큰 가져오기
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      print(
          'Google Auth - ID Token: ${googleAuth.idToken != null ? "있음" : "없음"}');
      print(
          'Google Auth - Access Token: ${googleAuth.accessToken != null ? "있음" : "없음"}');

      // Supabase에 Google 토큰으로 로그인
      if (googleAuth.idToken == null) {
        print('Google ID Token이 null입니다. 다른 방법으로 시도합니다.');

        // Google 사용자 정보로 Supabase에 직접 로그인 시도
        try {
          final AuthResponse response =
              await Supabase.instance.client.auth.signUp(
            email: googleUser.email,
            password:
                'google_signin_${DateTime.now().millisecondsSinceEpoch}', // 임시 비밀번호
            data: {
              'full_name': googleUser.displayName,
              'avatar_url': googleUser.photoUrl,
              'provider': 'google',
            },
          );

          print('Supabase 회원가입 성공: ${response.user?.email}');

          // 로그인 성공 후 사용자 정보 저장
          final currentUser = response.user;
          if (currentUser != null) {
            try {
              // 사용자 국가 정보 가져오기
              final countryCode = await _getUserCountry();
              
              // 사용자 메타데이터에 국가 정보 저장
              final updateResponse = await Supabase.instance.client.auth.updateUser(
                UserAttributes(
                  data: {
                    'country_code': countryCode,
                    'last_login': DateTime.now().toIso8601String(),
                  },
                ),
              );

              if (kDebugMode) {
                print('✅ 로그인 후 사용자 정보 저장 완료 (국가: $countryCode)');
                print('📊 저장된 사용자 메타데이터: ${updateResponse.user?.userMetadata}');
              }
            } catch (e) {
              print('사용자 정보 저장 실패: $e');
            }
          }

          Navigator.of(context)
              .pushReplacement(MaterialPageRoute(builder: (_) => HomeScreen()));
          return;
        } catch (e) {
          print('Supabase 회원가입 실패: $e');

          // 이미 존재하는 사용자인 경우 로그인 시도
          try {
            final AuthResponse response =
                await Supabase.instance.client.auth.signInWithPassword(
              email: googleUser.email,
              password:
                  'google_signin_${DateTime.now().millisecondsSinceEpoch}',
            );

            print('Supabase 로그인 성공: ${response.user?.email}');

            // 로그인 성공 후 사용자 정보 저장
            final currentUser = response.user;
            if (currentUser != null) {
              try {
                // 사용자 국가 정보 가져오기
                final countryCode = await _getUserCountry();
                
                // 사용자 메타데이터에 국가 정보 저장
                final updateResponse = await Supabase.instance.client.auth.updateUser(
                  UserAttributes(
                    data: {
                      'country_code': countryCode,
                      'last_login': DateTime.now().toIso8601String(),
                    },
                  ),
                );

                if (kDebugMode) {
                  print('✅ 로그인 후 사용자 정보 저장 완료 (국가: $countryCode)');
                  print('📊 저장된 사용자 메타데이터: ${updateResponse.user?.userMetadata}');
                }
              } catch (e) {
                print('사용자 정보 저장 실패: $e');
              }
            }

            Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => HomeScreen()));
            return;
          } catch (loginError) {
            print('Supabase 로그인도 실패: $loginError');
          }
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Google 로그인을 완료할 수 없습니다. 다시 시도해주세요.')),
        );
        return;
      }

      final AuthResponse response =
          await Supabase.instance.client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: googleAuth.idToken!,
        accessToken: googleAuth.accessToken,
      );

      print('Supabase 로그인 성공: ${response.user?.email}');

      // 로그인 성공 후 사용자 정보 저장
      final currentUser = response.user;
      if (currentUser != null) {
        try {
          // 사용자 국가 정보 가져오기
          final countryCode = await _getUserCountry();
          
          // 사용자 메타데이터에 국가 정보 저장
          final updateResponse = await Supabase.instance.client.auth.updateUser(
            UserAttributes(
              data: {
                'country_code': countryCode,
                'last_login': DateTime.now().toIso8601String(),
              },
            ),
          );

          if (kDebugMode) {
            print('✅ 로그인 후 사용자 정보 저장 완료 (국가: $countryCode)');
            print('📊 저장된 사용자 메타데이터: ${updateResponse.user?.userMetadata}');
          }
        } catch (e) {
          print('사용자 정보 저장 실패: $e');
        }
      }

      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => HomeScreen()));
    } catch (e) {
      print('Supabase OAuth 실패: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('로그인 실패: $e')),
      );
    }
  }
}

// 구글 공식 스타일 버튼 Flutter 위젯
class _GoogleSignInButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _GoogleSignInButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: Ink(
          decoration: BoxDecoration(
            color: Color(0xFF8e24aa), // 보라색 배경
            border:
                Border.all(color: Color(0xFF7b1fa2), width: 1.5), // 진한 보라 테두리
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF8e24aa).withOpacity(0.18),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Container(
            constraints: BoxConstraints(maxWidth: 400, minWidth: 180),
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 구글 아이콘: 흰색 원 배경에 컬러 로고
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.string(_googleSvg, width: 20, height: 20),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Sign in with Google',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 0.5,
                      overflow: TextOverflow.ellipsis,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 2,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const String _googleSvg =
    '''<svg version="1.1" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" xmlns:xlink="http://www.w3.org/1999/xlink" style="display: block;"><path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"></path><path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"></path><path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"></path><path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"></path><path fill="none" d="M0 0h48v48H0z"></path></svg>''';
