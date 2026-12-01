import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

Widget buildLiveQuizJoinInput({
  required TextEditingController controller,
  required String label,
  required String hint,
  required IconData icon,
  required bool numeric,
  required int maxLength,
}) {
  final viewType = 'marawis-live-input-${numeric ? 'pin' : 'name'}';
  return SizedBox(
    height: 58,
    child: Row(
      children: [
        Container(
          width: 54,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF4F8F5),
            border: Border.all(color: const Color(0xFFDCE8E1)),
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(15)),
          ),
          child: Icon(icon, color: const Color(0xFF167D68)),
        ),
        Expanded(
          child: HtmlElementView.fromTagName(
            key: ValueKey(viewType),
            tagName: 'input',
            onElementCreated: (Object element) {
              final input = element as html.InputElement;
              input.type = numeric ? 'tel' : 'text';
              input.value = controller.text;
              input.maxLength = maxLength;
              input.placeholder = hint;
              input.setAttribute('aria-label', label);
              input.autocomplete = 'off';
              input.spellcheck = false;
              input.style
                ..width = '100%'
                ..height = '58px'
                ..boxSizing = 'border-box'
                ..padding = '0 13px'
                ..border = '1px solid #DCE8E1'
                ..borderLeft = '0'
                ..borderRadius = '0 15px 15px 0'
                ..outline = 'none'
                ..backgroundColor = '#F4F8F5'
                ..color = '#193B30'
                ..fontSize = '16px'
                ..fontFamily = 'Arial, sans-serif';
              input.onInput.listen((_) {
                final value = input.value ?? '';
                controller.value = TextEditingValue(
                  text: value,
                  selection: TextSelection.collapsed(offset: value.length),
                );
              });
            },
          ),
        ),
      ],
    ),
  );
}
