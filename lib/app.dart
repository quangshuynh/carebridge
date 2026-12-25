import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'application/care_bridge.dart';
import 'domain/preferences/preferences.dart';
import 'l10n/app_localizations.dart';
import 'presentation/care_bridge_theme.dart';
import 'presentation/communication_board_screen.dart';
import 'presentation/preferences_scope.dart';
import 'presentation/widgets/choice_picture.dart';
import 'presentation/widgets/touch_gate.dart';
import 'presentation/widgets/touch_guard.dart';
import 'services/care_bridge_services.dart';

class CareBridgeApp extends StatefulWidget {
  const CareBridgeApp({required this.services, this.now, super.key});
  final CareBridgeServices services;

  /// The clock for communication events and accidental repeats; tests inject
  /// a fake one.
  final DateTime Function()? now;

  /// How long a slow device may take to read the saved boards before the
  /// original choices are shown instead of the launch screen.
  static const longestLaunch = Duration(seconds: 2);

  @override
  State<CareBridgeApp> createState() => _CareBridgeAppState();
}

class _CareBridgeAppState extends State<CareBridgeApp>
    with WidgetsBindingObserver {
  late final CareBridge _app = CareBridge(widget.services, now: widget.now);

  // Speech stops when CareBridge leaves the screen so it cannot resume or
  // play late after returning. What was communicated stays selected.
  late final AppLifecycleListener _lifecycle;

  /// Runs while the system's launch screen is still up.
  Timer? _launch;

  final _pages = PageChanges();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = AppLifecycleListener(onHide: _app.board.stopSpeech);
    // The launch screen stays until the saved boards are read, so nobody
    // sees, or taps, other choices than their own first.
    WidgetsBinding.instance.deferFirstFrame();
    _launch = Timer(CareBridgeApp.longestLaunch, () {
      _finishLaunch();
      // Saved boards that come only now change what someone is looking at.
      _app.library.addListener(_onLateBoards);
    });
    unawaited(_app.load().whenComplete(_finishLaunch));
  }

  void _onLateBoards() {
    _app.library.removeListener(_onLateBoards);
    _app.board.settle();
  }

  void _finishLaunch() {
    if (_launch == null) return;
    _launch!.cancel();
    _launch = null;
    WidgetsBinding.instance.allowFirstFrame();
  }

  @override
  void dispose() {
    // Not during the frame that removes the app.
    scheduleMicrotask(_finishLaunch);
    _launch?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _lifecycle.dispose();
    _app.dispose();
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _app.preferences,
    builder: (context, _) {
      final preferences = _app.preferences.preferences;
      final Preferences(:display, :menuLanguage) = preferences;
      // Android and an iPhone each have their own setting for this.
      final device =
          WidgetsBinding.instance.platformDispatcher.accessibilityFeatures;
      final reducesMotion =
          display.reducesMotion ||
          device.disableAnimations ||
          device.reduceMotion;
      ThemeData theme({required bool highContrast}) => buildCareBridgeTheme(
        highContrast: highContrast,
        dark: display.darkBackground,
        reducesMotion: reducesMotion,
      );
      return MaterialApp(
        title: 'CareBridge',
        debugShowCheckedModeBanner: false,
        navigatorObservers: [_pages],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        // Null follows the device.
        locale: menuLanguage.language?.locale,
        theme: theme(highContrast: display.highContrast),
        // Used whenever the device itself asks for more contrast (iOS
        // Increase Contrast), whatever the CareBridge setting.
        highContrastTheme: theme(highContrast: true),
        // Contrast changes take effect at once, never as a fade.
        themeAnimationDuration: Duration.zero,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reducesMotion),
          child: PreferencesScope(
            preferences: preferences,
            child: MediaScope(
              store: widget.services.media,
              // Behind the launch screen are choices nobody can see.
              child: TouchGate(
                isClosed: () => _launch != null,
                child: TouchGuard(pages: _pages, child: child!),
              ),
            ),
          ),
        ),
        home: CommunicationBoardScreen(app: _app),
      );
    },
  );
}
