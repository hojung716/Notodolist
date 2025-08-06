import 'package:flutter/material.dart';

class ResponsiveUtils {
  static double screenWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  static double screenHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  static double getResponsiveFontSize(BuildContext context, double baseSize) {
    double screenWidth = MediaQuery.of(context).size.width;
    double scaleFactor = screenWidth / 375; // iPhone 기준
    return baseSize * scaleFactor;
  }

  static double getResponsivePadding(BuildContext context, double basePadding) {
    double screenWidth = MediaQuery.of(context).size.width;
    double scaleFactor = screenWidth / 375; // iPhone 기준
    return basePadding * scaleFactor;
  }

  static double getResponsiveMargin(BuildContext context, double baseMargin) {
    double screenWidth = MediaQuery.of(context).size.width;
    double scaleFactor = screenWidth / 375; // iPhone 기준
    return baseMargin * scaleFactor;
  }

  static double getResponsiveHeight(BuildContext context, double baseHeight) {
    double screenHeight = MediaQuery.of(context).size.height;
    double scaleFactor = screenHeight / 812; // iPhone 기준
    return baseHeight * scaleFactor;
  }

  static double getResponsiveWidth(BuildContext context, double baseWidth) {
    double screenWidth = MediaQuery.of(context).size.width;
    double scaleFactor = screenWidth / 375; // iPhone 기준
    return baseWidth * scaleFactor;
  }

  static EdgeInsets getResponsiveEdgeInsets(BuildContext context, {
    double horizontal = 16.0,
    double vertical = 8.0,
  }) {
    return EdgeInsets.symmetric(
      horizontal: getResponsivePadding(context, horizontal),
      vertical: getResponsivePadding(context, vertical),
    );
  }

  static EdgeInsets getResponsiveEdgeInsetsMargin(BuildContext context, {
    double horizontal = 16.0,
    double vertical = 8.0,
  }) {
    return EdgeInsets.symmetric(
      horizontal: getResponsiveMargin(context, horizontal),
      vertical: getResponsiveMargin(context, vertical),
    );
  }

  static double getResponsiveIconSize(BuildContext context, double baseSize) {
    double screenWidth = MediaQuery.of(context).size.width;
    double scaleFactor = screenWidth / 375; // iPhone 기준
    return baseSize * scaleFactor;
  }

  static double getResponsiveBorderRadius(BuildContext context, double baseRadius) {
    double screenWidth = MediaQuery.of(context).size.width;
    double scaleFactor = screenWidth / 375; // iPhone 기준
    return baseRadius * scaleFactor;
  }

  // 디바이스 타입 확인
  static bool isPhone(BuildContext context) {
    return MediaQuery.of(context).size.width < 600;
  }

  static bool isTablet(BuildContext context) {
    return MediaQuery.of(context).size.width >= 600 && MediaQuery.of(context).size.width < 1200;
  }

  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= 1200;
  }

  // 반응형 레이아웃을 위한 위젯 빌더
  static Widget responsiveBuilder({
    required BuildContext context,
    required Widget mobile,
    Widget? tablet,
    Widget? desktop,
  }) {
    if (isDesktop(context) && desktop != null) {
      return desktop;
    } else if (isTablet(context) && tablet != null) {
      return tablet;
    } else {
      return mobile;
    }
  }
} 