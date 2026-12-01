import 'package:flutter/material.dart';
import 'live_quiz_join_input_stub.dart'
    if (dart.library.html) 'live_quiz_join_input_web.dart' as platform;

class LiveQuizJoinInput extends StatelessWidget {
  const LiveQuizJoinInput({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.numeric = false,
    required this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final bool numeric;
  final int maxLength;

  @override
  Widget build(BuildContext context) => platform.buildLiveQuizJoinInput(
        controller: controller,
        label: label,
        hint: hint,
        icon: icon,
        numeric: numeric,
        maxLength: maxLength,
      );
}
