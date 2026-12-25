import 'package:flutter/foundation.dart';

import '../board/board.dart';
import '../board/board_choice.dart';
import '../board/board_language.dart';
import '../board/vietnamese_self.dart';

/// A group of ready-made choices a caregiver can pick from.
enum VocabularyTopic {
  answers,
  needs,
  food,
  drinks,
  activities,
  comfort,
  feelings,
  preferences,
  people,
}

/// A suggested choice in English and Southern Vietnamese. Suggestions are
/// only a starting point: once added, a choice is the caregiver's own to
/// reword, and nothing here changes it again.
@immutable
class ReadyMadeChoice {
  const ReadyMadeChoice(
    this.id,
    this.picture,
    this.colorId, {
    required this.english,
    required this.vietnamese,
    this.vietnameseWithoutSelf,
  });
  final String id;
  final ChoicePicture picture;
  final String colorId;

  /// The label and the phrase.
  final (String, String) english;

  /// The label and the phrase to fill with [VietnameseSelf.fill].
  final (String, String) vietnamese;

  /// The phrase when the word for "I" is left out, where just dropping it
  /// would not be a sentence.
  final String? vietnameseWithoutSelf;

  ChoiceWords wordsIn(BoardLanguage language, VietnameseSelf self) =>
      switch (language) {
        BoardLanguage.english => ChoiceWords(
          label: english.$1,
          phrase: english.$2,
        ),
        BoardLanguage.vietnamese => ChoiceWords(
          label: vietnamese.$1,
          phrase: self == VietnameseSelf.omitted
              ? vietnameseWithoutSelf ?? self.fill(vietnamese.$2)
              : self.fill(vietnamese.$2),
        ),
      };

  /// The choice with words in both languages, opening [inside] when given.
  BoardChoice toChoice(VietnameseSelf self, {ChoiceFolder? inside}) =>
      BoardChoice(
        id: id,
        words: Map.unmodifiable({
          for (final language in BoardLanguage.values)
            language: wordsIn(language, self),
        }),
        picture: picture,
        colorId: colorId,
        folder: inside,
      );
}

/// Suggested words for everyday communication. They cover refusing, changing
/// one's mind, and asking for something that is not on the board as well as
/// asking for things, and never tell anyone what to do.
///
/// Every choice has a picture of its own, which is all that tells it from the
/// others for someone who does not read. Symbols are from Unicode 9 or
/// earlier, so that Android 7 can show them.
///
/// The Vietnamese follows Southern usage (coi, banh, mền, trái cây, ngưng)
/// and should be checked by the family who will hear it.
abstract final class ReadyMadeChoices {
  static const byTopic = <VocabularyTopic, List<ReadyMadeChoice>>{
    VocabularyTopic.answers: [
      ReadyMadeChoice(
        'yes',
        IconPicture('check'),
        'green',
        english: ('Yes', 'Yes.'),
        vietnamese: ('Có', '{da} có.'),
      ),
      ReadyMadeChoice(
        'no',
        IconPicture('cross'),
        'red',
        english: ('No', 'No.'),
        vietnamese: ('Không', '{da} không.'),
      ),
      ReadyMadeChoice(
        'more',
        IconPicture('plus'),
        'yellow',
        english: ('More', 'I want more.'),
        vietnamese: ('Thêm nữa', '{self} muốn thêm nữa.'),
      ),
      ReadyMadeChoice(
        'finished',
        IconPicture('flag'),
        'gray',
        english: ('Finished', 'I am finished.'),
        vietnamese: ('Xong rồi', '{self} xong rồi.'),
      ),
      ReadyMadeChoice(
        'stop',
        IconPicture('stop'),
        'orange',
        english: ('Stop', 'Stop.'),
        vietnamese: ('Ngưng lại', 'Ngưng lại.'),
      ),
      ReadyMadeChoice(
        'help',
        IconPicture('hand'),
        'red',
        english: ('Help', 'I need help.'),
        vietnamese: ('Giúp', 'Giúp {self} với.'),
      ),
      ReadyMadeChoice(
        'something-else',
        IconPicture('swap'),
        'teal',
        english: ('Something else', 'I want something else.'),
        vietnamese: ('Cái khác', '{self} muốn cái khác.'),
      ),
      ReadyMadeChoice(
        'do-not-want',
        SymbolPicture('🙅'),
        'pink',
        english: ('I don’t want it', 'I don’t want that.'),
        vietnamese: ('Không muốn', '{self} không muốn.'),
      ),
      ReadyMadeChoice(
        'changed-my-mind',
        IconPicture('back'),
        'blue',
        english: ('Changed my mind', 'I changed my mind.'),
        vietnamese: ('Đổi ý', '{self} đổi ý rồi.'),
      ),
      ReadyMadeChoice(
        'later',
        IconPicture('clock'),
        'gray',
        english: ('Not now', 'Not now. Maybe later.'),
        vietnamese: ('Để sau', 'Bây giờ chưa, để sau đi.'),
      ),
      ReadyMadeChoice(
        'wait',
        IconPicture('pause'),
        'yellow',
        english: ('Wait', 'Wait. I need more time.'),
        vietnamese: ('Chờ chút', 'Chờ {self} một chút.'),
      ),
      ReadyMadeChoice(
        'do-not-know',
        IconPicture('question'),
        'purple',
        english: ('I don’t know', 'I don’t know.'),
        vietnamese: ('Không biết', '{self} không biết.'),
      ),
      ReadyMadeChoice(
        'something-to-say',
        IconPicture('speech'),
        'teal',
        english: ('Listen to me', 'I have something to say.'),
        vietnamese: ('Muốn nói', '{self} có chuyện muốn nói.'),
      ),
      ReadyMadeChoice(
        'not-here',
        IconPicture('search'),
        'white',
        english: ('It’s not here', 'What I want to say is not here.'),
        vietnamese: ('Không có ở đây', 'Cái {self} muốn nói không có ở đây.'),
      ),
    ],
    VocabularyTopic.needs: [
      ReadyMadeChoice(
        'break',
        IconPicture('sofa'),
        'blue',
        english: ('Break', 'I need a break.'),
        vietnamese: ('Nghỉ chút', '{self} muốn nghỉ một chút.'),
      ),
      ReadyMadeChoice(
        'rest',
        IconPicture('bed'),
        'purple',
        english: ('Rest', 'I need to rest.'),
        vietnamese: ('Nghỉ ngơi', '{self} muốn nằm nghỉ.'),
      ),
      ReadyMadeChoice(
        'sleep',
        IconPicture('moon'),
        'purple',
        english: ('Sleep', 'I want to go to sleep.'),
        vietnamese: ('Đi ngủ', '{self} muốn đi ngủ.'),
      ),
      ReadyMadeChoice(
        'bathroom',
        IconPicture('toilet'),
        'blue',
        english: ('Bathroom', 'I need to use the bathroom.'),
        vietnamese: ('Đi vệ sinh', '{self} muốn đi vệ sinh.'),
      ),
      ReadyMadeChoice(
        'bath',
        IconPicture('bath'),
        'teal',
        english: ('Bath', 'I want to take a bath.'),
        vietnamese: ('Đi tắm', '{self} muốn đi tắm.'),
      ),
      ReadyMadeChoice(
        'clothes',
        IconPicture('clothes'),
        'pink',
        english: ('Change clothes', 'I want to change my clothes.'),
        vietnamese: ('Thay đồ', '{self} muốn thay đồ.'),
      ),
      ReadyMadeChoice(
        'hurts',
        SymbolPicture('🤕'),
        'red',
        english: ('It hurts', 'Something hurts.'),
        vietnamese: ('Bị đau', '{self} bị đau.'),
      ),
      ReadyMadeChoice(
        'sick',
        SymbolPicture('🤒'),
        'orange',
        english: ('Not well', 'I don’t feel well.'),
        vietnamese: ('Không khỏe', '{self} thấy không khỏe.'),
      ),
    ],
    VocabularyTopic.food: [
      ReadyMadeChoice(
        'food',
        IconPicture('food'),
        'orange',
        english: ('Food', 'I would like something to eat.'),
        vietnamese: ('Đồ ăn', '{self} muốn ăn.'),
      ),
      ReadyMadeChoice(
        'rice',
        SymbolPicture('🍚'),
        'white',
        english: ('Rice', 'I want rice.'),
        vietnamese: ('Cơm', '{self} muốn ăn cơm.'),
      ),
      ReadyMadeChoice(
        'noodles',
        SymbolPicture('🍜'),
        'orange',
        english: ('Noodles', 'I want noodles.'),
        vietnamese: ('Mì', '{self} muốn ăn mì.'),
      ),
      ReadyMadeChoice(
        'soup',
        SymbolPicture('🍲'),
        'yellow',
        english: ('Soup', 'I want soup.'),
        vietnamese: ('Canh', '{self} muốn ăn canh.'),
      ),
      ReadyMadeChoice(
        'bread',
        SymbolPicture('🍞'),
        'orange',
        english: ('Bread', 'I want bread.'),
        vietnamese: ('Bánh mì', '{self} muốn ăn bánh mì.'),
      ),
      ReadyMadeChoice(
        'fruit',
        SymbolPicture('🍎'),
        'green',
        english: ('Fruit', 'I want fruit.'),
        vietnamese: ('Trái cây', '{self} muốn ăn trái cây.'),
      ),
      ReadyMadeChoice(
        'snack',
        SymbolPicture('🍪'),
        'yellow',
        english: ('Snack', 'I want a snack.'),
        vietnamese: ('Đồ ăn vặt', '{self} muốn ăn vặt.'),
      ),
      ReadyMadeChoice(
        'ice-cream',
        SymbolPicture('🍦'),
        'pink',
        english: ('Ice cream', 'I want ice cream.'),
        vietnamese: ('Kem', '{self} muốn ăn kem.'),
      ),
    ],
    VocabularyTopic.drinks: [
      ReadyMadeChoice(
        'drink',
        IconPicture('drink'),
        'blue',
        english: ('Drink', 'I would like a drink.'),
        vietnamese: ('Đồ uống', '{self} muốn uống gì đó.'),
      ),
      ReadyMadeChoice(
        'water',
        SymbolPicture('💧'),
        'blue',
        english: ('Water', 'I want water.'),
        vietnamese: ('Nước', '{self} muốn uống nước.'),
      ),
      ReadyMadeChoice(
        'milk',
        SymbolPicture('🥛'),
        'white',
        english: ('Milk', 'I want milk.'),
        vietnamese: ('Sữa', '{self} muốn uống sữa.'),
      ),
      ReadyMadeChoice(
        'juice',
        SymbolPicture('🍹'),
        'orange',
        english: ('Juice', 'I want juice.'),
        vietnamese: ('Nước trái cây', '{self} muốn uống nước trái cây.'),
      ),
      ReadyMadeChoice(
        'tea',
        SymbolPicture('🍵'),
        'green',
        english: ('Tea', 'I want tea.'),
        vietnamese: ('Trà', '{self} muốn uống trà.'),
      ),
      ReadyMadeChoice(
        'coffee',
        SymbolPicture('☕'),
        'gray',
        english: ('Coffee', 'I want coffee.'),
        vietnamese: ('Cà phê', '{self} muốn uống cà phê.'),
      ),
    ],
    VocabularyTopic.activities: [
      ReadyMadeChoice(
        'activities',
        IconPicture('toy'),
        'green',
        english: ('Things to do', 'I want to do something.'),
        vietnamese: ('Vui chơi', '{self} muốn làm gì đó cho vui.'),
      ),
      ReadyMadeChoice(
        'drive',
        IconPicture('car'),
        'green',
        english: ('Drive', 'I want to go for a drive.'),
        vietnamese: ('Đi xe', 'Chở {self} đi chơi.'),
        vietnameseWithoutSelf: 'Muốn được chở đi chơi.',
      ),
      ReadyMadeChoice(
        'walk',
        IconPicture('walk'),
        'teal',
        english: ('Walk', 'I want to go for a walk.'),
        vietnamese: ('Đi bộ', '{self} muốn đi bộ.'),
      ),
      ReadyMadeChoice(
        'outside',
        IconPicture('tree'),
        'green',
        english: ('Outside', 'I want to go outside.'),
        vietnamese: ('Ra ngoài', '{self} muốn ra ngoài.'),
      ),
      ReadyMadeChoice(
        'music',
        IconPicture('music'),
        'purple',
        english: ('Music', 'I want to listen to music.'),
        vietnamese: ('Nghe nhạc', '{self} muốn nghe nhạc.'),
      ),
      ReadyMadeChoice(
        'tv',
        IconPicture('tv'),
        'blue',
        english: ('TV', 'I want to watch TV.'),
        // Spelled the way it is said, because a voice may spell out "TV".
        vietnamese: ('Coi ti vi', '{self} muốn coi ti vi.'),
      ),
      ReadyMadeChoice(
        'tablet',
        IconPicture('tablet'),
        'gray',
        english: ('Tablet', 'I want to use the tablet.'),
        vietnamese: ('Máy tính bảng', '{self} muốn chơi máy tính bảng.'),
      ),
      ReadyMadeChoice(
        'book',
        IconPicture('book'),
        'yellow',
        english: ('Book', 'I want to look at a book.'),
        vietnamese: ('Coi sách', '{self} muốn coi sách.'),
      ),
      ReadyMadeChoice(
        'ball',
        IconPicture('ball'),
        'white',
        english: ('Ball', 'I want to play ball.'),
        vietnamese: ('Chơi banh', '{self} muốn chơi banh.'),
      ),
      ReadyMadeChoice(
        'swimming',
        IconPicture('swim'),
        'blue',
        english: ('Swimming', 'I want to go swimming.'),
        vietnamese: ('Đi bơi', '{self} muốn đi bơi.'),
      ),
      ReadyMadeChoice(
        'drawing',
        IconPicture('paint'),
        'pink',
        english: ('Drawing', 'I want to draw.'),
        vietnamese: ('Vẽ', '{self} muốn vẽ.'),
      ),
      ReadyMadeChoice(
        'store',
        IconPicture('cart'),
        'orange',
        english: ('Store', 'I want to go to the store.'),
        vietnamese: ('Đi chợ', '{self} muốn đi chợ.'),
      ),
      ReadyMadeChoice(
        'home',
        IconPicture('home'),
        'teal',
        english: ('Home', 'I want to go home.'),
        vietnamese: ('Về nhà', '{self} muốn về nhà.'),
      ),
    ],
    VocabularyTopic.comfort: [
      ReadyMadeChoice(
        'comfort',
        IconPicture('heart'),
        'pink',
        english: ('Comfort', 'I want to be more comfortable.'),
        vietnamese: ('Dễ chịu', '{self} muốn được dễ chịu hơn.'),
      ),
      ReadyMadeChoice(
        'quiet',
        IconPicture('quiet'),
        'blue',
        english: ('Quiet', 'I want to go somewhere quiet.'),
        vietnamese: ('Yên tĩnh', '{self} muốn qua chỗ yên tĩnh.'),
      ),
      ReadyMadeChoice(
        'too-loud',
        IconPicture('loud'),
        'orange',
        english: ('Too loud', 'It is too loud.'),
        vietnamese: ('Ồn quá', 'Ồn quá.'),
      ),
      ReadyMadeChoice(
        'too-bright',
        IconPicture('light'),
        'yellow',
        english: ('Too bright', 'It is too bright.'),
        vietnamese: ('Chói quá', 'Chói mắt quá.'),
      ),
      ReadyMadeChoice(
        'too-hot',
        IconPicture('sun'),
        'red',
        english: ('Too hot', 'I am too hot.'),
        vietnamese: ('Nóng quá', '{self} nóng quá.'),
      ),
      ReadyMadeChoice(
        'too-cold',
        IconPicture('snow'),
        'blue',
        english: ('Too cold', 'I am too cold.'),
        vietnamese: ('Lạnh quá', '{self} lạnh quá.'),
      ),
      ReadyMadeChoice(
        'headphones',
        IconPicture('headphones'),
        'purple',
        english: ('Headphones', 'I want my headphones.'),
        vietnamese: ('Tai nghe', '{self} muốn đeo tai nghe.'),
      ),
      ReadyMadeChoice(
        'blanket',
        SymbolPicture('🛌'),
        'teal',
        english: ('Blanket', 'I want my blanket.'),
        vietnamese: ('Cái mền', '{self} muốn đắp mền.'),
      ),
      ReadyMadeChoice(
        'hug',
        SymbolPicture('🤗'),
        'pink',
        english: ('Hug', 'I want a hug.'),
        vietnamese: ('Ôm', 'Ôm {self} đi.'),
        vietnameseWithoutSelf: 'Ôm một cái đi.',
      ),
      ReadyMadeChoice(
        'stay-with-me',
        IconPicture('people'),
        'green',
        english: ('Stay with me', 'Please stay with me.'),
        vietnamese: ('Ở lại đây', 'Ở lại đây với {self}.'),
        vietnameseWithoutSelf: 'Ở lại đây đi.',
      ),
      ReadyMadeChoice(
        'alone',
        IconPicture('person'),
        'gray',
        english: ('Alone', 'I want to be alone for a while.'),
        vietnamese: ('Ở một mình', '{self} muốn ở một mình một lát.'),
      ),
    ],
    VocabularyTopic.feelings: [
      ReadyMadeChoice(
        'feelings',
        IconPicture('neutral'),
        'yellow',
        english: ('Feelings', 'I want to say how I feel.'),
        vietnamese: ('Cảm xúc', '{self} muốn nói mình thấy ra sao.'),
      ),
      ReadyMadeChoice(
        'happy',
        SymbolPicture('😀'),
        'yellow',
        english: ('Happy', 'I feel happy.'),
        vietnamese: ('Vui', '{self} thấy vui.'),
      ),
      ReadyMadeChoice(
        'calm',
        SymbolPicture('😌'),
        'green',
        english: ('Calm', 'I feel calm.'),
        vietnamese: ('Thoải mái', '{self} thấy thoải mái.'),
      ),
      ReadyMadeChoice(
        'sad',
        SymbolPicture('😢'),
        'blue',
        english: ('Sad', 'I feel sad.'),
        vietnamese: ('Buồn', '{self} thấy buồn.'),
      ),
      ReadyMadeChoice(
        'angry',
        SymbolPicture('😠'),
        'red',
        english: ('Angry', 'I feel angry.'),
        vietnamese: ('Giận', '{self} đang giận.'),
      ),
      ReadyMadeChoice(
        'scared',
        SymbolPicture('😨'),
        'purple',
        english: ('Scared', 'I feel scared.'),
        vietnamese: ('Sợ', '{self} sợ.'),
      ),
      ReadyMadeChoice(
        'worried',
        SymbolPicture('😟'),
        'gray',
        english: ('Worried', 'I feel worried.'),
        vietnamese: ('Lo lắng', '{self} thấy lo.'),
      ),
      ReadyMadeChoice(
        'tired',
        SymbolPicture('😴'),
        'purple',
        english: ('Tired', 'I feel tired.'),
        vietnamese: ('Mệt', '{self} mệt.'),
      ),
      ReadyMadeChoice(
        'bored',
        // Not a straight mouth, which is the picture of "Feelings".
        SymbolPicture('😒'),
        'gray',
        english: ('Bored', 'I feel bored.'),
        vietnamese: ('Chán', '{self} thấy chán.'),
      ),
      ReadyMadeChoice(
        'too-much',
        SymbolPicture('😣'),
        'orange',
        english: ('Too much', 'This is too much for me.'),
        vietnamese: ('Nhiều quá', 'Nhiều quá, {self} chịu không nổi.'),
      ),
    ],
    VocabularyTopic.preferences: [
      ReadyMadeChoice(
        'preferences',
        IconPicture('star'),
        'purple',
        english: ('What I like', 'I want to say what I like.'),
        vietnamese: ('Sở thích', '{self} muốn nói mình thích gì.'),
      ),
      ReadyMadeChoice(
        'like',
        IconPicture('yes'),
        'green',
        english: ('I like it', 'I like this.'),
        vietnamese: ('Thích', '{self} thích cái này.'),
      ),
      ReadyMadeChoice(
        'do-not-like',
        IconPicture('no'),
        'red',
        english: ('I don’t like it', 'I don’t like this.'),
        vietnamese: ('Không thích', '{self} không thích cái này.'),
      ),
      ReadyMadeChoice(
        'this-one',
        SymbolPicture('👉'),
        'yellow',
        english: ('This one', 'I want this one.'),
        vietnamese: ('Cái này', '{self} muốn cái này.'),
      ),
      ReadyMadeChoice(
        'let-me-choose',
        IconPicture('point'),
        'teal',
        english: ('Let me choose', 'I want to choose for myself.'),
        vietnamese: ('Tự chọn', 'Để {self} tự chọn.'),
        vietnameseWithoutSelf: 'Muốn tự chọn.',
      ),
      ReadyMadeChoice(
        'by-myself',
        SymbolPicture('🙋'),
        'blue',
        english: ('By myself', 'I want to do it myself.'),
        vietnamese: ('Tự làm', 'Để {self} tự làm.'),
        vietnameseWithoutSelf: 'Muốn tự làm.',
      ),
      ReadyMadeChoice(
        'again',
        IconPicture('repeat'),
        'orange',
        english: ('Again', 'I want to do it again.'),
        vietnamese: ('Lần nữa', '{self} muốn làm thêm lần nữa.'),
      ),
      ReadyMadeChoice(
        'the-usual',
        IconPicture('calendar-repeat'),
        'pink',
        english: ('The usual', 'I want the usual one.'),
        vietnamese: ('Như mọi khi', '{self} muốn như mọi khi.'),
      ),
      ReadyMadeChoice(
        'slower',
        SymbolPicture('🐢'),
        'gray',
        english: ('Slower', 'Please go slower.'),
        vietnamese: ('Chậm lại', 'Chậm lại một chút giùm {self}.'),
        vietnameseWithoutSelf: 'Chậm lại một chút giùm.',
      ),
      ReadyMadeChoice(
        'quieter',
        IconPicture('low-volume'),
        'blue',
        english: ('Quieter', 'Please be quieter.'),
        vietnamese: ('Nhỏ tiếng lại', 'Nhỏ tiếng lại một chút giùm {self}.'),
        vietnameseWithoutSelf: 'Nhỏ tiếng lại một chút giùm.',
      ),
    ],
    VocabularyTopic.people: [
      ReadyMadeChoice(
        'people',
        IconPicture('family'),
        'teal',
        english: ('People', 'I want to see someone.'),
        vietnamese: ('Người thân', '{self} muốn gặp người thân.'),
      ),
      ReadyMadeChoice(
        'dad',
        SymbolPicture('👨'),
        'blue',
        english: ('Dad', 'I want to see Dad.'),
        vietnamese: ('Ba', '{self} muốn gặp ba.'),
      ),
      ReadyMadeChoice(
        'mom',
        SymbolPicture('👩'),
        'pink',
        english: ('Mom', 'I want to see Mom.'),
        vietnamese: ('Mẹ', '{self} muốn gặp mẹ.'),
      ),
      ReadyMadeChoice(
        'call-someone',
        IconPicture('phone'),
        'green',
        english: ('Call someone', 'I want to call someone.'),
        vietnamese: ('Gọi điện', '{self} muốn gọi điện thoại.'),
      ),
    ],
  };

  static Iterable<ReadyMadeChoice> get all =>
      byTopic.values.expand((choices) => choices);

  static ReadyMadeChoice byId(String id) =>
      all.firstWhere((choice) => choice.id == id);

  /// Suggested words in [language] for a choice that has none, when its
  /// words in another language are exactly those of a ready-made choice.
  /// Null when CareBridge has nothing to suggest: it never translates.
  static ChoiceWords? suggestionFor(
    BoardChoice choice,
    BoardLanguage language,
    VietnameseSelf self,
  ) {
    for (final MapEntry(key: known, value: words) in choice.words.entries) {
      if (known == language) continue;
      final match = _matching(known, words);
      if (match != null) return match.wordsIn(language, self);
    }
    return null;
  }

  /// [board] with [self] as the word for "I", in suggested phrases nobody
  /// has reworded or recorded. Phrases a caregiver wrote are never touched.
  static Board withVietnameseSelf(Board board, VietnameseSelf self) {
    const language = BoardLanguage.vietnamese;
    return board
        .withEvery((choice) {
          final words = choice.words[language];
          if (words == null || words.recording != null) return choice;
          final match = _matching(language, words);
          if (match == null) return choice;
          return choice.copyWith(
            words: {
              ...choice.words,
              language: ChoiceWords(
                label: words.label,
                phrase: match.wordsIn(language, self).phrase,
              ),
            },
          );
        })
        .copyWith(vietnameseSelf: self);
  }

  /// The choices on [board], hidden ones and those inside folders included,
  /// that have no words in some language it uses.
  static List<BoardChoice> lackingWords(Board board) => [
    for (final choice in board.everyChoice)
      if (!board.languages.used.every(choice.words.containsKey)) choice,
  ];

  /// The words CareBridge can suggest for [lackingWords], by choice id.
  static Map<String, Map<BoardLanguage, ChoiceWords>> suggestionsFor(
    Board board,
  ) {
    final suggestions = <String, Map<BoardLanguage, ChoiceWords>>{};
    for (final choice in board.everyChoice) {
      for (final language in board.languages.used) {
        if (choice.words.containsKey(language)) continue;
        final words = suggestionFor(choice, language, board.vietnameseSelf);
        if (words != null) (suggestions[choice.id] ??= {})[language] = words;
      }
    }
    return suggestions;
  }

  /// [board] with all of [suggestionsFor] added. Words that are already
  /// there never change.
  static Board withSuggestions(Board board) {
    final suggestions = suggestionsFor(board);
    return board.withEvery(
      (choice) =>
          choice.copyWith(words: {...choice.words, ...?suggestions[choice.id]}),
    );
  }

  /// The words of [choice] once its [edited] languages are reworded. Its
  /// words in other languages stay, unless they are only CareBridge's own
  /// suggestion for what it said before: that would no longer be what the
  /// caregiver means, and they do not see it to change it.
  static Map<BoardLanguage, ChoiceWords> reworded(
    BoardChoice choice,
    Map<BoardLanguage, ChoiceWords> edited,
  ) {
    // A familiar voice saying the same words does not reword them.
    final isReworded = edited.entries.any(
      (entry) =>
          choice.words[entry.key] !=
          entry.value.withRecording(choice.words[entry.key]?.recording),
    );
    return {
      for (final MapEntry(key: language, value: words) in choice.words.entries)
        if (!edited.containsKey(language) &&
            (!isReworded ||
                words.recording != null ||
                _matching(language, words) == null))
          language: words,
      ...edited,
    };
  }

  /// The ready-made choice whose words in [language] these still are, with
  /// any word for "I".
  static ReadyMadeChoice? _matching(BoardLanguage language, ChoiceWords words) {
    for (final choice in all) {
      for (final self in VietnameseSelf.values) {
        final suggested = choice.wordsIn(language, self);
        if (suggested.label == words.label &&
            suggested.phrase == words.phrase) {
          return choice;
        }
        if (language == BoardLanguage.english) break;
      }
    }
    return null;
  }
}
