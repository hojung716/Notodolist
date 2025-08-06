import 'package:shared_preferences/shared_preferences.dart';

class UserUtils {
  /// 사용자 ID를 마스킹하여 표시 (앞 4자리 + ***)
  static String maskUserId(String? uid) {
    if (uid == null || uid.isEmpty) return '익명';
    
    if (uid.length >= 4) {
      return '${uid.substring(0, 4)}***';
    } else {
      return '${uid}***';
    }
  }

  /// 사용자 닉네임 가져오기 (닉네임이 있으면 닉네임, 없으면 마스킹된 ID)
  static Future<String> getUserDisplayName(String uid) async {
    try {
      // 먼저 SharedPreferences에서 닉네임 확인
      final prefs = await SharedPreferences.getInstance();
      final nickname = prefs.getString('nickname_$uid');
      
      if (nickname != null && nickname.isNotEmpty) {
        return nickname;
      }
      
      // 닉네임이 없으면 마스킹된 ID 반환
      return maskUserId(uid);
    } catch (e) {
      // 에러 발생 시 마스킹된 ID 반환
      return maskUserId(uid);
    }
  }

  /// 현재 사용자가 작성한 항목인지 확인
  static bool isOwnItem(String? authorId, String? currentUserId) {
    return authorId != null && currentUserId != null && authorId == currentUserId;
  }
} 