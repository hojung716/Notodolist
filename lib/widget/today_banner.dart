import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:NotodoList/consts/colors.dart';
import 'package:NotodoList/consts/theme_colors.dart';

class TodayBanner extends StatelessWidget {
  final DateTime selectedDate;
  final String? theme; // 테마 파라미터 추가
  
  const TodayBanner({
    super.key, 
    required this.selectedDate, 
    this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final currentTheme = theme ?? ThemeColors.brown;
    final textStyle = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
    );

    return Container(
      color: ThemeColors.getBannerColor(currentTheme),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '${selectedDate.year}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.day.toString().padLeft(2, '0')}',
                style: textStyle,
              ),
            ),
            Text(
              AppLocalizations.of(context)!.todayMotivationQuote,
              style: textStyle,
            ),
          ],
        ),
      ),
    );
  }
}
