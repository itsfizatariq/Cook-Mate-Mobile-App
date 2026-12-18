import 'package:flutter/material.dart';

import 'navigation.dart';
import 'theme.dart';

void cmGo(BuildContext context, String route, {Object? arguments}) {
  if (arguments == null && cmTabRoots.contains(route)) {
    cmSelectTab(context, route);
    return;
  }
  Navigator.of(context).pushNamed(route, arguments: arguments);
}

class CmButton extends StatelessWidget {
  const CmButton({
    super.key,
    required this.label,
    this.onPressed,
    this.secondary = false,
    this.small = false,
    this.icon,
    this.trailingIcon,
    this.autofocus = false,
    this.focusNode,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool secondary;
  final bool small;
  final Widget? icon;
  final Widget? trailingIcon;
  final bool autofocus;
  final FocusNode? focusNode;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final enabled = onPressed != null;
    final touch = MediaQuery.sizeOf(context).width <= 760;
    final minSide = touch ? 48.0 : 44.0;
    final fg = enabled ? (secondary ? c.brand : c.onBrand) : c.muted;
    final style = ButtonStyle(
      elevation: WidgetStateProperty.all(0),
      shadowColor: WidgetStateProperty.all(Colors.transparent),
      minimumSize: WidgetStateProperty.all(Size(minSide, minSide)),
      padding: WidgetStateProperty.all(
        EdgeInsets.symmetric(
          horizontal: small ? 12 : 18,
          vertical: small ? 8 : 12,
        ),
      ),
      shape: WidgetStateProperty.all(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.disabled)
              ? c.controlBorder
              : c.brand,
          width: 2,
        ),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.muted
            : (secondary ? c.brand : c.onBrand),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? c.disabledBg
            : (secondary ? Colors.transparent : c.brand),
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)
            ? (secondary
                  ? c.brand.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.10))
            : null,
      ),
      mouseCursor: WidgetStateProperty.all(
        enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    final text = Text(
      label,
      textAlign: TextAlign.center,
      style: cmText(
        c,
        size: small ? 14 : 16,
        weight: FontWeight.w600,
        color: fg,
        height: 1.6,
      ),
    );
    final Widget child = icon == null && trailingIcon == null
        ? text
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                IconTheme(
                  data: IconThemeData(color: fg, size: small ? 16 : 18),
                  child: icon!,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(child: text),
              if (trailingIcon != null) ...[
                const SizedBox(width: 6),
                IconTheme(
                  data: IconThemeData(color: fg, size: small ? 16 : 18),
                  child: trailingIcon!,
                ),
              ],
            ],
          );
    final Widget button = ElevatedButton(
      onPressed: onPressed,
      autofocus: autofocus,
      focusNode: focusNode,
      style: style,
      child: child,
    );
    if (semanticLabel == null) return button;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      onTap: onPressed,
      child: ExcludeSemantics(child: button),
    );
  }
}

class CmLink extends StatelessWidget {
  const CmLink(
    this.label, {
    super.key,
    this.onTap,
    this.minHeight = 24,
    this.fontSize = 16,
    this.weight = FontWeight.w400,
  });

  final String label;
  final VoidCallback? onTap;
  final double minHeight;
  final double fontSize;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight, minWidth: 24),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: cmText(
                c,
                size: fontSize,
                weight: weight,
                color: c.brand,
                underline: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CmTag extends StatelessWidget {
  const CmTag(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: c.tagBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: cmText(
          c,
          size: 15,
          weight: FontWeight.w600,
          color: c.tagText,
          height: 1.5,
        ),
      ),
    );
  }
}

class CmCard extends StatelessWidget {
  const CmCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    return Container(
      padding: padding ?? EdgeInsets.all(panelPadding(w)),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: c.cardShadow,
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

class CmMain extends StatelessWidget {
  const CmMain({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1280),
        child: Padding(
          padding: mainPadding(w),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading({super.key, required this.title, required this.desc});
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CookMate / $title'.toUpperCase(),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: c.green,
            letterSpacing: 2,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          style: cmText(
            c,
            size: h1SizeFor(w),
            weight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -1.6,
          ),
        ),
        const SizedBox(height: 16),
        Text(desc, style: cmText(c, color: c.muted)),
        const SizedBox(height: 18),
      ],
    );
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    return CmCard(
      padding: EdgeInsets.all(isPhone(w) ? 17 : 42),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: cmText(c, size: 28, weight: FontWeight.w700, height: 1.2),
            ),
            const SizedBox(height: 16),
            CmButton(label: buttonLabel, onPressed: onPressed),
          ],
        ),
      ),
    );
  }
}

Widget cmFieldLabel(
  BuildContext context,
  String text, {
  bool required = false,
}) {
  final c = context.cm;
  return Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: text,
            style: cmText(c, weight: FontWeight.w600, height: 1.6),
          ),
          if (required)
            TextSpan(
              text: ' *',
              style: cmText(
                c,
                weight: FontWeight.w700,
                color: c.danger,
                height: 1.6,
              ),
            ),
        ],
      ),
    ),
  );
}

InputDecoration cmInputDecoration(
  CmColors c, {
  String? hintText,
  String? errorText,
}) {
  final baseBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(9),
    borderSide: BorderSide(color: c.inputBorder, width: 1),
  );
  final dangerBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(9),
    borderSide: BorderSide(color: c.danger, width: 2),
  );
  final focusBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(9),
    borderSide: BorderSide(color: c.green, width: 2),
  );
  return InputDecoration(
    filled: true,
    fillColor: c.surface,
    isDense: true,
    hintText: hintText,
    hintStyle: cmText(c, color: c.muted),
    errorText: errorText == null ? null : '⚠ $errorText',
    errorStyle: cmText(
      c,
      size: 14,
      weight: FontWeight.w600,
      color: c.danger,
      height: 1.4,
    ),
    errorMaxLines: 4,
    contentPadding: const EdgeInsets.all(12),
    border: baseBorder,
    enabledBorder: errorText == null ? baseBorder : dangerBorder,
    focusedBorder: errorText == null ? focusBorder : dangerBorder,
    errorBorder: dangerBorder,
    focusedErrorBorder: dangerBorder,
  );
}

class CmDropdown extends StatelessWidget {
  const CmDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.errorText,
  });

  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final current = items.contains(value) ? value : items.first;
    return InputDecorator(
      decoration: cmInputDecoration(c, errorText: errorText),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: current,
          isExpanded: true,
          isDense: true,
          icon: Icon(Icons.expand_more, size: 22, color: c.text),
          style: cmText(c, height: 1.4),
          dropdownColor: c.surface,
          menuMaxHeight: 360,
          items: [
            for (final item in items)
              DropdownMenuItem<String>(value: item, child: Text(item)),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

Future<bool> showConfirmDialog(BuildContext context, String message) async {
  final scrim = context.cm.isDark ? 0.62 : 0.47;
  final result = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: scrim),
    builder: (ctx) {
      final c = ctx.cm;
      return Dialog(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.line),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: EdgeInsets.all(
              MediaQuery.sizeOf(ctx).width <= 360 ? 16 : 26,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  container: true,
                  child: Text(
                    'Please confirm',
                    style: cmText(
                      c,
                      size: 28,
                      weight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  container: true,
                  child: Text(message, style: cmText(c)),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    CmButton(
                      label: 'Cancel',
                      secondary: true,
                      autofocus: true,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                    CmButton(
                      label: 'Confirm',
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
