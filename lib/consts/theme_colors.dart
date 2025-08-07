import 'package:flutter/material.dart';

class ThemeColors {
  static const String brown = 'brown';
  static const String lavender = 'lavender';
  static const String coral = 'coral';

  static const Map<String, String> themeNames = {
    brown: 'Brown [warm]',
    lavender: 'Lavender [calm]',
    coral: 'Coral [energetic]',
  };

  // 배경색
  static Color getBackgroundColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.purple.shade50;
      case coral:
        return Colors.orange.shade50;
      default: // brown
        return Colors.brown.shade50;
    }
  }

  // 앱바 배경색
  static Color getAppBarColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.purple.shade50;
      case coral:
        return Colors.orange.shade50;
      default: // brown
        return Colors.brown.shade50;
    }
  }

  // 배너 배경색
  static Color getBannerColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.purple.shade600;
      case coral:
        return Colors.orange.shade600;
      default: // brown
        return Colors.brown.shade600;
    }
  }

  // 주요 버튼 색상 (Explore 버튼)
  static Color getPrimaryButtonColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.purple.shade600;
      case coral:
        return Colors.orange.shade600;
      default: // brown
        return Colors.brown.shade600;
    }
  }

  // 보조 버튼 색상 (설정 버튼)
  static Color getSecondaryButtonColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.grey.shade600;
      case coral:
        return Colors.grey.shade600;
      default: // brown
        return Colors.grey.shade600;
    }
  }

  // 설정 화면 버튼 색상
  static Color getSettingsButtonColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.purple.shade500;
      case coral:
        return Colors.orange.shade500;
      default: // brown
        return Colors.brown.shade500;
    }
  }

  // 텍스트 색상
  static Color getTextColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.purple.shade800;
      case coral:
        return Colors.orange.shade800;
      default: // brown
        return Colors.brown.shade800;
    }
  }

  // 테마별 아이콘 색상
  static Color getIconColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.purple.shade700;
      case coral:
        return Colors.orange.shade700;
      default: // brown
        return Colors.brown.shade700;
    }
  }

  // Bottom Sheet 배경색 (보완 색상)
  static Color getBottomSheetBackgroundColor(String theme) {
    switch (theme) {
      case lavender:
        return const Color(0xFFEFC75E); // 골드
      case coral:
        return Colors.cyan.shade600; // Cyan Blue
      default: // brown
        return const Color(0xFF2E8B57); // Rich Emerald Green
    }
  }

  // Bottom Sheet 텍스트 색상 (보완 색상에 맞춤)
  static Color getBottomSheetTextColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.white; // 골드 배경에 흰색 텍스트
      case coral:
        return Colors.white; // Cyan 배경에 흰색 텍스트
      default: // brown
        return Colors.white; // Emerald 배경에 흰색 텍스트
    }
  }

  // Bottom Sheet CTA 버튼 색상 (보완 색상)
  static Color getBottomSheetCtaColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.white; // 골드 배경에 흰색 버튼
      case coral:
        return Colors.white; // Cyan 배경에 흰색 버튼
      default: // brown
        return Colors.white; // Emerald 배경에 흰색 버튼
    }
  }

  // Bottom Sheet CTA 버튼 텍스트 색상
  static Color getBottomSheetCtaTextColor(String theme) {
    switch (theme) {
      case lavender:
        return const Color(0xFFEFC75E); // 골드
      case coral:
        return Colors.cyan.shade600; // Cyan Blue
      default: // brown
        return const Color(0xFF2E8B57); // Rich Emerald Green
    }
  }

  // Bottom Sheet 취소 버튼 테두리 색상
  static Color getBottomSheetCancelBorderColor(String theme) {
    switch (theme) {
      case lavender:
        return Colors.white; // 골드 배경에 흰색 테두리
      case coral:
        return Colors.white; // Cyan 배경에 흰색 테두리
      default: // brown
        return Colors.white; // Emerald 배경에 흰색 테두리
    }
  }
} 