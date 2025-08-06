import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LocalizedMessageTestScreen extends StatefulWidget {
  const LocalizedMessageTestScreen({super.key});

  @override
  State<LocalizedMessageTestScreen> createState() => _LocalizedMessageTestScreenState();
}

class _LocalizedMessageTestScreenState extends State<LocalizedMessageTestScreen> {
  final List<Map<String, dynamic>> _localizedMessages = [
    {
      'title': 'notification_title',
      'body': 'notification_message',
      'description': '기본 알림 메시지',
      'data': {
        'type': 'todo_reminder',
        'messageId': 'localized_1',
        'userId': 'user_123'
      }
    },
    {
      'title': 'notification_daily_reminder',
      'body': 'notification_message',
      'description': '일일 리마인더',
      'data': {
        'type': 'daily_reminder',
        'messageId': 'localized_2',
        'userId': 'user_123'
      }
    },
    {
      'title': 'notification_achievement',
      'body': 'notification_message',
      'description': '성취 알림',
      'data': {
        'type': 'achievement',
        'messageId': 'localized_3',
        'userId': 'user_123'
      }
    },
    {
      'title': 'notification_welcome',
      'body': 'notification_message',
      'description': '환영 메시지',
      'data': {
        'type': 'navigation',
        'screen': 'home',
        'messageId': 'localized_4',
        'userId': 'user_123'
      }
    }
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('현지화 메시지 테스트'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '현지화된 메시지 예시',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '아래 메시지들을 Firebase Console에서 테스트할 수 있습니다.\n'
                      '각 메시지는 기기의 언어 설정에 따라 자동으로 현지화됩니다.',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _localizedMessages.length,
                itemBuilder: (context, index) {
                  final message = _localizedMessages[index];
                  return Card(
                    margin: EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message['description'],
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey[100],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '제목 키: ${message['title']}',
                                  style: TextStyle(fontSize: 12),
                                ),
                                Text(
                                  '본문 키: ${message['body']}',
                                  style: TextStyle(fontSize: 12),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  '데이터: ${message['data']}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 8),
                          Row(
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => _copyMessageData(message),
                                icon: Icon(Icons.copy),
                                label: Text('복사'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                              SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: () => _showMessagePreview(message),
                                icon: Icon(Icons.preview),
                                label: Text('미리보기'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copyMessageData(Map<String, dynamic> message) {
    final jsonData = {
      'android': {
        'notification': {
          'title_loc_key': message['title'],
          'body_loc_key': message['body'],
        }
      },
      'data': message['data'],
    };
    
    Clipboard.setData(ClipboardData(text: jsonData.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('메시지 데이터가 클립보드에 복사되었습니다.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showMessagePreview(Map<String, dynamic> message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('메시지 미리보기'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('제목 키: ${message['title']}'),
            Text('본문 키: ${message['body']}'),
            SizedBox(height: 8),
            Text('타입: ${message['data']['type']}'),
            Text('메시지 ID: ${message['data']['messageId']}'),
            if (message['data']['screen'] != null)
              Text('화면: ${message['data']['screen']}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('닫기'),
          ),
        ],
      ),
    );
  }
} 