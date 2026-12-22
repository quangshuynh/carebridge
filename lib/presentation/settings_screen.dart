import 'package:material_ui/material_ui.dart';

import '../application/care_bridge.dart';
import '../application/preferences_controller.dart';
import '../domain/preferences/preferences.dart';
import 'backup_settings_section.dart';
import 'board/board_preview.dart';
import 'care_bridge_theme.dart';
import 'caregiver_route.dart';
import 'choices/choices_editor_screen.dart';
import 'messages.dart';
import 'settings/board_layout_screen.dart';
import 'settings/boards_screen.dart';
import 'settings/earlier_versions_screen.dart';
import 'settings/languages_screen.dart';
import 'settings/look_screen.dart';
import 'settings/settings_code_screen.dart';
import 'settings/sound_screen.dart';
import 'settings/start_over_screen.dart';
import 'settings/touch_screen.dart';
import 'widgets/board_edit_status.dart';
import 'widgets/caregiver_widgets.dart';
import 'widgets/focus_ring.dart';

/// Caregiver-facing settings, reached from the board by a deliberate hold.
/// Changes apply at once and are kept on the device.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({required this.app, super.key});
  final CareBridge app;

  void _open(BuildContext context, WidgetBuilder page) {
    app.library.clearResult();
    Navigator.of(context).push(caregiverRoute<void>(context, page));
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    return CaregiverScaffold(
      title: messages.settingsTitle,
      listKey: const Key('settings-list'),
      action: _MenuLanguageButton(preferences: app.preferences),
      children: [
        ListenableBuilder(
          listenable: app.library,
          builder: (context, _) =>
              switch (boardLoadProblem(messages, app.library.condition)) {
                null => const SizedBox.shrink(),
                final problem => Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: CaregiverStatus(
                    key: const Key('settings-load-problem'),
                    message: problem,
                    isProblem: true,
                  ),
                ),
              },
        ),
        ListenableBuilder(
          listenable: app.preferences,
          builder: (context, _) => CaregiverSwitch(
            name: 'high-contrast',
            icon: Icons.contrast_rounded,
            title: messages.highContrast,
            value: app.preferences.preferences.display.highContrast,
            onChanged: (value) => app.preferences.updateDisplay(
              (display) => display.copyWith(highContrast: value),
            ),
          ),
        ),
        if (MediaQuery.highContrastOf(context))
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              messages.systemHighContrastNote,
              key: const Key('system-high-contrast-note'),
              style: caregiverBodyStyle(context),
            ),
          ),
        const SizedBox(height: 32),
        CaregiverButton(
          key: const Key('settings-done'),
          icon: Icons.arrow_back_rounded,
          label: messages.backToBoard,
          filled: true,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(height: 48),
        CaregiverSection(
          title: messages.choicesTitle,
          help: messages.settingsChoicesBody,
          children: [
            CaregiverButton(
              key: const Key('settings-edit-choices'),
              icon: Icons.grid_view_rounded,
              label: messages.editChoices,
              onPressed: () => _open(
                context,
                (context) => ChoicesEditorScreen(
                  app: app,
                  boardId: app.library.active.id,
                ),
              ),
            ),
            ListenableBuilder(
              listenable: app.library,
              builder: (context, _) =>
                  TryBoardButton(app: app, boardId: app.library.active.id),
            ),
            ListenableBuilder(
              listenable: app.library,
              builder: (context, _) => CaregiverLink(
                key: const Key('settings-boards'),
                icon: Icons.dashboard_rounded,
                title: messages.boardListTitle,
                value: messages.boardListValue(
                  app.library.active.name,
                  app.library.library.boards.length,
                ),
                onPressed: app.library.isLoaded
                    ? () => _open(context, (context) => BoardsScreen(app: app))
                    : null,
              ),
            ),
            ListenableBuilder(
              listenable: app.library,
              builder: (context, _) => CaregiverLink(
                key: const Key('settings-layout'),
                icon: Icons.dashboard_customize_rounded,
                title: messages.layoutTitle,
                value: layoutSummary(messages, app.library.active.options),
                onPressed: app.library.isLoaded
                    ? () => _open(
                        context,
                        (context) => BoardLayoutScreen(
                          app: app,
                          boardId: app.library.active.id,
                        ),
                      )
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 48),
        ListenableBuilder(
          listenable: Listenable.merge([app.preferences, app.library]),
          builder: (context, _) {
            final Preferences(:display, :sound, :touch) =
                app.preferences.preferences;
            final board = app.library.active;
            return CaregiverSection(
              title: messages.settingsLook,
              children: [
                CaregiverLink(
                  key: const Key('settings-look'),
                  icon: Icons.palette_rounded,
                  title: messages.lookTitle,
                  value: lookSummary(messages, display),
                  onPressed: () =>
                      _open(context, (context) => LookScreen(app: app)),
                ),
                CaregiverLink(
                  key: const Key('settings-touch'),
                  icon: Icons.touch_app_rounded,
                  title: messages.touchTitle,
                  value: holdTimeName(messages, touch.hold),
                  onPressed: () =>
                      _open(context, (context) => TouchScreen(app: app)),
                ),
                CaregiverLink(
                  key: const Key('settings-sound'),
                  icon: Icons.volume_up_rounded,
                  title: messages.soundTitle,
                  value: soundSummary(messages, sound),
                  onPressed: () =>
                      _open(context, (context) => SoundScreen(app: app)),
                ),
                CaregiverLink(
                  key: const Key('settings-languages'),
                  icon: Icons.translate_rounded,
                  title: messages.languageTitle,
                  value: languagesSummary(board),
                  onPressed: () => _open(
                    context,
                    (context) => LanguagesScreen(app: app, boardId: board.id),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 48),
        CaregiverSection(
          title: messages.resetSectionTitle,
          help: messages.resetSectionHelp,
          children: [
            CaregiverLink(
              key: const Key('settings-versions'),
              icon: Icons.history_rounded,
              title: messages.versionListTitle,
              onPressed: () =>
                  _open(context, (context) => EarlierVersionsScreen(app: app)),
            ),
            ListenableBuilder(
              listenable: app.settingsCode,
              builder: (context, _) => CaregiverLink(
                key: const Key('settings-code'),
                icon: Icons.lock_rounded,
                title: messages.codeTitle,
                value: app.settingsCode.isOn
                    ? messages.codeOn
                    : messages.codeOff,
                onPressed: () => _open(
                  context,
                  (context) =>
                      SettingsCodeScreen(settingsCode: app.settingsCode),
                ),
              ),
            ),
            CaregiverLink(
              key: const Key('settings-start-over'),
              icon: Icons.restart_alt_rounded,
              title: messages.resetTitle,
              onPressed: () =>
                  _open(context, (context) => StartOverScreen(app: app)),
            ),
          ],
        ),
        // Last, so its messages never move the controls above.
        if (app.backup case final backup?) ...[
          const SizedBox(height: 48),
          BackupSettingsSection(
            controller: backup,
            textStyle: caregiverTitleStyle(context),
          ),
        ],
      ],
    );
  }
}

/// Shows settings in the other language at once. It is named in that
/// language, for a caregiver who cannot read the one shown.
class _MenuLanguageButton extends StatelessWidget {
  const _MenuLanguageButton({required this.preferences});
  final PreferencesController preferences;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final shown = context.menuLanguage;
    final other = MenuLanguage.values.firstWhere(
      (option) => option.language != null && option.language != shown,
    );
    final language = other.language!;
    void showOther() => preferences.update(
      (preferences) => preferences.copyWith(menuLanguage: other),
    );
    return Semantics(
      button: true,
      attributedLabel: spokenText([
        (language, boardMessages(language).settingsInLanguage),
      ]),
      onTap: showOther,
      excludeSemantics: true,
      // Beside a title that grows no further either.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.34,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 128),
          child: FocusRing(
            radius: 16,
            child: OutlinedButton(
              key: const Key('menu-language-toggle'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(56, 56),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                backgroundColor: palette.surface,
                foregroundColor: palette.ink,
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
                side: caregiverBorder(palette),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: showOther,
              child: Text(
                language.ownName,
                textAlign: TextAlign.center,
                // No wider than its words, which leaves room for the title.
                textWidthBasis: TextWidthBasis.longestLine,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
