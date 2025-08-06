import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/consts/theme_colors.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:NotodoList/utils/locale_utils.dart';
import 'package:NotodoList/screens/auth_screen.dart';


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _nicknameController = TextEditingController();
  String _currentNickname = '';
  String _currentTheme = ThemeColors.brown;
  bool _isLoading = false;
  


  @override
  void initState() {
    super.initState();
    _loadCurrentNickname();
    _loadCurrentTheme();
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentNickname() async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser != null) {
      final userId = currentUser.id;
      final nickname = prefs.getString('nickname_$userId') ?? '';
      setState(() {
        _currentNickname = nickname;
        _nicknameController.text = nickname;
      });
    }
  }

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



  Future<void> _saveNickname() async {
    if (_nicknameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.pleaseEnterNickname),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        final userId = currentUser.id;
        final newNickname = _nicknameController.text.trim();
        
        // SharedPreferences에 저장
        await prefs.setString('nickname_$userId', newNickname);
        
        // Supabase의 author_nickname 필드 업데이트
        final supabase = Supabase.instance.client;
        await supabase
            .from('Todo')
            .update({'author_nickname': newNickname})
            .eq('author', userId);
        
        setState(() {
          _currentNickname = newNickname;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.nicknameSaved),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.nicknameSaveFailed),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveTheme(String theme) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        final userId = currentUser.id;
        await prefs.setString('theme_$userId', theme);
        
        setState(() {
          _currentTheme = theme;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.themeSaveFailed),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.logoutConfirm),
        content: Text(AppLocalizations.of(context)!.logoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppLocalizations.of(context)!.logout),
          ),
        ],
      ),
    );

    if (confirmed == true) {

      await Supabase.instance.client.auth.signOut();
      if (mounted) {
        // 인증 화면으로 이동
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => AuthScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = Supabase.instance.client.auth.currentUser;
    final userEmail = currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: ThemeColors.getAppBarColor(_currentTheme), // AppBar와 동일한 색상
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settings),
        centerTitle: true,
        backgroundColor: ThemeColors.getAppBarColor(_currentTheme),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ThemeColors.getIconColor(_currentTheme)),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // 프로필 섹션
              Container(
                width: double.infinity,
                margin: ResponsiveUtils.getResponsiveEdgeInsetsMargin(context, horizontal: 16, vertical: 16),
                padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 20, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 16)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // 프로필 아바타
                    Container(
                      width: ResponsiveUtils.getResponsiveWidth(context, 80),
                      height: ResponsiveUtils.getResponsiveHeight(context, 80),
                      decoration: BoxDecoration(
                        color: ThemeColors.getBackgroundColor(_currentTheme),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person,
                        size: ResponsiveUtils.getResponsiveIconSize(context, 40),
                        color: ThemeColors.getIconColor(_currentTheme),
                      ),
                    ),
                    SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 16)),
                    // 이메일
                    Text(
                      userEmail,
                      style: TextStyle(
                        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 8)),
                    // 사용자 ID (짧은 버전)
                    Text(
                      'ID: ${currentUser?.id.substring(0, 8)}...',
                      style: TextStyle(
                        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),

              // 닉네임 설정 섹션
              Container(
                width: double.infinity,
                margin: ResponsiveUtils.getResponsiveEdgeInsetsMargin(context, horizontal: 16, vertical: 0),
                padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 20, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.nicknameSettings,
                      style: TextStyle(
                        fontSize: ResponsiveUtils.getResponsiveFontSize(context, 18),
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.getTextColor(_currentTheme),
                      ),
                    ),
                    SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 16)),
                    TextField(
                      controller: _nicknameController,
                      decoration: InputDecoration(
                        labelText: AppLocalizations.of(context)!.nickname,
                        hintText: AppLocalizations.of(context)!.enterNickname,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          borderSide: BorderSide(color: ThemeColors.getSettingsButtonColor(_currentTheme)),
                        ),
                      ),
                    ),
                    SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 16)),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveNickname,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ThemeColors.getSettingsButtonColor(_currentTheme),
                          foregroundColor: Colors.white,
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 0, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                          ),
                        ),
                        child: _isLoading
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Text(AppLocalizations.of(context)!.save),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // 테마 설정 섹션
              Container(
                width: double.infinity,
                margin: EdgeInsets.symmetric(horizontal: 16),
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.themeSettings,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.getTextColor(_currentTheme),
                      ),
                    ),
                    SizedBox(height: 16),
                    ...ThemeColors.themeNames.entries.map((entry) {
                      final isSelected = entry.key == _currentTheme;
                      return Container(
                        margin: EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () => _saveTheme(entry.key),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isSelected ? ThemeColors.getBackgroundColor(_currentTheme) : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? ThemeColors.getSettingsButtonColor(_currentTheme) : Colors.grey.shade300,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                // 테마 색상 미리보기
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: ThemeColors.getBannerColor(entry.key),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Text(
                                  entry.value,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                    color: isSelected ? ThemeColors.getTextColor(_currentTheme) : Colors.grey.shade700,
                                  ),
                                ),
                                Spacer(),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle,
                                    color: ThemeColors.getSettingsButtonColor(_currentTheme),
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),

              SizedBox(height: 16),



              SizedBox(height: 16),

              // 앱 정보 섹션
              Container(
                width: double.infinity,
                margin: EdgeInsets.symmetric(horizontal: 16),
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '앱 정보',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.getTextColor(_currentTheme),
                      ),
                    ),
                    SizedBox(height: 16),
                    _buildInfoRow('App Version', '1.0.0'),
                    _buildInfoRow('Company', 'Todo App Team'),
                    _buildInfoRow('Contact', 'wowow716@gmail.com'),
                  ],
                ),
              ),

              SizedBox(height: 16),

              // // 알림 테스트 버튼
              // Container(
              //   width: double.infinity,
              //   margin: EdgeInsets.symmetric(horizontal: 16),
              //   child: ElevatedButton(
              //     onPressed: () {
              //       Navigator.push(
              //         context,
              //         MaterialPageRoute(
              //           builder: (context) => const NotificationTestScreen(),
              //         ),
              //       );
              //     },
              //     style: ElevatedButton.styleFrom(
              //       backgroundColor: Colors.blue.shade600,
              //       foregroundColor: Colors.white,
              //       padding: EdgeInsets.symmetric(vertical: 16),
              //       shape: RoundedRectangleBorder(
              //         borderRadius: BorderRadius.circular(12),
              //       ),
              //     ),
              //     child: Row(
              //       mainAxisAlignment: MainAxisAlignment.center,
              //       children: [
              //         Icon(Icons.notifications, size: 20),
              //         SizedBox(width: 8),
              //         Text('알림 테스트'),
              //       ],
              //     ),
              //   ),
              // ),

              SizedBox(height: 16),

              // FCM 테스트 버튼들


              SizedBox(height: 16),

              // 로그아웃 버튼
              Container(
                width: double.infinity,
                margin: EdgeInsets.symmetric(horizontal: 16),
                child: ElevatedButton(
                  onPressed: _signOut,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.logout, size: 20),
                      SizedBox(width: 8),
                      Text(AppLocalizations.of(context)!.logout),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: ThemeColors.getTextColor(_currentTheme),
            ),
          ),
        ],
      ),
    );
  }
} 