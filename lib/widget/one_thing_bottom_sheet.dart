import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:NotodoList/consts/theme_colors.dart';
import 'package:NotodoList/services/local_notification_service.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

class OneThingBottomSheet extends StatefulWidget {
  final String type; // 'todo' or 'notodo'
  final Future<void> Function(String what, String why) onSaved;
  final String? initialWhat;
  final String? initialWhy;
  final String? theme; // 테마 파라미터 추가
  const OneThingBottomSheet({Key? key, required this.type, required this.onSaved, this.initialWhat, this.initialWhy, this.theme}) : super(key: key);

  @override
  State<OneThingBottomSheet> createState() => _OneThingBottomSheetState();
}

class _OneThingBottomSheetState extends State<OneThingBottomSheet> {
  int _step = 0;
  String _what = '';
  String _why = '';
  late final TextEditingController _whatController;
  late final TextEditingController _whyController;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _whatController = TextEditingController(text: widget.initialWhat ?? '');
    _whyController = TextEditingController(text: widget.initialWhy ?? '');
  }

  @override
  void dispose() {
    _whatController.dispose();
    _whyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTodo = widget.type == 'todo';
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: MediaQuery.of(context).viewInsets,
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_step == 0) ...[
              Text(isTodo ? l10n.todayTodoGoal : l10n.todayNotTodoGoal, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),
              TextField(
                controller: _whatController,
                decoration: InputDecoration(
                  hintText: widget.initialWhat?.isNotEmpty == true ? widget.initialWhat : (isTodo ? l10n.exampleExercise : l10n.exampleNoLateNightSnack),
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  if (_whatController.text.trim().isEmpty) return;
                  setState(() {
                    _what = _whatController.text.trim();
                    _step = 1;
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeColors.getPrimaryButtonColor(widget.theme ?? ThemeColors.brown),
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.next),
              ),
            ] else if (_step == 1) ...[
              Text(l10n.whyDoThis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),
              TextField(
                controller: _whyController,
                decoration: InputDecoration(
                  hintText: widget.initialWhy?.isNotEmpty == true ? widget.initialWhy : l10n.enterMotivation,
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  if (_whyController.text.trim().isEmpty) return;
                  setState(() {
                    _why = _whyController.text.trim();
                  });
                  _save();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeColors.getPrimaryButtonColor(widget.theme ?? ThemeColors.brown),
                  foregroundColor: Colors.white,
                ),
                child: Text(l10n.record),
              ),
            ] else ...[
              if (_loading)
                const CircularProgressIndicator()
              else ...[
                Text(l10n.saving, style: TextStyle(fontWeight: FontWeight.bold)),
              ]
            ]
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() { _loading = true; });
    try {
      await widget.onSaved(_what, _why);
      
      // 로컬에 오늘 기록 완료 표시
      final notificationService = LocalNotificationService();
      await notificationService.markRecordedToday();
      
      // 포그라운드 알림 표시 (다국어 지원)
      if (mounted) {
        final locale = Localizations.localeOf(context);
        final languageCode = locale.languageCode.toLowerCase();
        
        if (widget.type == 'todo') {
          String title, body;
          
          if (languageCode == 'ko') {
            title = '오늘의 TODO 완료! 🎉';
            body = '"$_why" 때문에 "$_what"을 한다니 멋져! 어떻게 될지 기대돼. 멋진 목표를 모두와 공유해봐 😄';
          } else if (languageCode == 'ja') {
            title = '今日のTODO完了！🎉';
            body = '"$_why"だから"$_what"をやるなんて最高！どうなるか楽しみだね。みんなにも君のかっこいい目標を教えてあげてね😄';
          } else {
            title = 'TODO done for today! 🎉';
            body = 'Doing "$_what" because of "$_why" sounds awesome! Can\'t wait to see how it goes. Share your cool goal with everyone, okay? 😄';
          }
          
          await notificationService.showNotification(
            title: title,
            body: body,
          );
        } else {
          String title, body;
          
          if (languageCode == 'ko') {
            title = '오늘의 NOT TODO 완료! 🎉';
            body = '"$_why" 때문에 "$_what"을 안 하는 건 어렵지만, 넌 할 수 있어! 오늘 힘들면 내일 다시 도전해봐. 긴장하지 마, 넌 잘하고 있어! 😎';
          } else if (languageCode == 'ja') {
            title = '今日のNOT TODO完了！🎉';
            body = '"$_why"だから"$_what"やらないのは大変だけど、君ならできるよ！今日つらかったらまた明日チャレンジしよう。気楽にね、君はすごいよ！😎';
          } else {
            title = 'NOT TODO done for today! 🎉';
            body = 'Skipping "$_what" \'cause of "$_why" is hard, but you got this! If today\'s rough, just try again tomorrow. No stress, you\'re doing great! 😎';
          }
          
          await notificationService.showNotification(
            title: title,
            body: body,
          );
        }
      }
      
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.saveFailed}: \n$e')),
        );
      }
    } finally {
      if (mounted) setState(() { _loading = false; });
    }
  }
} 