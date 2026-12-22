import 'package:material_ui/material_ui.dart';

import '../domain/board/board_choice.dart';
import 'preferences_scope.dart';

/// The board's small, high-contrast palette. Choice colors live with each
/// choice's visual in the domain data.
abstract final class CareBridgeColors {
  static const background = Color(0xFFF5F7F4);
  static const surface = Colors.white;
  static const brand = Color(0xFF245D58);
  static const ink = Color(0xFF102B29);
  static const outline = Color(0xFF173A37);
  static const idleVisual = Color(0xFFE1ECEA);
}

/// The colors one choice is drawn in.
@immutable
class CardColors {
  const CardColors({
    required this.background,
    required this.ink,
    required this.picture,
    required this.onPicture,
    required this.focus,
  });

  /// For the choice as the caregiver wants cards to look: on its own color,
  /// or plain when card colors are turned off.
  factory CardColors.of(BuildContext context, BoardChoice choice) {
    final palette = CareBridgePalette.of(context);
    return PreferencesScope.of(context).display.cardColors
        ? palette.colorfulCard.on(choice.colorOption.color)
        : palette.plainCard;
  }

  final Color background;

  /// The words.
  final Color ink;

  /// Drawn pictures, and the round marks in a card's corners.
  final Color picture;

  /// The sign inside such a mark.
  final Color onPicture;

  /// The keyboard and switch-access focus ring.
  final Color focus;

  CardColors on(Color background) => CardColors(
    background: background,
    ink: ink,
    picture: picture,
    onPicture: onPicture,
    focus: focus,
  );
}

/// Colors and stroke widths the board draws with, on a light or a dark
/// background and in standard or high contrast. Each choice keeps its own
/// color in all of them, so choices stay distinguishable. High contrast makes
/// text, icons, and every border black or white and heavier. Selection always
/// keeps its cues other than color.
@immutable
class CareBridgePalette extends ThemeExtension<CareBridgePalette> {
  const CareBridgePalette({
    required this.isHighContrast,
    required this.isDark,
    required this.background,
    required this.surface,
    required this.selectedSurface,
    required this.onSelectedSurface,
    required this.ink,
    required this.outline,
    required this.idleBorder,
    required this.idleBorderWidth,
    required this.selectedBorderWidth,
    required this.confirmationBorder,
    required this.confirmationBorderWidth,
    required this.idleVisual,
    required this.focus,
    required this.colorfulCard,
    required this.plainCard,
  });

  static const standard = CareBridgePalette(
    isHighContrast: false,
    isDark: false,
    background: CareBridgeColors.background,
    surface: CareBridgeColors.surface,
    selectedSurface: CareBridgeColors.brand,
    onSelectedSurface: CareBridgeColors.surface,
    ink: CareBridgeColors.ink,
    outline: CareBridgeColors.outline,
    idleBorder: Color(0x33173A37),
    idleBorderWidth: 2,
    selectedBorderWidth: 6,
    confirmationBorder: CareBridgeColors.brand,
    confirmationBorderWidth: 2,
    idleVisual: CareBridgeColors.idleVisual,
    focus: CareBridgeColors.brand,
    colorfulCard: _standardCard,
    plainCard: _standardCard,
  );

  static const highContrast = CareBridgePalette(
    isHighContrast: true,
    isDark: false,
    background: Colors.white,
    surface: Colors.white,
    selectedSurface: Colors.black,
    onSelectedSurface: Colors.white,
    ink: Colors.black,
    outline: Colors.black,
    idleBorder: Colors.black,
    idleBorderWidth: 3,
    selectedBorderWidth: 8,
    confirmationBorder: Colors.black,
    confirmationBorderWidth: 3,
    idleVisual: Colors.white,
    focus: Colors.black,
    colorfulCard: _blackOnWhiteCard,
    plainCard: _blackOnWhiteCard,
  );

  static const dark = CareBridgePalette(
    isHighContrast: false,
    isDark: true,
    background: Color(0xFF101A19),
    surface: Color(0xFF1B2A28),
    selectedSurface: Color(0xFF8FD3CB),
    onSelectedSurface: Color(0xFF06201D),
    ink: Color(0xFFE9F2F0),
    outline: Color(0xFFCFE3E0),
    idleBorder: Color(0x59CFE3E0),
    idleBorderWidth: 2,
    selectedBorderWidth: 6,
    confirmationBorder: Color(0xFF8FD3CB),
    confirmationBorderWidth: 2,
    idleVisual: Color(0xFF243633),
    focus: Color(0xFF8FD3CB),
    colorfulCard: _standardCard,
    plainCard: CardColors(
      background: Color(0xFF223330),
      ink: Color(0xFFE9F2F0),
      picture: Color(0xFFCFE3E0),
      onPicture: Color(0xFF101A19),
      focus: Color(0xFF8FD3CB),
    ),
  );

  static const darkHighContrast = CareBridgePalette(
    isHighContrast: true,
    isDark: true,
    background: Colors.black,
    surface: Colors.black,
    selectedSurface: Colors.white,
    onSelectedSurface: Colors.black,
    ink: Colors.white,
    outline: Colors.white,
    idleBorder: Colors.white,
    idleBorderWidth: 3,
    selectedBorderWidth: 8,
    confirmationBorder: Colors.white,
    confirmationBorderWidth: 3,
    idleVisual: Colors.black,
    focus: Colors.white,
    colorfulCard: _blackOnWhiteCard,
    plainCard: CardColors(
      background: Colors.black,
      ink: Colors.white,
      picture: Colors.white,
      onPicture: Colors.black,
      focus: Colors.white,
    ),
  );

  static CareBridgePalette named({
    required bool highContrast,
    required bool dark,
  }) => switch ((highContrast, dark)) {
    (false, false) => standard,
    (true, false) => CareBridgePalette.highContrast,
    (false, true) => CareBridgePalette.dark,
    (true, true) => darkHighContrast,
  };

  static const _standardCard = CardColors(
    background: CareBridgeColors.surface,
    ink: CareBridgeColors.ink,
    picture: CareBridgeColors.outline,
    onPicture: CareBridgeColors.surface,
    focus: CareBridgeColors.brand,
  );
  static const _blackOnWhiteCard = CardColors(
    background: Colors.white,
    ink: Colors.black,
    picture: Colors.black,
    onPicture: Colors.white,
    focus: Colors.black,
  );

  final bool isHighContrast;
  final bool isDark;
  final Color background;

  /// The confirmation area before anything is selected.
  final Color surface;

  /// The confirmation area once a choice is selected, and its text.
  final Color selectedSurface;
  final Color onSelectedSurface;

  /// Text and icons drawn on [background] and [surface].
  final Color ink;

  /// Icons and the selected border.
  final Color outline;
  final Color idleBorder;
  final double idleBorderWidth;
  final double selectedBorderWidth;
  final Color confirmationBorder;
  final double confirmationBorderWidth;
  final Color idleVisual;

  /// The keyboard and switch-access focus ring outside cards.
  final Color focus;

  /// Cards on their choice's own color, which is light on every background.
  final CardColors colorfulCard;

  /// Cards while card colors are turned off.
  final CardColors plainCard;

  static CareBridgePalette of(BuildContext context) =>
      Theme.of(context).extension<CareBridgePalette>() ?? standard;

  @override
  CareBridgePalette copyWith() => this;

  // Contrast changes at once instead of fading through weaker in-between
  // colors.
  @override
  CareBridgePalette lerp(CareBridgePalette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

ThemeData buildCareBridgeTheme({
  bool highContrast = false,
  bool dark = false,
  bool reducesMotion = false,
}) {
  final palette = CareBridgePalette.named(
    highContrast: highContrast,
    dark: dark,
  );
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: CareBridgeColors.brand,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: palette.background,
      contrastLevel: highContrast ? 1 : 0,
    ),
    scaffoldBackgroundColor: palette.background,
    // Without motion a touch still tints what it is on, but nothing spreads.
    splashFactory: reducesMotion ? NoSplash.splashFactory : null,
    extensions: [palette],
    useMaterial3: true,
  );
}
