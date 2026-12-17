import 'package:flutter/material.dart';

/// Warm editorial "digital grimoire" identity, shared with the web client
/// (DESIGN.md, Mobile UI Design). The paper, forest and mint palette stays
/// fixed across wallpapers so the status colors keep their meaning.
class KronicleTheme {
  // ——— UI fonts (bundled, no Google requests) ———
  static const ui = 'Public Sans'; // navigation, forms, cards, metadata
  static const prose = 'Source Serif 4'; // headings and rendered Markdown
  static const editor = 'iA Writer Quattro'; // drafting + code/slugs

  // ——— Light "paper" ———
  static const _paper = Color(0xFFFAF9F5);
  static const _paperSurface = Color(0xFFFFFEFB);
  static const _paperSurfaceHigh = Color(0xFFF0EFE8);
  static const _ink = Color(0xFF202E29);
  static const _inkMuted = Color(0xFF515D58);
  static const _inkFaint = Color(0xFF646E68);
  static const _line = Color(0xFFE1E1D7);
  static const _accent = Color(0xFF205747);
  static const _accentInk = Color(0xFF1B5141);

  // ——— Dark "candlelit study" ———
  static const _study = Color(0xFF171F1D);
  static const _studySurface = Color(0xFF202B27);
  static const _studySurfaceHigh = Color(0xFF293632);
  static const _studyInk = Color(0xFFF2F1E9);
  static const _studyInkMuted = Color(0xFFC3CCC4);
  static const _studyInkFaint = Color(0xFFA6B1AA);
  static const _studyLine = Color(0xFF394741);
  static const _studyAccent = Color(0xFF9ED2BC);
  static const _studyAccentInk = Color(0xFFB5E5CF);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final isLight = b == Brightness.light;
    final bg = isLight ? _paper : _study;
    final surface = isLight ? _paperSurface : _studySurface;
    final surfaceHigh = isLight ? _paperSurfaceHigh : _studySurfaceHigh;
    final ink = isLight ? _ink : _studyInk;
    final inkMuted = isLight ? _inkMuted : _studyInkMuted;
    final inkFaint = isLight ? _inkFaint : _studyInkFaint;
    final line = isLight ? _line : _studyLine;
    final accent = isLight ? _accent : _studyAccent;
    final accentInk = isLight ? _accentInk : _studyAccentInk;

    final scheme = ColorScheme.fromSeed(
      seedColor: _accent,
      brightness: b,
    ).copyWith(
      surface: bg,
      surfaceContainerLowest: bg,
      surfaceContainerLow: surface,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHigh,
      onSurface: ink,
      onSurfaceVariant: inkMuted,
      primary: accent,
      onPrimary: isLight ? _paper : _study,
      outline: inkFaint,
      outlineVariant: line,
    );

    final colors = KronicleColors(
      accentInk: accentInk,
      accentSoft: accent.withValues(alpha: isLight ? 0.12 : 0.18),
      inkMuted: inkMuted,
      inkFaint: inkFaint,
      line: line,
      stub: isLight ? const Color(0xFF855416) : const Color(0xFFEAC078),
      draft: isLight ? const Color(0xFF395A7D) : const Color(0xFFA5C8EC),
      canon: isLight ? const Color(0xFF266243) : const Color(0xFFA5D9AE),
      rejected: isLight ? const Color(0xFF9C3933) : const Color(0xFFF5A89D),
    );

    final base = isLight ? ThemeData.light() : ThemeData.dark();
    final textTheme = base.textTheme.apply(
      fontFamily: ui,
      bodyColor: ink,
      displayColor: ink,
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      textTheme: textTheme,
      extensions: [colors],
      // ——— Mostly flat, low shadow (DESIGN.md decision 35) ———
      // Static surfaces carry no shadow; separation comes from hairline
      // borders + tonal surface tints. Shadow is reserved for transient
      // overlays (dialogs, menus, the chat panel) below.
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: ink,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontFamily: prose,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: line),
        ),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: accent.withValues(alpha: isLight ? 0.16 : 0.24),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? accentInk : inkMuted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? accentInk : inkMuted,
            size: 22,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          minimumSize: const Size(64, 44),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        // A little lift so the FAB reads as floating, matching the chat bubble.
        elevation: 4,
        focusElevation: 4,
        hoverElevation: 6,
        highlightElevation: 8,
        backgroundColor: accent,
        foregroundColor: isLight ? _paper : _study,
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: inkFaint, fontFamily: ui),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: surface,
        selectedColor: colors.accentSoft,
        side: BorderSide(color: line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: textTheme.labelMedium?.copyWith(fontFamily: ui),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 8, // a transient overlay — keep it floating
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isLight ? _ink : _studySurfaceHigh,
        contentTextStyle: TextStyle(
          color: isLight ? _paper : _studyInk,
          fontFamily: ui,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Palette tokens Material's ColorScheme has no slot for: the per-status colors
/// and the warm ink/line shades. Read with `Theme.of(context).extension`.
@immutable
class KronicleColors extends ThemeExtension<KronicleColors> {
  final Color accentInk;
  final Color accentSoft;
  final Color inkMuted;
  final Color inkFaint;
  final Color line;
  final Color stub;
  final Color draft;
  final Color canon;
  final Color rejected;

  const KronicleColors({
    required this.accentInk,
    required this.accentSoft,
    required this.inkMuted,
    required this.inkFaint,
    required this.line,
    required this.stub,
    required this.draft,
    required this.canon,
    required this.rejected,
  });

  Color status(String s) => switch (s) {
        'stub' => stub,
        'draft' => draft,
        'canon' => canon,
        'rejected' => rejected,
        _ => inkMuted,
      };

  static KronicleColors of(BuildContext context) =>
      Theme.of(context).extension<KronicleColors>()!;

  @override
  KronicleColors copyWith({
    Color? accentInk,
    Color? accentSoft,
    Color? inkMuted,
    Color? inkFaint,
    Color? line,
    Color? stub,
    Color? draft,
    Color? canon,
    Color? rejected,
  }) =>
      KronicleColors(
        accentInk: accentInk ?? this.accentInk,
        accentSoft: accentSoft ?? this.accentSoft,
        inkMuted: inkMuted ?? this.inkMuted,
        inkFaint: inkFaint ?? this.inkFaint,
        line: line ?? this.line,
        stub: stub ?? this.stub,
        draft: draft ?? this.draft,
        canon: canon ?? this.canon,
        rejected: rejected ?? this.rejected,
      );

  @override
  KronicleColors lerp(ThemeExtension<KronicleColors>? other, double t) {
    if (other is! KronicleColors) return this;
    return KronicleColors(
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      line: Color.lerp(line, other.line, t)!,
      stub: Color.lerp(stub, other.stub, t)!,
      draft: Color.lerp(draft, other.draft, t)!,
      canon: Color.lerp(canon, other.canon, t)!,
      rejected: Color.lerp(rejected, other.rejected, t)!,
    );
  }
}
