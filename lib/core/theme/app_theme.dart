import 'package:flutter/material.dart';

/// 앱 디자인 기준: 색·글꼴·모서리·간격. 화면은 여기 값만 쓴다.
abstract final class AppTheme {
  static const seed = Color(0xFF2F6BFF);

  /// 앱에 넣은 글꼴(pubspec.yaml). 기기마다 시스템 글꼴이 달라 생기는 글자 폭 차이를 없앤다.
  static const fontFamily = 'LocscoreSans';

  // 색 (밝은 테마 기준)
  static const ink = Color(0xFF191F28); // 본문
  static const ink2 = Color(0xFF4E5968); // 보조
  static const ink3 = Color(0xFF8B95A1); // 설명·근거
  static const line = Color(0xFFE5E8EB);
  static const bg = Color(0xFFF2F4F6);
  static const card = Colors.white;
  static const brandSoft = Color(0xFFE8F0FF);
  static const good = Color(0xFF12A150);
  static const goodSoft = Color(0xFFE5F6EC);
  static const bad = Color(0xFFE5484D);
  static const badSoft = Color(0xFFFDECEC);
  static const neutralSoft = Color(0xFFF1F3F5);
  static const warn = Color(0xFFB26B00); // 주의(빨강보다 약하게)
  static const warnSoft = Color(0xFFFFF3D6);

  // 모서리·간격
  static const radius = 18.0;
  static const radiusSm = 12.0;
  static const pad = 20.0;

  /// [fontPackage]: 다른 앱에 넣었을 때 글꼴을 찾을 패키지 이름('locscore_app'). 단독 앱은 null.
  static ThemeData light({String? fontPackage}) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light).copyWith(
      primary: seed,
      surface: card,
      onSurface: ink,
      onSurfaceVariant: ink2,
      outline: line,
      outlineVariant: line,
      surfaceContainerHighest: neutralSoft,
      surfaceContainerHigh: neutralSoft,
      surfaceContainer: bg,
      surfaceContainerLow: bg,
      error: bad,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: fontFamily, package: fontPackage);
    final t = base.textTheme.apply(bodyColor: ink, displayColor: ink);
    TextStyle k(TextStyle? s, double size, FontWeight w, {double h = 1.4}) =>
        (s ?? const TextStyle()).copyWith(fontSize: size, fontWeight: w, height: h, letterSpacing: -0.3);
    final text = t.copyWith(
      headlineLarge: k(t.headlineLarge, 30, FontWeight.w800, h: 1.25),
      headlineMedium: k(t.headlineMedium, 26, FontWeight.w800, h: 1.25),
      headlineSmall: k(t.headlineSmall, 22, FontWeight.w700, h: 1.3),
      titleLarge: k(t.titleLarge, 20, FontWeight.w700, h: 1.3),
      titleMedium: k(t.titleMedium, 17, FontWeight.w700),
      titleSmall: k(t.titleSmall, 15, FontWeight.w700),
      bodyLarge: k(t.bodyLarge, 16, FontWeight.w500),
      bodyMedium: k(t.bodyMedium, 15, FontWeight.w400, h: 1.45),
      bodySmall: k(t.bodySmall, 13, FontWeight.w400, h: 1.45).copyWith(color: ink3),
      labelLarge: k(t.labelLarge, 15, FontWeight.w600),
      labelMedium: k(t.labelMedium, 13, FontWeight.w600),
      labelSmall: k(t.labelSmall, 12, FontWeight.w600),
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm + 2));
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        foregroundColor: ink,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
      ),
      dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: shape,
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: shape,
          foregroundColor: ink,
          side: const BorderSide(color: line),
          backgroundColor: card,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: text.labelLarge)),
      chipTheme: ChipThemeData(
        backgroundColor: card,
        selectedColor: ink,
        checkmarkColor: Colors.white,
        side: const BorderSide(color: line),
        shape: const StadiumBorder(),
        labelStyle: text.labelMedium?.copyWith(color: ink),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: neutralSoft,
          selectedBackgroundColor: card,
          selectedForegroundColor: ink,
          foregroundColor: ink3,
          side: const BorderSide(color: Colors.transparent),
          shape: shape,
          textStyle: text.labelLarge,
          minimumSize: const Size(0, 46),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: text.bodyLarge?.copyWith(color: ink3, fontWeight: FontWeight.w400),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSm + 2), borderSide: const BorderSide(color: line)),
        enabledBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSm + 2), borderSide: const BorderSide(color: line)),
        focusedBorder:
            OutlineInputBorder(borderRadius: BorderRadius.circular(radiusSm + 2), borderSide: const BorderSide(color: seed, width: 1.6)),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: ink2,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodySmall,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSm)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent),
      dialogTheme: const DialogThemeData(backgroundColor: card, surfaceTintColor: Colors.transparent),
      popupMenuTheme: const PopupMenuThemeData(color: card, surfaceTintColor: Colors.transparent),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: seed),
    );
  }

  /// 어두운 테마(지금은 쓰지 않음: 기기마다 같은 모양을 위해 밝은 테마로 고정).
  static ThemeData dark() => light();

  /// 보통 가게 대비 차이·강점/약점 색.
  static Color positive(BuildContext c) => good;
  static Color negative(BuildContext c) => bad;

  /// 등급 색(매우 유리 → 매우 불리).
  static Color grade(String grade) => switch (grade) {
        '매우 유리' => const Color(0xFF0E8A45),
        '유리' => const Color(0xFF3FA34D),
        '보통' => const Color(0xFF6B7684),
        '불리' => const Color(0xFFE07B00),
        '매우 불리' => bad,
        _ => const Color(0xFF6B7684),
      };
}
