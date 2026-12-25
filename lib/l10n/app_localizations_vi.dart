// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get boardIdle => 'Chọn điều muốn nói';

  @override
  String boardSays(String phrase) {
    return 'Nói: $phrase';
  }

  @override
  String boardSelected(String phrase) {
    return 'Đã chọn. $phrase';
  }

  @override
  String get settingsTitle => 'Cài đặt';

  @override
  String get settingsOpenHint => 'mở cài đặt';

  @override
  String get backToBoard => 'Trở lại bảng';

  @override
  String get highContrast => 'Tương phản cao';

  @override
  String get stateOn => 'Bật';

  @override
  String get stateOff => 'Tắt';

  @override
  String get systemHighContrastNote =>
      'Tương phản cao cũng bật khi thiết bị yêu cầu tăng độ tương phản.';

  @override
  String get choicesTitle => 'Lựa chọn';

  @override
  String get settingsChoicesBody =>
      'Thêm lựa chọn, đổi chữ, hình và thứ tự, hoặc ẩn lựa chọn khỏi bảng.';

  @override
  String get editChoices => 'Sửa lựa chọn';

  @override
  String get backupTitle => 'Sao lưu';

  @override
  String get backupBody =>
      'Lưu các bảng và cài đặt vào một tập tin để giữ, hoặc thay bằng những gì có trong một tập tin sao lưu của CareBridge. Bản sao lưu đám mây của thiết bị không bao giờ có các bảng, nên hãy lưu một tập tin mới sau khi thay đổi nhiều.';

  @override
  String get backupExport => 'Tạo bản sao lưu';

  @override
  String get backupImport => 'Khôi phục từ bản sao lưu';

  @override
  String get backupExported => 'Đã lưu bản sao lưu. Cài đặt không thay đổi.';

  @override
  String get backupExportCancelled => 'Đã hủy. Không có tập tin nào được lưu.';

  @override
  String get backupExportFailed =>
      'Không lưu được bản sao lưu ở đó. Hãy thử chỗ khác. Cài đặt không thay đổi.';

  @override
  String get backupImported =>
      'Đã khôi phục từ bản sao lưu. Cài đặt và lựa chọn đã được thay.';

  @override
  String get backupImportCancelled => 'Đã hủy. Không có gì thay đổi.';

  @override
  String get backupImportUnreadable =>
      'Không mở được tập tin đó. Không có gì thay đổi.';

  @override
  String get backupImportFailed =>
      'Không lưu được nội dung bản sao lưu vào thiết bị này. Không có gì thay đổi. Hãy thử lại.';

  @override
  String get backupTooLarge =>
      'Tập tin đó lớn quá, không phải là bản sao lưu của CareBridge. Không có gì thay đổi.';

  @override
  String get backupNewerVersion =>
      'Bản sao lưu đó là của phiên bản CareBridge mới hơn. Hãy cập nhật CareBridge rồi thử lại. Không có gì thay đổi.';

  @override
  String get backupDamaged =>
      'Bản sao lưu đó bị hỏng hoặc có cài đặt mà CareBridge không hỗ trợ. Không có gì thay đổi.';

  @override
  String get backupNotBackup =>
      'Tập tin đó không phải là bản sao lưu của CareBridge. Không có gì thay đổi.';

  @override
  String get importTitle => 'Thay các cài đặt hiện tại?';

  @override
  String get importBody =>
      'Các cài đặt trong CareBridge sẽ được thay bằng cài đặt trong bản sao lưu này.';

  @override
  String importHighContrast(String now, String after) {
    return 'Tương phản cao: hiện tại $now, sau khi khôi phục $after.';
  }

  @override
  String importChoicesAfter(String choices) {
    return 'Lựa chọn sau khi khôi phục: $choices.';
  }

  @override
  String importChoicesNow(String choices) {
    return 'Thay cho các lựa chọn đang có trên bảng: $choices.';
  }

  @override
  String get importNoChoices =>
      'Bản sao lưu cũ này không có lựa chọn, nên các lựa chọn trên bảng giữ nguyên.';

  @override
  String importHidden(int count) {
    return '($count đang ẩn)';
  }

  @override
  String get importCancel => 'Giữ như hiện tại';

  @override
  String get importConfirm => 'Dùng bản sao lưu';

  @override
  String get editSaved => 'Đã lưu. Bảng đã đổi theo.';

  @override
  String get editSaveFailed =>
      'Không lưu được thay đổi này. Mọi thứ vẫn như cũ. Hãy thử lại.';

  @override
  String get editNoneVisible =>
      'Trên bảng phải còn ít nhất một lựa chọn. Mọi thứ vẫn như cũ.';

  @override
  String editTooMany(int count) {
    return 'Trang này đã có số lựa chọn tối đa ($count). Mọi thứ vẫn như cũ.';
  }

  @override
  String get editUnknownChoice =>
      'Lựa chọn đó không còn trên bảng. Mọi thứ vẫn như cũ.';

  @override
  String get editNotAllowed =>
      'Không thể thay đổi như vậy. Mọi thứ vẫn như cũ.';

  @override
  String get restoreTitle => 'Khôi phục sáu lựa chọn ban đầu?';

  @override
  String restoreBody(int added) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: '$added lựa chọn đã thêm và các thay đổi',
      zero: 'Các thay đổi',
    );
    return 'Sáu lựa chọn ban đầu trở lại với chữ, hình và thứ tự như lúc đầu. $_temp0 sẽ bị xóa, kể cả trong nhóm, câu trả lời nhanh và yêu thích. Có thể hoàn tác.';
  }

  @override
  String get restoreCancel => 'Giữ các lựa chọn hiện tại';

  @override
  String get restoreConfirm => 'Khôi phục';

  @override
  String get choicesIntro =>
      'Bấm vào một lựa chọn để đổi chữ, hình hoặc vị trí, hay để ẩn hoặc hiện.';

  @override
  String get choicesLoadProblem =>
      'Không đọc được các bảng đã lưu, nên đang hiện các lựa chọn ban đầu. Nếu có bản sao lưu, có thể lấy lại các bảng từ đó trong phần Sao lưu của cài đặt.';

  @override
  String get choicesAdd => 'Thêm lựa chọn';

  @override
  String choicesFull(int count) {
    return 'Trang này chứa tối đa $count lựa chọn, kể cả lựa chọn đang ẩn. Hãy chuyển hoặc xóa bớt một lựa chọn để có chỗ.';
  }

  @override
  String get choicesRestoreOriginal => 'Khôi phục sáu lựa chọn ban đầu';

  @override
  String choiceRow(
    String label,
    String phrase,
    String state,
    int position,
    int count,
  ) {
    return '$label. Nói: $phrase $state. Vị trí $position trong $count.';
  }

  @override
  String get choiceRowHint => 'sửa lựa chọn này';

  @override
  String get choiceShown => 'Đang hiện trên bảng';

  @override
  String get choiceHidden => 'Đang ẩn khỏi bảng';

  @override
  String get choiceHiddenBadge => 'Đang ẩn';

  @override
  String get choiceTitle => 'Lựa chọn';

  @override
  String get choiceMissing => 'Lựa chọn này không còn trên bảng.';

  @override
  String choicePlace(int position, int count, String state) {
    return 'Vị trí $position trong $count. $state.';
  }

  @override
  String editSavedAs(String state) {
    return 'Đã lưu. $state';
  }

  @override
  String choiceSays(String phrase) {
    return 'Nói: $phrase';
  }

  @override
  String get choiceEdit => 'Đổi chữ hoặc hình';

  @override
  String get choiceMoveEarlier => 'Chuyển lên trước';

  @override
  String get choiceMoveLater => 'Chuyển ra sau';

  @override
  String get choiceHide => 'Ẩn khỏi bảng';

  @override
  String get choiceShow => 'Hiện trên bảng';

  @override
  String get formNewTitle => 'Lựa chọn mới';

  @override
  String get formEditTitle => 'Sửa lựa chọn';

  @override
  String get formLabel => 'Chữ trên nút';

  @override
  String get formPhrase => 'Câu CareBridge nói';

  @override
  String get formPhraseHelp => 'Đọc đúng như đã viết.';

  @override
  String get formPicture => 'Hình';

  @override
  String get formColor => 'Màu';

  @override
  String get formPreviewEmpty => 'Chọn hình ở dưới';

  @override
  String get formAdd => 'Thêm vào bảng';

  @override
  String get formSave => 'Lưu thay đổi';

  @override
  String get cancel => 'Hủy';

  @override
  String get formBlankLabel => 'Hãy nhập chữ cho nút.';

  @override
  String get formBlankPhrase => 'Hãy nhập câu CareBridge sẽ nói.';

  @override
  String formTooLong(int count) {
    return 'Dùng tối đa $count ký tự.';
  }

  @override
  String get formInvalidText => 'Chỉ dùng chữ, số và dấu câu.';

  @override
  String get formNoPicture => 'Hãy chọn hình, hoặc “Không có hình”.';

  @override
  String get formAttention =>
      'Có vài chỗ cần xem lại. Hãy xem các dòng nhắc ở trên.';

  @override
  String get formStillSaving => 'Một thay đổi khác đang được lưu. Hãy thử lại.';

  @override
  String get discardTitle => 'Thoát mà không lưu?';

  @override
  String get discardBody => 'Các thay đổi trên trang này sẽ mất.';

  @override
  String get discardCancel => 'Sửa tiếp';

  @override
  String get discardConfirm => 'Thoát, không lưu';

  @override
  String get backupExportTooLarge =>
      'Hình chụp và bản ghi âm quá lớn cho một bản sao lưu. Hãy bớt lại rồi thử lần nữa. Cài đặt không thay đổi.';

  @override
  String backupLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count hình chụp hoặc bản ghi âm không còn trên thiết bị này, nên không có trong bản sao lưu.',
    );
    return '$_temp0';
  }

  @override
  String importBoardsAfter(String boards) {
    return 'Các bảng sau khi khôi phục: $boards.';
  }

  @override
  String importBoardsNow(String boards) {
    return 'Thay cho các bảng đang có: $boards.';
  }

  @override
  String importBoard(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lựa chọn',
    );
    return '$name ($_temp0)';
  }

  @override
  String importMedia(int photos, int recordings) {
    return 'Hình chụp: $photos. Bản ghi âm: $recordings.';
  }

  @override
  String get editUndo => 'Hoàn tác';

  @override
  String get editRedo => 'Làm lại';

  @override
  String get editUndone => 'Đã hoàn tác thay đổi vừa rồi.';

  @override
  String get editRedone => 'Đã làm lại thay đổi đó.';

  @override
  String get editRestored => 'Đã trở về phiên bản trước. Vẫn có thể hoàn tác.';

  @override
  String get editStartedOver =>
      'Bảng đã trở về các lựa chọn ban đầu. Vẫn có thể hoàn tác.';

  @override
  String get previewHear => 'Nghe thử';

  @override
  String get previewStop => 'Ngưng';

  @override
  String previewNoVoice(String language) {
    return 'Thiết bị này chưa có giọng đọc $language. Có thể thêm giọng đọc trong phần cài đặt của thiết bị.';
  }

  @override
  String get previewFailed => 'Thiết bị không đọc được. Hãy thử lại.';

  @override
  String get languageEnglish => 'tiếng Anh';

  @override
  String get languageVietnamese => 'tiếng Việt';

  @override
  String get boardOpensMore => 'Mở thêm lựa chọn.';

  @override
  String get boardBack => 'Trở lại';

  @override
  String get boardFavorites => 'Yêu thích';

  @override
  String get boardRecent => 'Gần đây';

  @override
  String get boardClear => 'Bỏ chọn';

  @override
  String get boardPrevious => 'Trước';

  @override
  String get boardNext => 'Tiếp';

  @override
  String boardPart(int number, int count) {
    return 'Trang $number trên $count';
  }

  @override
  String get boardStop => 'Ngưng đọc';

  @override
  String get boardNothingHere => 'Chưa có gì ở đây';

  @override
  String get boardNoFavorites => 'Chưa có lựa chọn yêu thích';

  @override
  String get boardNoRecent => 'Chưa chọn gì';

  @override
  String get previewTry => 'Dùng thử bảng';

  @override
  String get previewTitle =>
      'Đang dùng thử bảng. Những gì chọn ở đây không được lưu lại.';

  @override
  String get previewClose => 'Trở lại cài đặt';

  @override
  String get previewPicture => 'Hình bảng trên thiết bị này';

  @override
  String get touchTry => 'Thử ở đây';

  @override
  String get touchTryHelp =>
      'Lựa chọn này làm theo cài đặt ở trên. Bấm thử thì không có tiếng và không lưu lại gì.';

  @override
  String touchTried(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã chọn $count lần',
      zero: 'Chưa chọn lần nào',
    );
    return '$_temp0';
  }

  @override
  String get boardListTitle => 'Các bảng';

  @override
  String boardListValue(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bảng',
    );
    return 'Đang dùng: $name. Có $_temp0.';
  }

  @override
  String get boardListIntro =>
      'Mỗi bảng là một bộ lựa chọn đầy đủ, có ngôn ngữ và cách xếp riêng. Có thể giữ nhiều bảng, ví dụ một bảng ở nhà và một bảng ở trường. Mỗi lúc chỉ dùng một bảng, và chỉ đổi bảng ở đây.';

  @override
  String boardChoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lựa chọn',
      zero: 'Chưa có lựa chọn',
    );
    return '$_temp0';
  }

  @override
  String get boardInUse => 'Đang dùng';

  @override
  String get boardAdd => 'Thêm bảng';

  @override
  String boardLimit(int count) {
    return 'CareBridge giữ tối đa $count bảng. Muốn thêm thì xóa bớt một bảng.';
  }

  @override
  String boardAdded(String name) {
    return 'Đã thêm “$name”. Hiện vẫn đang dùng bảng cũ.';
  }

  @override
  String boardDeleted(String name) {
    return 'Đã xóa “$name”.';
  }

  @override
  String get boardTitle => 'Bảng';

  @override
  String get boardUse => 'Dùng bảng này';

  @override
  String get boardNotUsable =>
      'Chưa dùng được bảng này vì trang chính chưa có gì để chọn. Hãy thêm hoặc hiện một lựa chọn ở đó trước.';

  @override
  String boardNowInUse(String name) {
    return 'Giờ đang dùng “$name”.';
  }

  @override
  String get boardRename => 'Đổi tên';

  @override
  String get boardCopy => 'Chép thành bảng mới';

  @override
  String boardCopyName(String name) {
    return '$name (bản sao)';
  }

  @override
  String get boardDelete => 'Xóa bảng này';

  @override
  String get boardDeleteInUse =>
      'Không xóa được bảng đang dùng. Hãy dùng một bảng khác trước.';

  @override
  String get boardDeleteTitle => 'Xóa bảng này?';

  @override
  String boardDeleteBody(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' cùng $count lựa chọn trong bảng',
      zero: '. Bảng này chưa có lựa chọn nào',
    );
    return 'Sẽ xóa “$name”$_temp0. Các bảng khác giữ nguyên. Vẫn có thể hoàn tác.';
  }

  @override
  String get boardDeleteCancel => 'Giữ bảng này';

  @override
  String get boardDeleteConfirm => 'Xóa bảng';

  @override
  String get boardGone => 'Bảng này không còn nữa.';

  @override
  String get boardSavedNotInUse =>
      'Đã lưu. Khi dùng bảng này sẽ thấy thay đổi.';

  @override
  String get boardNewTitle => 'Bảng mới';

  @override
  String get boardStartFrom => 'Bắt đầu từ';

  @override
  String get boardNewNote =>
      'Bảng mới có cùng ngôn ngữ với bảng đang dùng. Thêm bảng mới không đổi bảng đang dùng.';

  @override
  String get boardStartOriginal => 'Lựa chọn ban đầu';

  @override
  String get boardStartOriginalHelp =>
      'Sáu lựa chọn có sẵn khi mới dùng CareBridge.';

  @override
  String get boardStartEveryday => 'Hằng ngày';

  @override
  String get boardStartEverydayHelp =>
      'Câu trả lời nhanh, những từ hay dùng, và các nhóm như đồ ăn, vui chơi, cảm xúc.';

  @override
  String get boardStartFour => 'Bốn lựa chọn lớn';

  @override
  String get boardStartFourHelp => 'Thêm nữa, Xong rồi, Giúp và Ngưng lại.';

  @override
  String get boardStartYesNo => 'Có và không';

  @override
  String get boardStartYesNoHelp =>
      'Hai lựa chọn, lớn hết mức màn hình cho phép.';

  @override
  String get boardStartEmpty => 'Bảng trống';

  @override
  String get boardStartEmptyHelp =>
      'Chưa có lựa chọn nào. Hãy thêm lựa chọn trước khi dùng.';

  @override
  String get boardAddThis => 'Thêm bảng này';

  @override
  String get boardName => 'Tên bảng';

  @override
  String get boardNameHelp => 'Chỉ hiện trong cài đặt, không hiện trên bảng.';

  @override
  String get boardNameBlank => 'Hãy nhập tên cho bảng.';

  @override
  String boardRenamed(String name) {
    return 'Giờ bảng này tên là “$name”.';
  }

  @override
  String get layoutTitle => 'Cách xếp bảng';

  @override
  String layoutOf(String name) {
    return 'Bảng: $name';
  }

  @override
  String get layoutPageTitle => 'Số lựa chọn trên một trang';

  @override
  String get layoutPageHelp =>
      '“Tất cả cùng lúc” hiện hết các lựa chọn, lớn hết mức có thể. Khi chọn một con số, mỗi lựa chọn giữ nguyên chỗ khi thêm lựa chọn khác ở phía sau. Cách nào thì lựa chọn không đủ chỗ cũng nằm ở các trang sau.';

  @override
  String get layoutAllAtOnce => 'Tất cả cùng lúc';

  @override
  String layoutOnOnePage(int count) {
    return '$count trên một trang';
  }

  @override
  String get layoutKeepPlaces => 'Giữ nguyên chỗ';

  @override
  String get layoutKeepPlacesHelp =>
      'Lựa chọn bị ẩn để trống chỗ của nó, nên các lựa chọn khác không bị dời chỗ.';

  @override
  String get layoutButtonsTitle => 'Các nút trên bảng';

  @override
  String get layoutFavorites => 'Yêu thích';

  @override
  String get layoutFavoritesHelp =>
      'Mở trang có các lựa chọn được đánh dấu yêu thích.';

  @override
  String get layoutRecent => 'Gần đây';

  @override
  String get layoutRecentHelp =>
      'Mở trang có những lựa chọn vừa dùng. Danh sách này chỉ nằm trên thiết bị này, và bị xóa khi tắt nút này.';

  @override
  String get layoutClear => 'Bỏ chọn';

  @override
  String get layoutClearHelp =>
      'Bỏ điều vừa chọn, nên không còn lựa chọn nào được đánh dấu và không đọc nữa.';

  @override
  String get resetSectionTitle => 'Bảo vệ và bắt đầu lại';

  @override
  String get resetSectionHelp =>
      'Trở về các bảng trước đó, hỏi mã trước khi mở cài đặt, hoặc bắt đầu lại.';

  @override
  String get versionListTitle => 'Các phiên bản trước';

  @override
  String versionIntro(int count) {
    return 'Mỗi lần mở cài đặt và sửa bảng, CareBridge giữ lại các bảng như trước khi sửa. Trước khi khôi phục từ bản sao lưu, trở về phiên bản trước hoặc bắt đầu lại cũng vậy. $count phiên bản mới nhất được giữ.';
  }

  @override
  String get versionReading => 'Đang đọc các phiên bản trước.';

  @override
  String get versionNone => 'Chưa có phiên bản trước nào.';

  @override
  String get versionReadFailed =>
      'Không đọc được các phiên bản trước. Các bảng hiện tại không bị ảnh hưởng.';

  @override
  String get versionTryAgain => 'Thử lại';

  @override
  String versionTime(String date, String time) {
    return '$time, $date';
  }

  @override
  String get versionReasonChanges => 'Trước khi thay đổi trong cài đặt';

  @override
  String get versionReasonImport => 'Trước khi khôi phục từ bản sao lưu';

  @override
  String get versionReasonRestore => 'Trước khi trở về một phiên bản trước';

  @override
  String get versionReasonReset => 'Trước khi bắt đầu lại';

  @override
  String get versionTitle => 'Phiên bản trước';

  @override
  String get versionComesBack => 'Sẽ trở lại';

  @override
  String get versionReplaces => 'Sẽ bị thay';

  @override
  String get versionOnlyBoards =>
      'Chỉ các bảng trở lại. Mọi cài đặt khác giữ nguyên như bây giờ.';

  @override
  String get versionSame =>
      'Các bảng hiện tại giống hệt phiên bản này, nên không có gì để trở về.';

  @override
  String get versionBringBack => 'Trở về phiên bản này';

  @override
  String get versionConfirmTitle => 'Trở về phiên bản này?';

  @override
  String get versionConfirmBody =>
      'Phiên bản này thay các bảng hiện tại. Các bảng hiện tại được giữ làm một phiên bản trước, và vẫn có thể hoàn tác.';

  @override
  String get resetCancel => 'Giữ nguyên';

  @override
  String get versionConfirm => 'Thay các bảng';

  @override
  String get resetTitle => 'Bắt đầu lại';

  @override
  String get resetIntro =>
      'Có ba cách bắt đầu lại. Mỗi cách chỉ đổi đúng những gì được ghi, và đều hỏi trước.';

  @override
  String get resetBoardsTitle => 'Các bảng';

  @override
  String get resetBoardsHelp =>
      'Thay tất cả các bảng bằng bảng lúc mới dùng CareBridge: sáu lựa chọn ban đầu, bằng tiếng Anh. Mọi cài đặt khác giữ nguyên. Các bảng hiện tại được giữ làm một phiên bản trước.';

  @override
  String get resetBoards => 'Trở về các lựa chọn ban đầu';

  @override
  String get resetBoardsConfirmTitle => 'Trở về các lựa chọn ban đầu?';

  @override
  String resetBoardsConfirmBody(String boards) {
    return 'Các bảng này sẽ bị thay: $boards. Các bảng này được giữ làm một phiên bản trước, và vẫn có thể hoàn tác.';
  }

  @override
  String get resetBoardsConfirm => 'Thay các bảng';

  @override
  String get resetPreferencesTitle => 'Hiển thị, âm thanh và cách bấm';

  @override
  String get resetPreferencesHelp =>
      'Đưa độ tương phản, cỡ chữ và hình, âm thanh, giọng đọc và cách bấm về như ban đầu. Các bảng, ngôn ngữ cài đặt và mã giữ nguyên.';

  @override
  String get resetPreferences => 'Dùng cài đặt ban đầu';

  @override
  String get resetPreferencesConfirmTitle => 'Dùng cài đặt ban đầu?';

  @override
  String get resetPreferencesConfirmBody =>
      'Mọi thứ đã chỉnh về hiển thị, âm thanh và cách bấm sẽ về như ban đầu. Có thể hoàn tác khi trang này còn mở.';

  @override
  String get resetPreferencesDone =>
      'Hiển thị, âm thanh và cách bấm đã về như ban đầu.';

  @override
  String get resetPreferencesUndone =>
      'Hiển thị, âm thanh và cách bấm đã trở lại như trước.';

  @override
  String get resetEverythingTitle => 'Tất cả trong CareBridge';

  @override
  String get resetEverythingHelp =>
      'Xóa mọi bảng, phiên bản trước, hình chụp, bản ghi âm, lựa chọn gần đây, cài đặt và mã. CareBridge sẽ như ngày đầu tiên. Không thể hoàn tác. Muốn giữ lại gì thì trước hết hãy tạo một bản sao lưu, trong phần Sao lưu của cài đặt. Các tập tin sao lưu không bị đụng tới.';

  @override
  String get resetEverything => 'Xóa hết';

  @override
  String get resetEverythingConfirmTitle => 'Xóa hết trong CareBridge?';

  @override
  String resetEverythingConfirmBody(String boards) {
    return 'Không thể hoàn tác. Sẽ mất hẳn: $boards, mọi phiên bản trước, hình chụp, bản ghi âm, lựa chọn gần đây, tất cả cài đặt và mã.';
  }

  @override
  String get resetEverythingCancel => 'Giữ lại tất cả';

  @override
  String get resetEverythingFailed =>
      'Chưa xóa được hết. Vẫn còn dữ liệu trên thiết bị này. Hãy thử lại.';

  @override
  String get codeTitle => 'Bảo vệ cài đặt';

  @override
  String get codeOn => 'Đang bật. Phải nhập mã.';

  @override
  String get codeOff => 'Đang tắt. Không hỏi mã.';

  @override
  String codeIntro(int seconds) {
    return 'Có thể đặt mã bốn số để cài đặt không bị mở nhầm. Mã này không cấm được ai: ai cũng có thể bỏ mã bằng cách giữ một nút trong $seconds giây.';
  }

  @override
  String get codeKept =>
      'CareBridge giữ mã trên thiết bị này. Mã không bao giờ nằm trong bản sao lưu.';

  @override
  String codeIfForgotten(String forgotten, int seconds) {
    return 'Nếu quên mã, bấm “$forgotten” ở trang hỏi mã, rồi giữ nút ở đó trong $seconds giây. Chỉ có mã bị bỏ.';
  }

  @override
  String get codeTurnOn => 'Đặt mã';

  @override
  String get codeChange => 'Đổi mã';

  @override
  String get codeTurnOff => 'Bỏ mã';

  @override
  String get codeTurnOffTitle => 'Bỏ mã?';

  @override
  String get codeTurnOffBody =>
      'Cài đặt sẽ mở mà không hỏi mã. Lúc nào cũng có thể đặt mã mới.';

  @override
  String get codeTurnOffCancel => 'Giữ mã';

  @override
  String get codeTurnedOn => 'Đã đặt mã. Lần sau mở cài đặt sẽ hỏi mã.';

  @override
  String get codeChanged => 'Đã đổi mã.';

  @override
  String get codeTurnedOff => 'Đã bỏ mã. Cài đặt mở mà không hỏi mã.';

  @override
  String get codeSaveFailed =>
      'Không lưu được mã. Mọi thứ vẫn như cũ. Hãy thử lại.';

  @override
  String get codeRemoveFailed =>
      'Không bỏ được mã. Vẫn còn hỏi mã. Hãy thử lại.';

  @override
  String get codeNew => 'Nhập mã mới gồm bốn số.';

  @override
  String get codeRepeat => 'Nhập lại mã đó một lần nữa.';

  @override
  String get codeDifferent =>
      'Hai lần nhập khác nhau. Hãy nhập mã mới gồm bốn số.';

  @override
  String get codeEnter => 'Nhập mã để mở cài đặt.';

  @override
  String get codeWrong => 'Mã chưa đúng. Hãy nhập lại.';

  @override
  String codeDigits(int entered, int total) {
    return 'Đã nhập $entered trong $total số';
  }

  @override
  String get codeDeleteDigit => 'Xóa số cuối';

  @override
  String get codeForgotten => 'Quên mã?';

  @override
  String codeForgottenBody(int seconds) {
    return 'Giữ nút bên dưới trong $seconds giây. Mã sẽ được bỏ và cài đặt mở ra. Không có gì khác thay đổi.';
  }

  @override
  String get codeHold => 'Bấm giữ để bỏ mã';

  @override
  String codeHoldLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Giữ tiếp. Còn $seconds giây.',
    );
    return '$_temp0';
  }

  @override
  String get settingsLook => 'Hiển thị, âm thanh và cách bấm';

  @override
  String settingsValue(String name, String value) {
    return '$name: $value';
  }

  @override
  String get settingsStandard => 'Bình thường';

  @override
  String get settingsInLanguage => 'Hiện cài đặt bằng tiếng Việt';

  @override
  String get lookTitle => 'Hiển thị';

  @override
  String get lookPreview => 'Với các cài đặt ở dưới, bảng trông như vầy.';

  @override
  String get lookWordSize => 'Cỡ chữ';

  @override
  String get lookWordSizeHelp =>
      'Cỡ chữ của thiết bị cũng được tính vào. Chữ chỉ nhỏ lại khi không đủ chỗ.';

  @override
  String get lookPictureSize => 'Cỡ hình';

  @override
  String get lookSizeSmall => 'Nhỏ';

  @override
  String get lookSizeStandard => 'Vừa';

  @override
  String get lookSizeLarge => 'Lớn';

  @override
  String get lookSizeLargest => 'Lớn nhất';

  @override
  String get lookContent => 'Mỗi lựa chọn hiện gì';

  @override
  String get lookContentHelp =>
      'Lựa chọn không có hình thì luôn hiện chữ. Trình đọc màn hình luôn đọc chữ.';

  @override
  String get lookContentBoth => 'Hình và chữ';

  @override
  String get lookContentPictures => 'Chỉ có hình';

  @override
  String get lookContentWords => 'Chỉ có chữ';

  @override
  String get lookColors => 'Màu của lựa chọn';

  @override
  String get lookColorsHelp => 'Mỗi lựa chọn có màu nền riêng.';

  @override
  String get lookDark => 'Nền tối';

  @override
  String get lookDarkHelp => 'Phần xung quanh các lựa chọn có màu tối.';

  @override
  String get lookMessage => 'Hiện điều vừa chọn';

  @override
  String get lookMessageHelp =>
      'Một chỗ trên bảng lặp lại hình và câu nói vừa chọn. Dù bật hay tắt, lựa chọn đó vẫn được đánh dấu.';

  @override
  String get lookMotion => 'Bớt chuyển động';

  @override
  String get lookMotionHelp =>
      'Mọi thay đổi hiện ra ngay, không chuyển động. Cũng dùng khi thiết bị yêu cầu bớt chuyển động.';

  @override
  String get touchTitle => 'Bấm và giữ';

  @override
  String get touchHold => 'Giữ để chọn';

  @override
  String get touchHoldHelp =>
      'Cách này có ích khi tay hay quẹt trúng hoặc tựa vào màn hình một chút. Chạm ngắn hơn thời gian giữ thì không chọn gì. Nút cài đặt cần giữ thêm một giây so với khi chọn. Chỉ khi chạm bằng tay mới phải giữ: trình đọc màn hình, bàn phím hoặc công tắc hỗ trợ vẫn chọn ngay.';

  @override
  String get touchHoldNone => 'Chọn ngay';

  @override
  String get touchHoldNoneHelp => 'Mức thường dùng. Chỉ cần bấm là chọn.';

  @override
  String get touchHoldShort => 'Giữ 0,3 giây';

  @override
  String get touchHoldMedium => 'Giữ 0,6 giây';

  @override
  String get touchHoldLong => 'Giữ 1 giây';

  @override
  String get touchHoldLongest => 'Giữ 2 giây';

  @override
  String get touchRepeat => 'Bấm lại cùng một lựa chọn';

  @override
  String get touchRepeatHelp =>
      'Có thể đặt để khi lỡ bấm lại lựa chọn vừa chọn thì chỉ tính một lần. Lựa chọn khác luôn dùng được ngay. Lần bấm không tính thì không có thông báo gì.';

  @override
  String get touchRepeatNone => 'Lần nào cũng tính';

  @override
  String get touchRepeatStandard => 'Sau 0,6 giây mới tính';

  @override
  String get touchRepeatStandardHelp =>
      'Mức thường dùng. Lỡ bấm hai lần liền chỉ tính một lần.';

  @override
  String get touchRepeatOne => 'Sau 1 giây mới tính';

  @override
  String get touchRepeatTwo => 'Sau 2 giây mới tính';

  @override
  String get touchRepeatFive => 'Sau 5 giây mới tính';

  @override
  String get soundTitle => 'Âm thanh và rung';

  @override
  String get soundSpeaks => 'Đọc câu nói ra tiếng';

  @override
  String get soundSpeaksHelp => 'Dù bật hay tắt, bảng vẫn hiện điều vừa chọn.';

  @override
  String get soundVolume => 'Âm lượng';

  @override
  String get soundVolumeHelp =>
      'Mức “Lớn nhất” lớn bằng âm lượng đang đặt trên thiết bị. Nếu âm lượng của thiết bị đã vặn xuống hết thì không nghe gì hết.';

  @override
  String soundSilentApple(String speaks) {
    return 'Câu nói vẫn phát ra tiếng khi thiết bị đang để im lặng. Muốn bảng không ra tiếng thì tắt “$speaks”.';
  }

  @override
  String get soundVolumeQuiet => 'Nhỏ';

  @override
  String get soundVolumeMedium => 'Vừa';

  @override
  String get soundVolumeFull => 'Lớn nhất';

  @override
  String get soundPace => 'Tốc độ đọc';

  @override
  String get soundPaceHelp => 'Bản ghi âm luôn phát đúng tốc độ lúc ghi.';

  @override
  String get soundPaceSlower => 'Chậm hơn';

  @override
  String get soundPaceStandard => 'Vừa';

  @override
  String get soundPaceFaster => 'Nhanh hơn';

  @override
  String get soundTry => 'Nghe ra sao';

  @override
  String soundTryHelp(String phrase) {
    return 'Đọc lựa chọn đầu tiên trên bảng: “$phrase”';
  }

  @override
  String get soundVibrates => 'Rung';

  @override
  String get soundVibratesHelp =>
      'Rung nhẹ một cái khi chọn, nếu thiết bị rung được và cài đặt của thiết bị cho phép.';

  @override
  String get languageTitle => 'Ngôn ngữ và giọng đọc';

  @override
  String get languageSettings => 'Ngôn ngữ trong cài đặt';

  @override
  String get languageSettingsHelp =>
      'Chỉ dùng cho các trang cài đặt. Bảng có ngôn ngữ riêng.';

  @override
  String get languageDevice => 'Theo thiết bị';

  @override
  String get languageShown => 'Chữ hiện trên bảng';

  @override
  String languageShownOn(String board) {
    return 'Chữ hiện trên bảng “$board”';
  }

  @override
  String get languageShownHelp =>
      'Nếu chọn hai thứ tiếng, tiếng đứng trước sẽ lớn hơn.';

  @override
  String get languageSaid => 'Đọc thành tiếng';

  @override
  String languageSaidOn(String board) {
    return 'Đọc thành tiếng trên bảng “$board”';
  }

  @override
  String get languageSaidHelp =>
      'Nếu chọn hai thứ tiếng, câu nói được đọc bằng tiếng đứng trước rồi tới tiếng kia.';

  @override
  String get languageOnlyEnglish => 'Tiếng Anh';

  @override
  String get languageOnlyVietnamese => 'Tiếng Việt';

  @override
  String get languageEnglishFirst => 'Tiếng Anh trước, tiếng Việt sau';

  @override
  String get languageVietnameseFirst => 'Tiếng Việt trước, tiếng Anh sau';

  @override
  String get languageMissing => 'Lựa chọn còn thiếu chữ';

  @override
  String get languageMissingHelp =>
      'Lựa chọn nào chưa có chữ bằng một thứ tiếng ở trên thì được hiện và đọc bằng tiếng đang có.';

  @override
  String get languageKnown =>
      'CareBridge có thể thêm chữ có sẵn. Những chữ đang có không thay đổi.';

  @override
  String languageAddKnown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Thêm chữ cho $count lựa chọn',
    );
    return '$_temp0';
  }

  @override
  String languageNotTranslated(int count, String editChoices) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lựa chọn dùng chữ tự viết, CareBridge không dịch những chữ này. Có thể thêm chữ còn thiếu ở mục “$editChoices”.',
    );
    return '$_temp0';
  }

  @override
  String get languageSelf => 'Cách tự xưng trong câu tiếng Việt';

  @override
  String get languageSelfHelp =>
      'Tiếng Việt có nhiều cách xưng hô, tùy tuổi và tùy người nghe, nên CareBridge không tự chọn. Không xưng thì nói với người lớn có thể nghe trống không. Chỉ câu gợi ý đổi theo. Câu đã tự viết hoặc đã ghi âm thì giữ nguyên.';

  @override
  String get languageSelfNone => 'Không xưng';

  @override
  String get voiceSection => 'Giọng đọc';

  @override
  String voiceFor(String language) {
    return 'Giọng đọc $language';
  }

  @override
  String voiceHelp(String editChoices) {
    return 'Thiết bị không cho biết giọng đọc nói giọng vùng nào, nên hãy chọn rồi nghe thử. Cũng có thể dùng bản ghi âm giọng nói của người thân, thêm ở mục “$editChoices”.';
  }

  @override
  String get voiceUsual => 'Giọng đọc thường dùng của thiết bị';

  @override
  String get voiceReading => 'Đang tìm giọng đọc trên thiết bị này.';

  @override
  String get voiceFailed =>
      'Không đọc được danh sách giọng đọc trên thiết bị này. Hãy mở lại trang này để thử lần nữa.';

  @override
  String voiceNone(String language) {
    return 'Không tìm thấy giọng đọc $language trên thiết bị này.';
  }

  @override
  String voiceAddAndroid(String language) {
    return 'Muốn thêm, hãy mở cài đặt của thiết bị, tìm “chuyển văn bản”, mở phần chuyển văn bản thành giọng nói, rồi thêm dữ liệu giọng đọc $language. Xong thì quay lại đây. Tên các mục có thể hơi khác tùy thiết bị.';
  }

  @override
  String voiceAddApple(String language) {
    return 'Muốn thêm, hãy mở cài đặt của thiết bị, vào Trợ năng, rồi tìm phần giọng nói dùng để đọc nội dung. Tải một giọng đọc $language về, xong thì quay lại đây. Tên các mục có thể hơi khác tùy thiết bị.';
  }

  @override
  String get voiceGone =>
      'Hiện không có trên thiết bị này. Giọng đọc thường dùng của thiết bị được dùng thay.';

  @override
  String get voiceSample => 'Xin chào. Giọng đọc này nghe như vầy.';

  @override
  String choicesQuickFull(int count) {
    return 'Đã có $count câu trả lời nhanh, không thêm được nữa. Hãy chuyển hoặc xóa bớt một câu để có chỗ.';
  }

  @override
  String choicesBoardFull(int count) {
    return 'Cả bảng chứa tối đa $count lựa chọn. Hãy xóa bớt một lựa chọn để có chỗ.';
  }

  @override
  String get choicesAddReady => 'Thêm lựa chọn có sẵn';

  @override
  String choicesBoard(String name) {
    return 'Bảng: $name';
  }

  @override
  String get choicesNotInUse => 'Hiện đang dùng một bảng khác.';

  @override
  String choicesInFolder(String name) {
    return 'Các lựa chọn này mở ra khi chọn “$name” trên bảng.';
  }

  @override
  String get choicesEmpty => 'Ở đây chưa có lựa chọn nào.';

  @override
  String choicesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lựa chọn',
      zero: 'Chưa có',
    );
    return '$_temp0';
  }

  @override
  String choicesQuickHelp(int count) {
    return 'Tối đa $count lựa chọn, ví dụ “Có”, “Không”, “Ngưng lại” và “Giúp”, luôn ở cùng một chỗ trên mọi trang.';
  }

  @override
  String choiceRowSilent(String label, String state, int position, int count) {
    return '$label. $state. Vị trí $position trong $count.';
  }

  @override
  String choiceHiddenInside(String name) {
    return 'Không hiện trên bảng vì “$name” đang ẩn';
  }

  @override
  String choicePlaceIn(String place, int position, int count, String state) {
    return '$place, vị trí $position trong $count. $state.';
  }

  @override
  String get choiceInside => 'Lựa chọn bên trong';

  @override
  String get choiceMovePlace => 'Chuyển sang chỗ khác';

  @override
  String get choiceFavorite => 'Yêu thích';

  @override
  String get choiceDelete => 'Xóa';

  @override
  String choiceDeleteTitle(String name) {
    return 'Xóa lựa chọn “$name”?';
  }

  @override
  String choiceDeleteInside(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lựa chọn bên trong cũng bị xóa.',
    );
    return '$_temp0';
  }

  @override
  String get choiceDeleteBody =>
      'Nếu muốn để dành dùng sau, hãy ẩn khỏi bảng thay vì xóa. Có thể hoàn tác.';

  @override
  String get choiceDeleteCancel => 'Giữ lại';

  @override
  String choiceDeleted(String name) {
    return 'Đã xóa lựa chọn “$name”.';
  }

  @override
  String get choiceOnlyShown =>
      'Đây là lựa chọn duy nhất đang hiện ở trang chính, nên phải ở lại đó.';

  @override
  String folderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nhóm có $count lựa chọn',
      zero: 'Nhóm trống',
    );
    return '$_temp0';
  }

  @override
  String get folderMissing => 'Nhóm này không còn trên bảng.';

  @override
  String get folderOpens => 'Nhóm: mở ra thêm lựa chọn';

  @override
  String get folderHelp => 'Bấm vào thì mở ra một trang có thêm lựa chọn.';

  @override
  String get folderNotEmpty =>
      'Muốn tắt, trước hết hãy chuyển hoặc xóa các lựa chọn bên trong.';

  @override
  String get folderSpeaks => 'Khi mở cũng đọc câu nói';

  @override
  String folderSpeaksHelp(String phrase) {
    return 'Khi mở ra, CareBridge cũng nói: $phrase';
  }

  @override
  String get folderSilent => 'Không nói gì khi mở ra.';

  @override
  String get favoritesTitle => 'Yêu thích';

  @override
  String get favoritesIntro =>
      'Trang yêu thích hiện các lựa chọn này chung với nhau, theo thứ tự này. Trên bảng, lựa chọn nào vẫn ở chỗ nấy.';

  @override
  String get favoritePageOff =>
      'Trang yêu thích đang tắt. Có thể bật ở phần Cách xếp bảng trong cài đặt.';

  @override
  String get favoritesEmpty =>
      'Chưa có lựa chọn yêu thích nào. Muốn thêm, hãy mở một lựa chọn rồi bật “Yêu thích”.';

  @override
  String get favoriteHelp =>
      'Cũng hiện ở trang yêu thích, trừ khi lựa chọn này là một nhóm.';

  @override
  String favoriteFull(int count) {
    return 'Đã có $count lựa chọn yêu thích, không thêm được nữa.';
  }

  @override
  String get favoriteEarlier => 'Lên trước';

  @override
  String get favoriteLater => 'Ra sau';

  @override
  String favoriteMoveEarlier(String name) {
    return 'Chuyển “$name” lên trước';
  }

  @override
  String favoriteMoveLater(String name) {
    return 'Chuyển “$name” ra sau';
  }

  @override
  String favoriteMoved(String name, int position, int count) {
    return '“$name” giờ ở vị trí $position trong $count.';
  }

  @override
  String get placeHome => 'Trang chính';

  @override
  String get placeQuickAnswers => 'Câu trả lời nhanh';

  @override
  String get placeOnFirst => 'Ở trang chính';

  @override
  String get placeInQuick => 'Trong câu trả lời nhanh';

  @override
  String placeInFolder(String name) {
    return 'Trong “$name”';
  }

  @override
  String placeIntro(String name) {
    return 'Chọn chỗ cho “$name”. Lựa chọn này sẽ nằm ở cuối chỗ đó, và có thể hoàn tác.';
  }

  @override
  String get placeHint => 'chuyển tới đây';

  @override
  String placeMoved(String where) {
    return 'Đã chuyển. $where.';
  }

  @override
  String get placeHere => 'Đang ở đây';

  @override
  String placeFull(int count) {
    return 'Đã đầy: chứa tối đa $count lựa chọn.';
  }

  @override
  String get placeInsideItself => 'Nhóm không thể nằm trong chính nó.';

  @override
  String placeTooDeep(int count) {
    return 'Chỉ có thể có tối đa $count nhóm lồng trong nhau.';
  }

  @override
  String get placeNoFolders => 'Câu trả lời nhanh không thể mở thêm lựa chọn.';

  @override
  String get readyTitle => 'Lựa chọn có sẵn';

  @override
  String readyIntro(String place) {
    return 'Thêm vào: $place. Đánh dấu các lựa chọn muốn thêm, rồi thêm tất cả cùng lúc.';
  }

  @override
  String get readyTopics => 'Chủ đề';

  @override
  String get readyBackToTopics => 'Trở lại các chủ đề';

  @override
  String get readyMarked => 'Đã đánh dấu';

  @override
  String get readyNotMarked => 'Chưa đánh dấu';

  @override
  String get readyMark => 'đánh dấu';

  @override
  String get readyUnmark => 'bỏ đánh dấu';

  @override
  String get readyAlreadyHere => 'Đã có trên bảng';

  @override
  String readyRoom(int count) {
    return 'Còn chỗ cho $count.';
  }

  @override
  String readyTooMany(int extra, int room) {
    return 'Dư $extra. Chỉ còn $room chỗ.';
  }

  @override
  String readyAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Thêm $count lựa chọn',
      zero: 'Thêm lựa chọn',
    );
    return '$_temp0';
  }

  @override
  String readyAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Đã thêm $count lựa chọn vào cuối.',
    );
    return '$_temp0';
  }

  @override
  String get readyLeaveTitle => 'Thoát mà không thêm?';

  @override
  String readyLeaveBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lựa chọn đã đánh dấu nhưng chưa được thêm.',
    );
    return '$_temp0';
  }

  @override
  String get readyLeaveCancel => 'Ở lại';

  @override
  String get readyLeaveConfirm => 'Thoát';

  @override
  String get readyAnswers => 'Trả lời và yêu cầu';

  @override
  String get readyNeeds => 'Nhu cầu hằng ngày';

  @override
  String get readyFood => 'Đồ ăn';

  @override
  String get readyDrinks => 'Đồ uống';

  @override
  String get readyActivities => 'Vui chơi';

  @override
  String get readyComfort => 'Dễ chịu';

  @override
  String get readyFeelings => 'Cảm xúc';

  @override
  String get readyPreferences => 'Ý thích';

  @override
  String get readyPeople => 'Người thân';

  @override
  String get backupImportedWithoutChoices =>
      'Đã khôi phục từ bản sao lưu. Tương phản cao giờ giống như trong bản sao lưu. Các lựa chọn giữ nguyên.';

  @override
  String get backupUndoImport => 'Hoàn tác lần khôi phục này';

  @override
  String get backupImportUndone =>
      'Đã hoàn tác lần khôi phục. Cài đặt và lựa chọn trở lại như trước đó.';

  @override
  String formUseSuggestion(String words) {
    return 'Dùng “$words”';
  }

  @override
  String get recordingStart => 'Ghi âm giọng nói quen thuộc';

  @override
  String get recordingAgain => 'Ghi âm lại';

  @override
  String get recordingHear => 'Nghe bản ghi âm';

  @override
  String get recordingRemove => 'Dùng giọng đọc của thiết bị';

  @override
  String get recordingNeedsPhrase =>
      'Trước hết hãy nhập câu CareBridge nói, rồi mới ghi âm được.';

  @override
  String get recordingAbout =>
      'Người thân có thể nói câu này, thay cho giọng đọc của thiết bị.';

  @override
  String get recordingPrivate =>
      'Bản ghi âm chỉ nằm trên thiết bị này, và trong bản sao lưu nếu có lưu.';

  @override
  String get recordingOpening => 'Đang mở micrô.';

  @override
  String get recordingNow => 'Đang ghi âm. Hãy nói câu này.';

  @override
  String get recordingKeeping => 'Đang lưu tạm bản ghi âm.';

  @override
  String recordingTimeLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Còn $seconds giây',
    );
    return '$_temp0';
  }

  @override
  String get recordingInUse =>
      'Bản ghi âm này được phát thay cho giọng đọc của thiết bị.';

  @override
  String get recordingMayNotMatch =>
      'Câu nói đã đổi sau khi ghi âm. Bản ghi âm có thể không còn đúng với câu này.';

  @override
  String get recordingWithoutWords =>
      'Không có chữ thì bản ghi âm này không được giữ lại.';

  @override
  String recordingReady(String button) {
    return 'Đã ghi âm xong. Bấm “$button” để giữ lại.';
  }

  @override
  String recordingReadyAtLimit(int seconds, String button) {
    return 'Đã hết $seconds giây. Bấm “$button” để giữ bản ghi âm.';
  }

  @override
  String get recordingInterrupted =>
      'Ghi âm bị ngưng giữa chừng nên không được giữ.';

  @override
  String get recordingNotAllowed =>
      'Hãy cho CareBridge dùng micrô trong cài đặt của thiết bị.';

  @override
  String get recordingFailed => 'Không dùng được micrô. Hãy thử lại.';

  @override
  String get recordingEmpty => 'Chưa ghi được gì. Hãy thử lại.';

  @override
  String get recordingNotStored => 'Không lưu được bản ghi âm. Hãy thử lại.';

  @override
  String get recordingRemoveTitle => 'Dùng giọng đọc của thiết bị?';

  @override
  String recordingRemoveBody(String phrase) {
    return 'Khi lưu lựa chọn này, bản ghi âm của câu “$phrase” sẽ bị xóa.';
  }

  @override
  String get recordingRemoveCancel => 'Giữ bản ghi âm';

  @override
  String get recordingRemoveConfirm => 'Xóa bản ghi âm';

  @override
  String recordingRemoved(String button) {
    return 'Đã dùng lại giọng đọc của thiết bị. Bấm “$button” để giữ như vậy.';
  }

  @override
  String get pictureHelp => 'Hình hiện cùng với chữ.';

  @override
  String get pictureKindDrawn => 'Hình vẽ';

  @override
  String get pictureKindPhoto => 'Hình chụp';

  @override
  String get pictureKindSymbol => 'Emoji hoặc chữ cái';

  @override
  String get pictureKindNone => 'Không có hình';

  @override
  String get pictureGoTo => 'Tới phần';

  @override
  String get pictureGroupFood => 'Đồ ăn';

  @override
  String get pictureGroupHome => 'Trong nhà';

  @override
  String get pictureGroupOutside => 'Bên ngoài';

  @override
  String get pictureGroupPlay => 'Vui chơi';

  @override
  String get pictureGroupPeople => 'Người';

  @override
  String get pictureGroupSigns => 'Ký hiệu';

  @override
  String get pictureSymbol => 'Một emoji hoặc một chữ cái';

  @override
  String get pictureSymbolHelp =>
      'Ví dụ 🙂 hoặc A. Nhập cái khác thì cái cũ được thay.';

  @override
  String get pictureNoneHelp => 'Nút chỉ có chữ, và chữ lớn hơn.';

  @override
  String get photoTake => 'Chụp hình';

  @override
  String get photoChoose => 'Chọn hình có sẵn';

  @override
  String get photoPrivate =>
      'Hình chụp chỉ nằm trên thiết bị này, và trong bản sao lưu nếu có lưu.';

  @override
  String get photoPreparing => 'Đang chuẩn bị hình chụp.';

  @override
  String get photoFills => 'Đầy khung';

  @override
  String get photoWhole => 'Cả tấm hình';

  @override
  String photoReady(String button) {
    return 'Đã có hình chụp. Bấm “$button” để giữ lại.';
  }

  @override
  String get photoNotReady => 'Hình chụp chưa xong. Lát nữa hãy thử lại.';

  @override
  String get photoNotAllowed =>
      'Hãy cho CareBridge dùng camera trong cài đặt của thiết bị.';

  @override
  String get photoFailed => 'Không dùng được hình chụp này. Hãy thử hình khác.';

  @override
  String get photoNotStored => 'Không lưu được hình chụp. Hãy thử lại.';

  @override
  String choicesRecovered(String page) {
    return 'Không đọc được các bảng đã lưu, nên đang dùng phiên bản trước đó gần nhất. Những phiên bản khác nằm trong “$page”.';
  }

  @override
  String get importBoardsTitle => 'Thay các bảng và cài đặt?';

  @override
  String get importBoardsBody =>
      'Những gì đang có trong CareBridge sẽ được thay bằng bản sao lưu này.';

  @override
  String get editIdle => 'Thay đổi được lưu ngay.';

  @override
  String get settingsNotSaved =>
      'Có cài đặt không lưu được. Khi đóng CareBridge thì sẽ mất. Hãy thử lại.';

  @override
  String get boardFirstName => 'Bảng đầu tiên';
}
