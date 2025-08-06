import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:confetti/confetti.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:NotodoList/consts/theme_colors.dart';
import 'package:NotodoList/utils/responsive_utils.dart';
import 'package:NotodoList/utils/ad_utils.dart';

class OneThingContainer extends StatefulWidget {
  final String id; // 추가: 각 목표의 고유 id
  final String type; // 'todo' or 'notodo'
  final VoidCallback onTap;
  final String? content;
  final bool isChecked;
  final ValueChanged<bool>? onChecked;
  final Function(bool isLeft)? onHorizontalSwipe; // 추가: 좌우 스와이프 콜백
  final bool isPastDate; // 추가: 과거 날짜 여부
  final bool isFutureDate; // 추가: 미래 날짜 여부
  final bool isTodayDate; // 추가: 오늘 날짜 여부
  final String? theme; // 테마 파라미터 추가

  const OneThingContainer({
    Key? key,
    required this.id, // 추가
    required this.type,
    required this.onTap,
    this.content,
    this.isChecked = false,
    this.onChecked,
    this.onHorizontalSwipe, // 추가
    this.isPastDate = false, // 추가
    this.isFutureDate = false, // 추가
    this.isTodayDate = false, // 추가
    this.theme, // 테마 파라미터 추가
  }) : super(key: key);

  @override
  State<OneThingContainer> createState() => _OneThingContainerState();
}

class _OneThingContainerState extends State<OneThingContainer> {
  late ConfettiController _confettiController;
  bool _showCongrats = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(duration: const Duration(seconds: 6));
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _onCheckChanged(bool? value) async {
    if (value == true && !widget.isChecked) {
      _confettiController.play();
      setState(() {
        _showCongrats = true;
      });
      // 커스텀 다이얼로그 띄우기
      final result = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return WillPopScope(
            onWillPop: () async => false, // 뒤로가기 방지
            child: AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              contentPadding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.emoji_events, color: Colors.amber, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.of(context)!.achievementCelebration,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    AppLocalizations.of(context)!.achievementDescription,
                    style: TextStyle(fontSize: 15),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop('ok');
                        },
                        child: Text(AppLocalizations.of(context)!.confirm),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          // Supabase 업로드
                          try {
                            final supabase = Supabase.instance.client;
                            final userId = supabase.auth.currentUser?.id;
                            if (userId != null) {
                              await supabase
                                  .from('Todo')
                                  .update({'isDone': true, 'shared': true})
                                  .eq('id', widget.id)
                                  .eq('author', userId); // 현재 사용자의 항목만 업데이트
                            }
                            // 오늘 공유 완료로 표시 (타입별로)
                            await AdUtils.markAsSharedToday(widget.type);
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(AppLocalizations.of(context)!.shareFailed(e.toString()))),
                            );
                          }
                          Navigator.of(context).pop('share');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ThemeColors.getPrimaryButtonColor(widget.theme ?? ThemeColors.brown),
                          foregroundColor: Colors.white,
                          textStyle: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        child: Text(AppLocalizations.of(context)!.share),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
      
      // 다이얼로그 결과 처리
      if (result == 'share') {
        // 공유 완료 - 이미 markAsSharedToday(widget.type)가 호출됨
        debugPrint('User shared today for ${widget.type}');
      } else if (result == 'ok') {
        // 공유 취소 - 해당 타입의 공유 상태만 제거
        await AdUtils.unmarkAsSharedToday(widget.type);
        debugPrint('User cancelled sharing for ${widget.type}');
      }
      
      // 다이얼로그 닫힌 후 confetti 종료
      setState(() {
        _showCongrats = false;
      });
    }
    widget.onChecked?.call(value ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final isTodo = widget.type == 'todo';
    final bool checked = widget.isChecked;
    // 오늘은 항상 활성화, 과거/미래만 비활성화
    final bool isDisabled = (widget.isPastDate || widget.isFutureDate) && !widget.isTodayDate;
    
    final Color bgColor = isDisabled
        ? Colors.grey[200]!
        : (checked
            ? Colors.grey[300]!
            : (isTodo ? Colors.blue[200]! : Colors.red[200]!));
    final Color borderColor = isDisabled
        ? Colors.grey[400]!
        : (checked
            ? Colors.grey[500]!
            : (isTodo ? Colors.blue[700]! : Colors.red[700]!));
    final IconData iconData = isTodo ? Icons.check_circle_outline : Icons.block;
    final String label = isTodo ? 'Today Do One' : 'Today Don\'t Do One';
    final Color iconColor = isDisabled
        ? Colors.grey[500]!
        : (checked
            ? Colors.grey[700]!
            : (isTodo ? Colors.blue[700]! : Colors.red[700]!));

    return Stack(
      alignment: Alignment.center,
      children: [
        GestureDetector(
          onTap: () {
            print('[OneThingContainer] onTap called. isDisabled: '
                ' [32m$isDisabled [0m, isToday:  [32m${widget.isTodayDate} [0m, '
                'isPast:  [32m${widget.isPastDate} [0m, isFuture:  [32m${widget.isFutureDate} [0m');
            // 미래 날짜일 때는 onTap을 호출하여 안내 메시지를 보여주고, 과거 날짜일 때만 비활성화
            if ((!isDisabled || widget.isFutureDate) && widget.onTap != null) {
              widget.onTap();
            }
          },
          onHorizontalDragEnd: (details) {
            if (details.primaryVelocity == null) return;
            if (details.primaryVelocity! < 0) {
              // 왼쪽으로 스와이프 (다음날)
              widget.onHorizontalSwipe?.call(true);
            } else if (details.primaryVelocity! > 0) {
              // 오른쪽으로 스와이프 (이전날)
              widget.onHorizontalSwipe?.call(false);
            }
          },
          child: Stack(
            children: [
              Container(
                margin: ResponsiveUtils.getResponsiveEdgeInsetsMargin(context, horizontal: 16, vertical: 6),
                padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 16, vertical: 18),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 12)),
                  border: Border.all(color: borderColor, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: checked ? Colors.transparent : Colors.brown.withOpacity(0.08),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if ((widget.content ?? '').isNotEmpty)
                      Checkbox(
                        value: widget.isChecked,
                        onChanged: isDisabled ? null : _onCheckChanged,
                        activeColor: iconColor,
                      ),
                    Icon(iconData, color: iconColor, size: ResponsiveUtils.getResponsiveIconSize(context, 28)),
                    SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 12)),
                    Expanded(
                      child: Text(
                        widget.content ?? label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: isDisabled ? Colors.grey[600] : (checked ? Colors.grey[700] : Colors.black),
                          fontWeight: FontWeight.bold,
                          fontSize: ResponsiveUtils.getResponsiveFontSize(context, 18),
                          decoration: checked ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    SizedBox(width: ResponsiveUtils.getResponsiveWidth(context, 12)),
                    Container(
                      decoration: BoxDecoration(
                        color: isDisabled ? Colors.grey[100] : (checked ? Colors.grey[100] : Colors.white),
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor, width: 1.5),
                      ),
                      child: Icon(
                        isDisabled ? Icons.lock : Icons.add, 
                        color: iconColor, 
                        size: ResponsiveUtils.getResponsiveIconSize(context, 28)
                      ),
                    ),
                  ],
                ),
              ),
              // 스와이프 힌트 아이콘들
              Positioned(
                left: ResponsiveUtils.getResponsiveWidth(context, 24),
                top: 0,
                bottom: 0,
                child: Center(
                  child: Icon(
                    Icons.chevron_left,
                    color: Colors.grey.withOpacity(0.3),
                    size: ResponsiveUtils.getResponsiveIconSize(context, 20),
                  ),
                ),
              ),
              Positioned(
                right: ResponsiveUtils.getResponsiveWidth(context, 24),
                top: 0,
                bottom: 0,
                child: Center(
                  child: Icon(
                    Icons.chevron_right,
                    color: Colors.grey.withOpacity(0.3),
                    size: ResponsiveUtils.getResponsiveIconSize(context, 20),
                  ),
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            emissionFrequency: 0.35, // 더 자주
            numberOfParticles: 70,   // 더 많이
            maxBlastForce: 30,       // 더 멀리
            minBlastForce: 15,
            gravity: 0.2,
          ),
        ),
        // if (_showCongrats)
        //   Positioned(
        //     top: ResponsiveUtils.getResponsiveHeight(context, 24),
        //     child: Container(
        //       padding: ResponsiveUtils.getResponsiveEdgeInsets(context, horizontal: 20, vertical: 10),
        //       decoration: BoxDecoration(
        //         color: Colors.white,
        //         borderRadius: BorderRadius.circular(ResponsiveUtils.getResponsiveBorderRadius(context, 16)),
        //         boxShadow: [
        //           BoxShadow(
        //             color: Colors.black12,
        //             blurRadius: 8,
        //           ),
        //         ],
        //       ),
        //       // child: Text(
        //       //   '축하합니다! 🎉',
        //       //   style: TextStyle(
        //       //     color: iconColor,
        //       //     fontWeight: FontWeight.bold,
        //       //     fontSize: ResponsiveUtils.getResponsiveFontSize(context, 20),
        //       //   ),
        //       // ),
        //     ),
        //   ),
      ],
    );
  }
} 