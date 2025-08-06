import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:NotodoList/riverpod/schedule_provider.dart';
import 'package:NotodoList/riverpod/selected_provider.dart';
import 'package:NotodoList/model/schedule.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:NotodoList/consts/theme_colors.dart';

class IPhoneStyleInput extends ConsumerStatefulWidget {
  final DateTime selectedDate;
  final VoidCallback? onInputComplete;
  final String? theme; // 테마 파라미터 추가

  const IPhoneStyleInput({
    Key? key,
    required this.selectedDate,
    this.onInputComplete,
    this.theme, // 테마 파라미터 추가
  }) : super(key: key);

  @override
  ConsumerState<IPhoneStyleInput> createState() => _IPhoneStyleInputState();
}

class _IPhoneStyleInputState extends ConsumerState<IPhoneStyleInput> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _saveSchedule() async {
    final content = _textController.text.trim();
    if (content.isEmpty) return;

    final supabase = Supabase.instance.client;
    final userId = supabase.auth.currentUser?.id;

    try {
      // 기존 bottom sheet와 동일한 방식으로 저장
              final schedule = ScheduleModel(
        id: Uuid().v4(),
        content: content,
        date: widget.selectedDate,
        startTime: 0, // 기본값
        category: '',
        isDone: false,
      );
      
      final data = schedule.toJson();
      data.remove('category'); // category 제거
      
      await supabase.from('Todo').insert(data);

      _textController.clear();
      
      // 키보드 닫기
      FocusScope.of(context).unfocus();
      
      ref.refresh(scheduleListProvider(widget.selectedDate));
      ref.refresh(sideDishCountProvider(widget.selectedDate));
      widget.onInputComplete?.call();
    } catch (e) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.errorOccurred}: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      margin: ResponsiveUtils.getResponsiveEdgeInsetsMargin(context, horizontal: 16, vertical: 8),
      height: ResponsiveUtils.getResponsiveHeight(context, 60), // 반응형 높이
      decoration: BoxDecoration(
        color: Colors.transparent, // 배경을 투명하게 변경
        borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 16)),
        border: Border.all(
          color: _isFocused ? ThemeColors.getPrimaryButtonColor(widget.theme ?? ThemeColors.brown) : Colors.grey.shade200,
          width: _isFocused ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          // 입력 아이콘 제거하고 바로 Expanded 시작
          Expanded(
                          child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                ),
                child: TextField(
                  controller: _textController,
                  focusNode: _focusNode,
                  decoration: InputDecoration(
                    hintText: l10n.newScheduleInput,
                    hintStyle: TextStyle(
                      color: Colors.grey.shade400,
                      fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
                    ),
                    border: InputBorder.none,
                    contentPadding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 16),
                  ),
                  style: TextStyle(
                    fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
                    color: Colors.black87,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _saveSchedule(),
                  maxLines: 1,
                  // 키보드가 올라올 때 자동으로 스크롤되도록 설정
                  keyboardType: TextInputType.text,
                ),
              ),
          ),
          if (_textController.text.isNotEmpty)
            Container(
              margin: EdgeInsets.only(right: ResponsiveUtils.getResponsiveWidth(context, 8)),
              child: IconButton(
                onPressed: _saveSchedule,
                icon: Container(
                  padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: ThemeColors.getPrimaryButtonColor(widget.theme ?? ThemeColors.brown),
                    borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 20)),
                  ),
                  child: Icon(
                    Icons.check,
                    color: Colors.white,
                    size: ResponsiveUtils.getResponsiveIconSize(context, 20),
                  ),
                ),
                constraints: BoxConstraints(
                  minWidth: ResponsiveUtils.getResponsiveWidth(context, 40),
                  minHeight: ResponsiveUtils.getResponsiveHeight(context, 40),
                ),
              ),
            ),
        ],
      ),
    );
  }
} 