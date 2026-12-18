import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Semantic color tokens for CookMate. Each theme supplies its own values so
/// widgets never hardcode a light or dark color.
@immutable
class CmColors extends ThemeExtension<CmColors> {
  const CmColors({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.brand,
    required this.onBrand,
    required this.green,
    required this.onGreen,
    required this.greenSolid,
    required this.onGreenSolid,
    required this.actionOnGreen,
    required this.onActionOnGreen,
    required this.line,
    required this.controlBorder,
    required this.inputBorder,
    required this.danger,
    required this.noticeBg,
    required this.noticeText,
    required this.tagBg,
    required this.tagText,
    required this.foodBg,
    required this.heroBg,
    required this.errorBg,
    required this.errorText,
    required this.progressBg,
    required this.progressBorder,
    required this.reviewBg,
    required this.disabledBg,
    required this.checkbox,
    required this.onCheckbox,
    required this.cardShadow,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color text;
  final Color muted;
  final Color brand;
  final Color onBrand;
  final Color green;
  final Color onGreen;
  final Color greenSolid;
  final Color onGreenSolid;
  final Color actionOnGreen;
  final Color onActionOnGreen;
  final Color line;
  final Color controlBorder;
  final Color inputBorder;
  final Color danger;
  final Color noticeBg;
  final Color noticeText;
  final Color tagBg;
  final Color tagText;
  final Color foodBg;
  final Color heroBg;
  final Color errorBg;
  final Color errorText;
  final Color progressBg;
  final Color progressBorder;
  final Color reviewBg;
  final Color disabledBg;
  final Color checkbox;
  final Color onCheckbox;
  final Color cardShadow;

  bool get isDark => brightness == Brightness.dark;

  static const light = CmColors(
    brightness: Brightness.light,
    background: Color(0xFFFFF8EF),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF382B25),
    muted: Color(0xFF6B5B50),
    brand: Color(0xFFA7442E),
    onBrand: Color(0xFFFFFFFF),
    green: Color(0xFF45634A),
    onGreen: Color(0xFFFFFFFF),
    greenSolid: Color(0xFF45634A),
    onGreenSolid: Color(0xFFFFFFFF),
    actionOnGreen: Color(0xFFFFFFFF),
    onActionOnGreen: Color(0xFF45634A),
    line: Color(0xFFE5D8CA),
    controlBorder: Color(0xFF89776B),
    inputBorder: Color(0xFF9D8E82),
    danger: Color(0xFF9D2A20),
    noticeBg: Color(0xFFE4F0E2),
    noticeText: Color(0xFF294C30),
    tagBg: Color(0xFFE8EFE4),
    tagText: Color(0xFF34513A),
    foodBg: Color(0xFFEFDFC7),
    heroBg: Color(0xFFE9D9BD),
    errorBg: Color(0xFFFCE4DF),
    errorText: Color(0xFF8D2018),
    progressBg: Color(0xFFF4F7F0),
    progressBorder: Color(0xFFDCE5D8),
    reviewBg: Color(0xFFF5E6D5),
    disabledBg: Color(0xFFF4F1EC),
    checkbox: Color(0xFF45634A),
    onCheckbox: Color(0xFFFFFFFF),
    cardShadow: Color(0x08382B25),
  );

  static const dark = CmColors(
    brightness: Brightness.dark,
    background: Color(0xFF17120F),
    surface: Color(0xFF241D19),
    text: Color(0xFFF4EAE1),
    muted: Color(0xFFC4B3A5),
    brand: Color(0xFFF08E70),
    onBrand: Color(0xFF2B120B),
    green: Color(0xFF9CC9A3),
    onGreen: Color(0xFF142217),
    greenSolid: Color(0xFF355E42),
    onGreenSolid: Color(0xFFF2FAF1),
    actionOnGreen: Color(0xFF9CC9A3),
    onActionOnGreen: Color(0xFF12271A),
    line: Color(0xFF3F312A),
    controlBorder: Color(0xFF7C6A5E),
    inputBorder: Color(0xFF9A8678),
    danger: Color(0xFFFF9D8F),
    noticeBg: Color(0xFF1F382A),
    noticeText: Color(0xFFCAE8CD),
    tagBg: Color(0xFF283B2E),
    tagText: Color(0xFFC5E5C8),
    foodBg: Color(0xFF33271F),
    heroBg: Color(0xFF3A2B22),
    errorBg: Color(0xFF46201C),
    errorText: Color(0xFFFFD3CD),
    progressBg: Color(0xFF1C2B22),
    progressBorder: Color(0xFF2F4537),
    reviewBg: Color(0xFF3A2A1D),
    disabledBg: Color(0xFF2C2420),
    checkbox: Color(0xFF9CC9A3),
    onCheckbox: Color(0xFF142217),
    cardShadow: Color(0x40000000),
  );

  static CmColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<CmColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  static Color _mix(Color a, Color b, double t) =>
      Color.lerp(a, b, t) ?? (t < 0.5 ? a : b);

  @override
  CmColors copyWith({
    Brightness? brightness,
    Color? background,
    Color? surface,
    Color? text,
    Color? muted,
    Color? brand,
    Color? onBrand,
    Color? green,
    Color? onGreen,
    Color? greenSolid,
    Color? onGreenSolid,
    Color? actionOnGreen,
    Color? onActionOnGreen,
    Color? line,
    Color? controlBorder,
    Color? inputBorder,
    Color? danger,
    Color? noticeBg,
    Color? noticeText,
    Color? tagBg,
    Color? tagText,
    Color? foodBg,
    Color? heroBg,
    Color? errorBg,
    Color? errorText,
    Color? progressBg,
    Color? progressBorder,
    Color? reviewBg,
    Color? disabledBg,
    Color? checkbox,
    Color? onCheckbox,
    Color? cardShadow,
  }) {
    return CmColors(
      brightness: brightness ?? this.brightness,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      brand: brand ?? this.brand,
      onBrand: onBrand ?? this.onBrand,
      green: green ?? this.green,
      onGreen: onGreen ?? this.onGreen,
      greenSolid: greenSolid ?? this.greenSolid,
      onGreenSolid: onGreenSolid ?? this.onGreenSolid,
      actionOnGreen: actionOnGreen ?? this.actionOnGreen,
      onActionOnGreen: onActionOnGreen ?? this.onActionOnGreen,
      line: line ?? this.line,
      controlBorder: controlBorder ?? this.controlBorder,
      inputBorder: inputBorder ?? this.inputBorder,
      danger: danger ?? this.danger,
      noticeBg: noticeBg ?? this.noticeBg,
      noticeText: noticeText ?? this.noticeText,
      tagBg: tagBg ?? this.tagBg,
      tagText: tagText ?? this.tagText,
      foodBg: foodBg ?? this.foodBg,
      heroBg: heroBg ?? this.heroBg,
      errorBg: errorBg ?? this.errorBg,
      errorText: errorText ?? this.errorText,
      progressBg: progressBg ?? this.progressBg,
      progressBorder: progressBorder ?? this.progressBorder,
      reviewBg: reviewBg ?? this.reviewBg,
      disabledBg: disabledBg ?? this.disabledBg,
      checkbox: checkbox ?? this.checkbox,
      onCheckbox: onCheckbox ?? this.onCheckbox,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  CmColors lerp(covariant CmColors? other, double t) {
    if (other == null) return this;
    return CmColors(
      brightness: t < 0.5 ? brightness : other.brightness,
      background: _mix(background, other.background, t),
      surface: _mix(surface, other.surface, t),
      text: _mix(text, other.text, t),
      muted: _mix(muted, other.muted, t),
      brand: _mix(brand, other.brand, t),
      onBrand: _mix(onBrand, other.onBrand, t),
      green: _mix(green, other.green, t),
      onGreen: _mix(onGreen, other.onGreen, t),
      greenSolid: _mix(greenSolid, other.greenSolid, t),
      onGreenSolid: _mix(onGreenSolid, other.onGreenSolid, t),
      actionOnGreen: _mix(actionOnGreen, other.actionOnGreen, t),
      onActionOnGreen: _mix(onActionOnGreen, other.onActionOnGreen, t),
      line: _mix(line, other.line, t),
      controlBorder: _mix(controlBorder, other.controlBorder, t),
      inputBorder: _mix(inputBorder, other.inputBorder, t),
      danger: _mix(danger, other.danger, t),
      noticeBg: _mix(noticeBg, other.noticeBg, t),
      noticeText: _mix(noticeText, other.noticeText, t),
      tagBg: _mix(tagBg, other.tagBg, t),
      tagText: _mix(tagText, other.tagText, t),
      foodBg: _mix(foodBg, other.foodBg, t),
      heroBg: _mix(heroBg, other.heroBg, t),
      errorBg: _mix(errorBg, other.errorBg, t),
      errorText: _mix(errorText, other.errorText, t),
      progressBg: _mix(progressBg, other.progressBg, t),
      progressBorder: _mix(progressBorder, other.progressBorder, t),
      reviewBg: _mix(reviewBg, other.reviewBg, t),
      disabledBg: _mix(disabledBg, other.disabledBg, t),
      checkbox: _mix(checkbox, other.checkbox, t),
      onCheckbox: _mix(onCheckbox, other.onCheckbox, t),
      cardShadow: _mix(cardShadow, other.cardShadow, t),
    );
  }
}

extension CmThemeContext on BuildContext {
  CmColors get cm => CmColors.of(this);
}

TextStyle cmText(
  CmColors c, {
  double size = 16,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double height = 1.6,
  double letterSpacing = 0,
  bool underline = false,
  TextDecorationStyle? decorationStyle,
}) {
  final fg = color ?? c.text;
  return TextStyle(
    fontSize: size,
    fontWeight: weight,
    color: fg,
    height: height,
    letterSpacing: letterSpacing,
    decoration: underline ? TextDecoration.underline : TextDecoration.none,
    decorationColor: fg,
    decorationStyle: decorationStyle,
    decorationThickness: 1.1,
  );
}

double h1SizeFor(double viewportWidth) =>
    (viewportWidth * 0.05).clamp(32.0, 56.0).toDouble();

bool isPhone(double w) => w <= 680;
bool isNavCompact(double w) => w <= 760;
bool isTiny(double w) => w <= 360;
double sectionGap(double w) => isPhone(w) ? 34 : 48;
double panelPadding(double w) => isTiny(w) ? 14 : (isPhone(w) ? 17 : 22);

EdgeInsets mainPadding(double w) {
  if (isPhone(w)) {
    final side = isTiny(w) ? 12.0 : 16.0;
    return EdgeInsets.fromLTRB(side, 26, side, 45);
  }
  return const EdgeInsets.fromLTRB(28, 42, 28, 70);
}

ThemeData buildCmTheme(CmColors c) {
  final isDark = c.isDark;
  final base = ThemeData(brightness: c.brightness, useMaterial3: true);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: c.brand,
        brightness: c.brightness,
      ).copyWith(
        primary: c.brand,
        onPrimary: c.onBrand,
        secondary: c.green,
        onSecondary: c.onGreen,
        error: c.danger,
        onError: isDark ? const Color(0xFF3A0E09) : c.onBrand,
        surface: c.surface,
        onSurface: c.text,
        outline: c.inputBorder,
        outlineVariant: c.line,
        surfaceContainerLowest: c.background,
        surfaceContainerLow: c.surface,
        surfaceContainer: c.surface,
        surfaceContainerHigh: c.surface,
        surfaceContainerHighest: c.tagBg,
      );
  return base.copyWith(
    brightness: c.brightness,
    colorScheme: scheme,
    extensions: [c],
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    cardColor: c.surface,
    dividerColor: c.line,
    hintColor: c.muted,
    disabledColor: c.muted,
    primaryColor: c.brand,
    textTheme: base.textTheme
        .apply(bodyColor: c.text, displayColor: c.text)
        .copyWith(
          bodyMedium: cmText(c),
          bodyLarge: cmText(c),
          bodySmall: cmText(c, size: 14),
        ),
    iconTheme: IconThemeData(color: c.text),
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.line),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.brand,
      selectionColor: c.brand.withValues(alpha: isDark ? 0.34 : 0.27),
      selectionHandleColor: c.brand,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.green,
      linearTrackColor: c.progressBorder,
    ),
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    splashFactory: InkRipple.splashFactory,
  );
}
