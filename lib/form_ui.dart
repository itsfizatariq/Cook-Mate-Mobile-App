import 'package:flutter/material.dart';

import 'theme.dart';
import 'validation.dart';

class CmRequiredNote extends StatelessWidget {
  const CmRequiredNote({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: 'Fields marked with ',
              style: cmText(c, size: 14, color: c.muted, height: 1.5),
            ),
            TextSpan(
              text: '*',
              style: cmText(
                c,
                size: 14,
                weight: FontWeight.w700,
                color: c.danger,
                height: 1.5,
              ),
            ),
            TextSpan(
              text: ' are required.',
              style: cmText(c, size: 14, color: c.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class CmValidationSummary extends StatelessWidget {
  const CmValidationSummary({
    super.key,
    required this.errors,
    required this.fields,
  });

  final Map<String, String> errors;
  final List<FieldSpec> fields;

  @override
  Widget build(BuildContext context) {
    if (errors.isEmpty) return const SizedBox.shrink();
    final c = context.cm;
    final known = <String>{for (final f in fields) f.id};
    final rows = <MapEntry<String, String>>[
      for (final f in fields)
        if (errors.containsKey(f.id)) MapEntry(f.name, errors[f.id]!),
      for (final e in errors.entries)
        if (!known.contains(e.key)) MapEntry(e.key, e.value),
    ];
    final count = rows.length;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.errorBg,
        border: Border.all(color: c.danger),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '⚠ Please correct $count ${count == 1 ? 'field' : 'fields'}:',
            style: cmText(
              c,
              size: 16,
              weight: FontWeight.w700,
              color: c.errorText,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 6),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(left: 22, top: 2, bottom: 2),
              child: Text(
                '${row.key}: ${row.value}',
                style: cmText(
                  c,
                  size: 16,
                  color: c.errorText,
                  height: 1.5,
                  underline: true,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class CmFieldHint extends StatelessWidget {
  const CmFieldHint(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Text(
        text,
        style: cmText(c, size: 14, color: c.muted, height: 1.5),
      ),
    );
  }
}

class CmFieldError extends StatelessWidget {
  const CmFieldError(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) return const SizedBox.shrink();
    final c = context.cm;
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Text(
        '⚠ $message',
        style: cmText(
          c,
          size: 14,
          weight: FontWeight.w600,
          color: c.danger,
          height: 1.5,
        ),
      ),
    );
  }
}
