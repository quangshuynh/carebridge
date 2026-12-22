import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../application/care_bridge.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/choice_visual_catalog.dart';
import '../../services/care_bridge_services.dart';
import '../../services/photo_source.dart';
import '../../services/speech_service.dart';
import '../messages.dart';
import '../widgets/board_edit_status.dart';
import '../widgets/caregiver_widgets.dart';
import 'form/choice_preview.dart';
import 'form/color_section.dart';
import 'form/form_questions.dart';
import 'form/form_status.dart';
import 'form/photo_result.dart';
import 'form/phrase_recorder.dart';
import 'form/picture_draft.dart';
import 'form/picture_section.dart';
import 'form/recording_section.dart';
import 'form/still_scroll_behavior.dart';
import 'form/words_draft.dart';
import 'form/words_section.dart';

/// Adds a choice, or changes [editing]'s words, voice, and picture. Nothing
/// is saved until Save; leaving with unsaved changes asks first.
class ChoiceFormScreen extends StatefulWidget {
  const ChoiceFormScreen({
    required this.app,
    required this.boardId,
    required this.place,
    this.editing,
    super.key,
  });
  final CareBridge app;
  final String boardId;

  /// Where a new choice is added.
  final BoardPlace place;

  /// The choice being changed; null adds a new one.
  final BoardChoice? editing;

  @override
  State<ChoiceFormScreen> createState() => _ChoiceFormScreenState();
}

class _ChoiceFormScreenState extends State<ChoiceFormScreen> {
  late final _words = AllWordsDraft(
    widget.app.library.library.byId(widget.boardId) ??
        widget.app.library.active,
    widget.editing,
  );
  late final _picture = PictureDraft(widget.editing?.picture);
  late final String _savedColorId =
      widget.editing?.colorId ?? ChoiceVisualCatalog.colors.first.id;
  late String _colorId = _savedColorId;

  /// Null when this device cannot record.
  late final PhraseRecorder? _recorder = switch (widget.app.services) {
    CareBridgeServices(:final speech, :final media?, :final recorder?) =>
      PhraseRecorder(microphone: recorder, media: media, speech: speech),
    _ => null,
  };
  late final SpeechService _speech = switch (_recorder) {
    null => widget.app.services.speech,
    final recorder => SpeechAfterRecording(
      widget.app.services.speech,
      recorder,
    ),
  };
  late final AppLifecycleListener _lifecycle;

  bool _isPictureMissing = false;
  FormStatus? _status;
  bool _isSaving = false;

  /// The page is being left, so whatever is still to come changes nothing.
  bool _isLeft = false;

  bool get _hasChanges =>
      _words.hasChanges || _picture.hasChanges || _colorId != _savedColorId;

  bool get _needsAttention => _isPictureMissing || _words.hasProblem;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _recorder?.cancel);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _recorder?.dispose();
    _words.dispose();
    _picture.dispose();
    super.dispose();
  }

  Future<void> _record(WordsDraft words) async {
    final recorder = _recorder!;
    final phrase = words.typedPhrase;
    _closeKeyboard();
    final recording = recorder.record(words.language);
    setState(() {
      words.hasBegunRecording = true;
      _status = null;
    });
    final (:end, :file) = await recording;
    if (!mounted) return;
    setState(() {
      if (file != null) words.keepRecording(file, of: phrase);
      // A screen reader would say it into a recording that began meanwhile.
      if (recorder.language == null) {
        _status = FormStatus.afterRecording(end, context.messages);
      }
    });
  }

  Future<void> _removeRecording(WordsDraft words) async {
    unawaited(_recorder?.cancel());
    final isConfirmed = await confirmRemovingRecording(
      context,
      words.recordedPhrase,
    );
    if (!isConfirmed || !mounted) return;
    setState(() {
      words.removeRecording();
      _status = FormStatus.done(context.messages.recordingRemoved);
    });
  }

  Future<void> _pickPhoto(PhotoOrigin origin) async {
    // The camera or the photo library is open already.
    if (_picture.isWaitingForPhoto) return;
    unawaited(_recorder?.cancel());
    _closeKeyboard();
    setState(() {
      _picture.expectPhoto();
      _status = null;
    });
    final result = await askForPhoto(
      origin,
      photos: widget.app.services.photos!,
      media: widget.app.services.media!,
    );
    if (!mounted) return;
    setState(() {
      _picture.receivePhoto(result);
      // It is only remembered when another kind was picked meanwhile.
      if (_picture.kind == PictureKind.photo) {
        _status = FormStatus.afterPhoto(result.end, context.messages);
      }
      _noticePicture();
    });
  }

  void _pickKind(PictureKind kind) => _change(() {
    _picture.kind = kind;
    _noticePicture();
  });

  /// Shows a change. What an earlier one led to is no longer the latest.
  void _change(VoidCallback change) => setState(() {
    change();
    _status = null;
  });

  void _noticePicture() =>
      _isPictureMissing = _isPictureMissing && _picture.picture == null;

  /// So that it does not hide what happens next. Only one on the screen: a
  /// keyboard or switch would lose its place on the page.
  void _closeKeyboard() {
    final focus = FocusManager.instance;
    if (focus.highlightMode == FocusHighlightMode.touch) {
      focus.primaryFocus?.unfocus();
    }
  }

  Future<void> _save() async {
    if (_isSaving || _isLeft) return;
    if (_recorder case final recorder? when recorder.language != null) {
      // What was just said can be heard before it is saved.
      recorder.stop();
      return;
    }
    final messages = context.messages;
    if (_picture.isWaitingForPhoto && _picture.kind == PictureKind.photo) {
      setState(() => _status = FormStatus.notSaved(messages.photoNotReady));
      return;
    }
    setState(() {
      _words.check();
      _isPictureMissing = _picture.picture == null;
      _status = null;
    });
    if (_needsAttention) return;
    final editing = widget.editing;
    final draft = ChoiceDraft(
      words: _words.toSave(),
      picture: _picture.picture!,
      colorId: _colorId,
    );
    _isSaving = true;
    final result = await widget.app.library.edit(
      widget.boardId,
      (board) => editing == null
          ? board.withAdded(widget.place, draft)
          : board.withEdited(editing.id, draft),
    );
    if (!mounted) return;
    _isSaving = false;
    if (result.isSaved) return _leave();
    setState(
      () => _status = FormStatus.notSaved(
        boardEditMessage(messages, result) ?? messages.formStillSaving,
      ),
    );
  }

  Future<void> _confirmLeave() async {
    final isConfirmed = await confirmDiscardingChanges(context);
    if (isConfirmed && mounted) _leave();
  }

  void _leave() {
    if (_isLeft) return;
    final page = ModalRoute.of(context);
    Navigator.of(context)
      // A question asked while saving needs no answer any more.
      ..popUntil((route) => route == page)
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final isNew = widget.editing == null;
    final services = widget.app.services;
    final status = switch (_status) {
      // Nothing takes attention or space from a recording.
      _ when _recorder?.language != null => null,
      null when _needsAttention => FormStatus.notSaved(messages.formAttention),
      final status => status,
    };
    return PopScope(
      canPop: _isLeft || !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        unawaited(_recorder?.cancel());
        _isLeft = didPop;
        if (!didPop) _confirmLeave();
      },
      child: ScrollConfiguration(
        behavior: const StillScrollBehavior(),
        child: CaregiverScaffold(
          title: isNew ? messages.formNewTitle : messages.formEditTitle,
          listKey: const Key('choice-form-list'),
          status: status == null
              ? null
              : CaregiverStatus(
                  key: Key(status.name),
                  message: status.message,
                  isProblem: status.isProblem,
                ),
          children: [
            // Always laid out as a whole, so that a keyboard or a switch can
            // go on to what is still far below.
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: SizedBox.square(
                    key: const Key('choice-form-preview'),
                    dimension: 160,
                    child: _preview(_picture.picture),
                  ),
                ),
                for (final words in _words.inEach) ...[
                  const SizedBox(height: 24),
                  _wordsSection(words),
                ],
                const SizedBox(height: 24),
                PictureSection(
                  draft: _picture,
                  isMissing: _isPictureMissing,
                  canPickPhotos:
                      services.photos != null && services.media != null,
                  previewOf: _preview,
                  onPickKind: _pickKind,
                  onPickPhoto: _pickPhoto,
                  onChanged: () => _change(_noticePicture),
                ),
                const SizedBox(height: 24),
                ColorSection(
                  colorId: _colorId,
                  onPick: (colorId) => _change(() => _colorId = colorId),
                ),
                const SizedBox(height: 32),
                CaregiverButton(
                  key: const Key('choice-save'),
                  icon: Icons.check_rounded,
                  label: isNew ? messages.formAdd : messages.formSave,
                  filled: true,
                  onPressed: _save,
                ),
                const SizedBox(height: 12),
                CaregiverButton(
                  key: const Key('choice-cancel'),
                  icon: Icons.close_rounded,
                  label: messages.cancel,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The choice as it will be, with [picture].
  Widget _preview(ChoicePicture? picture) => ChoicePreview(
    words: {
      for (final words in _words.inEach)
        if (words.typedLabel.isNotEmpty) words.language: words.words,
    },
    languages: _words.board.languages.shown,
    picture: picture,
    colorId: _colorId,
  );

  Widget _wordsSection(WordsDraft words) {
    final sound = widget.app.preferences.preferences.sound;
    return WordsSection(
      words: words,
      isOnly: _words.inEach.length == 1,
      suggestion: _words.suggestionFor(words),
      speech: _speech,
      sound: sound,
      recording: _recorder == null && words.recording == null
          ? null
          : RecordingSection(
              words: words,
              recorder: _recorder,
              explainsPrivacy: words == _words.inEach.first,
              speech: _speech,
              sound: sound,
              onRecord: () => _record(words),
              onRemove: () => _removeRecording(words),
            ),
      onChanged: () => _change(_words.noticeWords),
    );
  }
}
