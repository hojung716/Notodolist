import 'package:flutter/material.dart';
import 'package:NotodoList/consts/colors.dart';

class Time extends StatefulWidget {
  final String content;

  const Time({super.key, required this.content});

  @override
  State<Time> createState() => _TimeState();
}

class _TimeState extends State<Time> {
  bool isChecked = false;
  @override
  Widget build(BuildContext context) {
    final textStyle = TextStyle(
        fontSize: 12.0,
        fontWeight: FontWeight.bold,
        color: PRIMARY_COLOR,
        decoration:
            isChecked ? TextDecoration.lineThrough : TextDecoration.none);
    return Container(
      decoration: BoxDecoration(
        color: Colors.brown.withOpacity(0.3),
          border: Border.all(width: 1.0, color: Colors.brown.shade900),
          borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            Checkbox(
                value: isChecked,
                activeColor: Colors.grey,
                onChanged: (value) => setState(() {
                      isChecked = value!;
                    })),
            const SizedBox(
              width: 10,
            ),
            Expanded(child: Text(widget.content))
          ],
        ),
      ),
    );
  }
}
