class ScheduleModel {   //수퍼베이스와 데이터 주고받을때 파싱
  final String id;
  final String content;
  final DateTime date;
  final int startTime;
  final String category;
  final bool isDone;
  // final String what;
  // final String why;
  // final String how;
  // final String when;
  // final bool isDone;

  ScheduleModel({
    required this.id,
    required this.content,
    required this.date,
    required this.startTime,
    required this.category,
    required this.isDone,
  });

  ScheduleModel.fromJson({ //수퍼베이스에서 불러온 json데이터를 schedulemodel 객체로 변환
    required Map<String, dynamic> json,
  })  : id = json['id']?.toString() ?? '',
        content = json['content']?.toString() ?? '',
        date = json['date'] != null ? DateTime.tryParse(json['date'].toString()) ?? DateTime(2000,1,1) : DateTime(2000,1,1),
        startTime = json['start_time'] is int ? json['start_time'] ?? 0 : int.tryParse(json['start_time']?.toString() ?? '') ?? 0,
        category = json['category']?.toString() ?? '',
        isDone = json['isDone'] == true;
        // what = json['what'],
        // why = json['why'],
        // how= json['how'],
        // when = json['when'],
        // isDone= json['isDone'];


  Map<String, dynamic> toJson() => {
        'id': id,
        'content': content,
        'date':
            '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}',
        'start_time': startTime,
        if (category.isNotEmpty) 'category': category,
        'isDone': isDone,
        // 'what': what,
        // 'why': why,
        // 'how': how,
        // 'when': when,
        // 'isDone': isDone,

      };
}
