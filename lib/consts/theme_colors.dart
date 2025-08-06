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
} 