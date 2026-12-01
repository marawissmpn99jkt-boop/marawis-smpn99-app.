import 'package:flutter/material.dart';

Widget buildLiveQuizJoinInput({
  required TextEditingController controller,
  required String label,
  required String hint,
  required IconData icon,
  required bool numeric,
  required int maxLength,
}) {
  return TextField(
    controller: controller,
    keyboardType: numeric ? TextInputType.number : TextInputType.name,
    textCapitalization: numeric ? TextCapitalization.none : TextCapitalization.words,
    maxLength: maxLength,
    textInputAction: numeric ? TextInputAction.next : TextInputAction.done,
    decoration: InputDecoration(
      constraints: const BoxConstraints.tightFor(height: 58),
      isDense: true,
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF167D68)),
      counterText: '',
      filled: true,
      fillColor: const Color(0xFFF4F8F5),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
    ),
  );
}
