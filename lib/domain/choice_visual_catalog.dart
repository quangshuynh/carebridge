import 'package:material_ui/material_ui.dart';

import 'board/board_language.dart';

/// A picture a caregiver can give a choice. Its names describe the picture
/// itself, never what it means, so screen readers can announce it.
@immutable
class ChoiceIconOption {
  const ChoiceIconOption(this.id, this.name, this.vietnameseName, this.icon);

  /// Stored in saved boards and backups; never changes once released.
  final String id;
  final String name;
  final String vietnameseName;
  final IconData icon;

  String nameIn(BoardLanguage language) => switch (language) {
    BoardLanguage.english => name,
    BoardLanguage.vietnamese => vietnameseName,
  };
}

/// A background color a caregiver can give a choice. Every color is light
/// enough for the board's dark text and icons in every display mode.
@immutable
class ChoiceColorOption {
  const ChoiceColorOption(this.id, this.name, this.vietnameseName, this.color);

  /// Stored in saved boards and backups; never changes once released.
  final String id;
  final String name;
  final String vietnameseName;
  final Color color;

  String nameIn(BoardLanguage language) => switch (language) {
    BoardLanguage.english => name,
    BoardLanguage.vietnamese => vietnameseName,
  };
}

/// What a picture shows, so that one can be found among many.
enum PictureGroup { food, home, outside, play, people, signs }

/// The built-in pictures and colors for choices. They ship with the app
/// (Material Symbols, Apache 2.0), so customization needs no files, network,
/// or permission. Ids are part of the saved format: add new ones, but never
/// rename or remove one.
abstract final class ChoiceVisualCatalog {
  static const icons = <ChoiceIconOption>[
    ChoiceIconOption(
      'food',
      'Fork and knife',
      'Nĩa và dao',
      Icons.restaurant_rounded,
    ),
    ChoiceIconOption('drink', 'Cup', 'Ly nước', Icons.local_drink_rounded),
    ChoiceIconOption('car', 'Car', 'Xe hơi', Icons.directions_car_rounded),
    ChoiceIconOption(
      'hand',
      'Raised hand',
      'Bàn tay đưa lên',
      Icons.front_hand_rounded,
    ),
    ChoiceIconOption('bed', 'Bed', 'Cái giường', Icons.hotel_rounded),
    ChoiceIconOption(
      'flag',
      'Finish flag',
      'Cờ đích',
      Icons.sports_score_rounded,
    ),
    ChoiceIconOption(
      'toilet',
      'Toilet sign',
      'Bảng nhà vệ sinh',
      Icons.wc_rounded,
    ),
    ChoiceIconOption('bath', 'Bathtub', 'Bồn tắm', Icons.bathtub_rounded),
    ChoiceIconOption('shower', 'Shower', 'Vòi sen', Icons.shower_rounded),
    ChoiceIconOption('moon', 'Moon', 'Mặt trăng', Icons.bedtime_rounded),
    ChoiceIconOption('home', 'House', 'Ngôi nhà', Icons.home_rounded),
    ChoiceIconOption('door', 'Door', 'Cánh cửa', Icons.door_front_door_rounded),
    ChoiceIconOption('sofa', 'Sofa', 'Ghế sofa', Icons.weekend_rounded),
    ChoiceIconOption('tree', 'Tree', 'Cái cây', Icons.park_rounded),
    ChoiceIconOption(
      'walk',
      'Person walking',
      'Người đi bộ',
      Icons.directions_walk_rounded,
    ),
    ChoiceIconOption(
      'swim',
      'Person swimming',
      'Người đang bơi',
      Icons.pool_rounded,
    ),
    ChoiceIconOption('bus', 'Bus', 'Xe buýt', Icons.directions_bus_rounded),
    ChoiceIconOption('bike', 'Bicycle', 'Xe đạp', Icons.pedal_bike_rounded),
    ChoiceIconOption(
      'cart',
      'Shopping cart',
      'Xe đẩy đi chợ',
      Icons.shopping_cart_rounded,
    ),
    ChoiceIconOption('toy', 'Toy', 'Đồ chơi', Icons.toys_rounded),
    ChoiceIconOption('ball', 'Ball', 'Trái banh', Icons.sports_soccer_rounded),
    ChoiceIconOption(
      'game',
      'Game controller',
      'Tay cầm chơi game',
      Icons.sports_esports_rounded,
    ),
    ChoiceIconOption('tv', 'Television', 'Ti vi', Icons.tv_rounded),
    ChoiceIconOption(
      'tablet',
      'Tablet',
      'Máy tính bảng',
      Icons.tablet_android_rounded,
    ),
    ChoiceIconOption(
      'music',
      'Music note',
      'Nốt nhạc',
      Icons.music_note_rounded,
    ),
    ChoiceIconOption(
      'book',
      'Open book',
      'Cuốn sách mở',
      Icons.menu_book_rounded,
    ),
    ChoiceIconOption(
      'paint',
      'Paint palette',
      'Bảng màu vẽ',
      Icons.palette_rounded,
    ),
    ChoiceIconOption(
      'camera',
      'Camera',
      'Máy chụp hình',
      Icons.photo_camera_rounded,
    ),
    ChoiceIconOption(
      'school',
      'Graduation cap',
      'Nón tốt nghiệp',
      Icons.school_rounded,
    ),
    ChoiceIconOption('person', 'Person', 'Một người', Icons.person_rounded),
    ChoiceIconOption('people', 'Two people', 'Hai người', Icons.people_rounded),
    ChoiceIconOption(
      'family',
      'Family',
      'Gia đình',
      Icons.family_restroom_rounded,
    ),
    ChoiceIconOption('heart', 'Heart', 'Trái tim', Icons.favorite_rounded),
    ChoiceIconOption('star', 'Star', 'Ngôi sao', Icons.star_rounded),
    ChoiceIconOption('phone', 'Phone', 'Điện thoại', Icons.phone_rounded),
    ChoiceIconOption(
      'clothes',
      'Clothes hanger',
      'Móc treo đồ',
      Icons.checkroom_rounded,
    ),
    ChoiceIconOption(
      'water',
      'Water drop',
      'Giọt nước',
      Icons.water_drop_rounded,
    ),
    ChoiceIconOption(
      'rice',
      'Bowl of rice',
      'Chén cơm',
      Icons.rice_bowl_rounded,
    ),
    ChoiceIconOption(
      'noodles',
      'Bowl of noodles',
      'Tô mì',
      Icons.ramen_dining_rounded,
    ),
    ChoiceIconOption(
      'soup',
      'Pot of soup',
      'Nồi canh',
      Icons.soup_kitchen_rounded,
    ),
    ChoiceIconOption(
      'bread',
      'Croissant',
      'Bánh sừng bò',
      Icons.bakery_dining_rounded,
    ),
    ChoiceIconOption('cookie', 'Cookie', 'Bánh quy', Icons.cookie_rounded),
    ChoiceIconOption('cake', 'Cake', 'Bánh kem', Icons.cake_rounded),
    ChoiceIconOption(
      'icecream',
      'Ice cream',
      'Cây kem',
      Icons.icecream_rounded,
    ),
    ChoiceIconOption('pet', 'Paw print', 'Dấu chân thú', Icons.pets_rounded),
    ChoiceIconOption('sun', 'Sun', 'Mặt trời', Icons.wb_sunny_rounded),
    ChoiceIconOption('snow', 'Snowflake', 'Bông tuyết', Icons.ac_unit_rounded),
    ChoiceIconOption(
      'light',
      'Light bulb',
      'Bóng đèn',
      Icons.lightbulb_rounded,
    ),
    ChoiceIconOption(
      'loud',
      'Speaker with sound',
      'Loa đang kêu',
      Icons.volume_up_rounded,
    ),
    ChoiceIconOption(
      'quiet',
      'Speaker turned off',
      'Loa tắt tiếng',
      Icons.volume_off_rounded,
    ),
    ChoiceIconOption(
      'low-volume',
      'Speaker with little sound',
      'Loa kêu nhỏ',
      Icons.volume_down_rounded,
    ),
    ChoiceIconOption(
      'headphones',
      'Headphones',
      'Tai nghe',
      Icons.headphones_rounded,
    ),
    ChoiceIconOption(
      'first-aid',
      'First aid kit',
      'Hộp cứu thương',
      Icons.medical_services_rounded,
    ),
    ChoiceIconOption(
      'happy',
      'Smiling face',
      'Mặt cười',
      Icons.sentiment_very_satisfied_rounded,
    ),
    ChoiceIconOption(
      'neutral',
      'Face with a straight mouth',
      'Mặt bình thường',
      Icons.sentiment_neutral_rounded,
    ),
    ChoiceIconOption(
      'sad',
      'Sad face',
      'Mặt buồn',
      Icons.sentiment_very_dissatisfied_rounded,
    ),
    ChoiceIconOption(
      'yes',
      'Thumbs up',
      'Ngón cái đưa lên',
      Icons.thumb_up_rounded,
    ),
    ChoiceIconOption(
      'no',
      'Thumbs down',
      'Ngón cái chỉ xuống',
      Icons.thumb_down_rounded,
    ),
    ChoiceIconOption(
      'check',
      'Check mark',
      'Dấu chọn',
      Icons.check_circle_rounded,
    ),
    ChoiceIconOption('cross', 'X mark', 'Dấu X', Icons.cancel_rounded),
    ChoiceIconOption('plus', 'Plus sign', 'Dấu cộng', Icons.add_circle_rounded),
    ChoiceIconOption(
      'stop',
      'Circle with a line',
      'Vòng tròn gạch chéo',
      Icons.block_rounded,
    ),
    ChoiceIconOption(
      'pause',
      'Pause sign',
      'Dấu tạm ngưng',
      Icons.pause_circle_rounded,
    ),
    ChoiceIconOption('clock', 'Clock', 'Đồng hồ', Icons.schedule_rounded),
    ChoiceIconOption(
      'calendar-repeat',
      'Calendar with an arrow',
      'Tờ lịch có mũi tên',
      Icons.event_repeat_rounded,
    ),
    ChoiceIconOption(
      'swap',
      'Two arrows',
      'Hai mũi tên',
      Icons.swap_horiz_rounded,
    ),
    ChoiceIconOption(
      'back',
      'Arrow turning back',
      'Mũi tên quay lại',
      Icons.undo_rounded,
    ),
    ChoiceIconOption(
      'repeat',
      'Arrow going around',
      'Mũi tên vòng tròn',
      Icons.replay_rounded,
    ),
    ChoiceIconOption(
      'point',
      'Pointing finger',
      'Ngón tay chỉ',
      Icons.touch_app_rounded,
    ),
    ChoiceIconOption(
      'speech',
      'Speech bubble',
      'Khung lời nói',
      Icons.chat_bubble_rounded,
    ),
    ChoiceIconOption(
      'question',
      'Question mark',
      'Dấu chấm hỏi',
      Icons.help_rounded,
    ),
    ChoiceIconOption(
      'search',
      'Magnifying glass',
      'Kính lúp',
      Icons.search_rounded,
    ),
  ];

  /// The ids of [icons] by what they show. Every picture is in one group,
  /// which the first of its pictures stands for.
  static const iconGroups = <PictureGroup, List<String>>{
    PictureGroup.food: [
      'food',
      'drink',
      'water',
      'rice',
      'noodles',
      'soup',
      'bread',
      'cookie',
      'cake',
      'icecream',
    ],
    PictureGroup.home: [
      'home',
      'door',
      'bed',
      'sofa',
      'toilet',
      'bath',
      'shower',
      'clothes',
      'light',
      'phone',
      'clock',
      'calendar-repeat',
      'first-aid',
    ],
    PictureGroup.outside: [
      'tree',
      'sun',
      'moon',
      'snow',
      'pet',
      'walk',
      'bike',
      'car',
      'bus',
      'cart',
      'school',
    ],
    PictureGroup.play: [
      'ball',
      'toy',
      'swim',
      'game',
      'tv',
      'tablet',
      'music',
      'headphones',
      'book',
      'paint',
      'camera',
    ],
    PictureGroup.people: [
      'people',
      'person',
      'family',
      'heart',
      'happy',
      'neutral',
      'sad',
    ],
    PictureGroup.signs: [
      'yes',
      'no',
      'check',
      'cross',
      'plus',
      'stop',
      'pause',
      'hand',
      'point',
      'speech',
      'question',
      'swap',
      'back',
      'repeat',
      'search',
      'flag',
      'star',
      'loud',
      'low-volume',
      'quiet',
    ],
  };

  static const colors = <ChoiceColorOption>[
    ChoiceColorOption('orange', 'Orange', 'Cam', Color(0xFFFFD9A8)),
    ChoiceColorOption('blue', 'Blue', 'Xanh dương', Color(0xFFBFE3F5)),
    ChoiceColorOption('green', 'Green', 'Xanh lá', Color(0xFFCFE4C2)),
    ChoiceColorOption('red', 'Red', 'Đỏ', Color(0xFFFFC8C2)),
    ChoiceColorOption('purple', 'Purple', 'Tím', Color(0xFFDCD0F2)),
    ChoiceColorOption('gray', 'Gray', 'Xám', Color(0xFFD5DAD8)),
    ChoiceColorOption('yellow', 'Yellow', 'Vàng', Color(0xFFFFF0A6)),
    ChoiceColorOption('pink', 'Pink', 'Hồng', Color(0xFFFAD0E6)),
    ChoiceColorOption('teal', 'Teal', 'Xanh ngọc', Color(0xFFBDEBE3)),
    ChoiceColorOption('white', 'White', 'Trắng', Color(0xFFFFFFFF)),
  ];

  static ChoiceIconOption? iconById(String id) {
    for (final option in icons) {
      if (option.id == id) return option;
    }
    return null;
  }

  static ChoiceColorOption? colorById(String id) {
    for (final option in colors) {
      if (option.id == id) return option;
    }
    return null;
  }
}
