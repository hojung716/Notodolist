import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'dart:ui';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:NotodoList/model/schedule.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:NotodoList/consts/theme_colors.dart';

class EditScheduleDialog extends StatefulWidget {
  final ScheduleModel schedule;
  final String? theme; // 테마 파라미터 추가
  
  const EditScheduleDialog({
    Key? key,
    required this.schedule,
    this.theme, // 테마 파라미터 추가
  }) : super(key: key);

  @override
  State<EditScheduleDialog> createState() => _EditScheduleDialogState();
}

class _EditScheduleDialogState extends State<EditScheduleDialog>
    with SingleTickerProviderStateMixin {
  late TextEditingController _textController;
  late FocusNode _focusNode;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.schedule.content);
    _focusNode = FocusNode();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    
    _animationController.forward();
    
    // 키보드 자동 포커스
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _updateSchedule() async {
    if (_textController.text.trim().isEmpty) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null) {
        await Supabase.instance.client
            .from('Todo')
            .update({'content': _textController.text.trim()})
            .eq('id', widget.schedule.id)
            .eq('author', userId);
      }
      
      if (mounted) {
        Navigator.of(context).pop(true); // 성공적으로 업데이트됨
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.errorOccurred}: $e')),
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: Colors.transparent,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          color: Colors.black.withOpacity(0.4),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Center(
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Container(
                    margin: ResponsiveUtils.getResponsiveEdgeInsetsMargin(context, horizontal: 32, vertical: 0),
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 16)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 헤더
                        Container(
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 16)),
                              topRight: Radius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 16)),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.edit_note,
                                color: ThemeColors.getTextColor(widget.theme ?? ThemeColors.brown),
                                size: ResponsiveUtils.getResponsiveIconSize(context, 20),
                              ),
                              SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 8)),
                              Text(
                                l10n.scheduleEdit,
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 16),
                                  fontWeight: FontWeight.w600,
                                  color: ThemeColors.getTextColor(widget.theme ?? ThemeColors.brown),
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => Navigator.of(context).pop(),
                                child: Container(
                                  padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 6, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 10)),
                                  ),
                                  child: Icon(
                                    Icons.close,
                                    size: ResponsiveUtils.getResponsiveIconSize(context, 16),
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // 입력 필드
                        Padding(
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.editContent,
                                style: TextStyle(
                                  fontSize: ResponsiveUtils.getResponsiveFontSize(context, 13),
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: ResponsiveUtils.getResponsiveHeight(context, 8)),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[50],
                                  borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                                  border: Border.all(
                                    color: Colors.grey[300]!,
                                    width: 1,
                                  ),
                                ),
                                child: TextField(
                                  controller: _textController,
                                  focusNode: _focusNode,
                                  maxLines: 2,
                                  minLines: 1,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _updateSchedule(),
                                  style: TextStyle(
                                    fontSize: ResponsiveUtils.getResponsiveFontSize(context, 15),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: l10n.enterScheduleContent,
                                    hintStyle: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: ResponsiveUtils.getResponsiveFontSize(context, 15),
                                    ),
                                    border: InputBorder.none,
                                    contentPadding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 12, vertical: 12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // 버튼 영역
                        Container(
                          padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 0).copyWith(bottom: ResponsiveUtils.getResponsiveHeight(context, 16)),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => Navigator.of(context).pop(),
                                  child: Container(
                                    padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 0, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[100],
                                      borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                                    ),
                                                                          child: Center(
                                        child: Text(
                                          l10n.cancel,
                                          style: TextStyle(
                                            fontSize: ResponsiveUtils.getResponsiveFontSize(context, 15),
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey[700],
                                          ),
                                        ),
                                      ),
                                  ),
                                ),
                              ),
                              SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 10)),
                              Expanded(
                                child: GestureDetector(
                                  onTap: _isLoading ? null : _updateSchedule,
                                  child: Container(
                                    padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 0, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: _isLoading 
                                          ? Colors.grey[300]
                                          : ThemeColors.getPrimaryButtonColor(widget.theme ?? ThemeColors.brown),
                                      borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                                    ),
                                    child: Center(
                                      child: _isLoading
                                          ? SizedBox(
                                              width: ResponsiveUtils.getResponsiveWidth(context, 18),
                                              height: ResponsiveUtils.getResponsiveHeight(context, 18),
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                valueColor: AlwaysStoppedAnimation<Color>(
                                                  Colors.grey[600]!,
                                                ),
                                              ),
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.check,
                                                  color: Colors.white,
                                                  size: ResponsiveUtils.getResponsiveIconSize(context, 18),
                                                ),
                                                SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 6)),
                                                Text(
                                                  l10n.edit,
                                                  style: TextStyle(
                                                    fontSize: ResponsiveUtils.getResponsiveFontSize(context, 15),
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
} 