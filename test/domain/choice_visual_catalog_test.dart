import 'package:carebridge/domain/choice_visual_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every picture is in exactly one group, and every group has some', () {
    const groups = ChoiceVisualCatalog.iconGroups;
    expect(groups.keys, PictureGroup.values);
    expect(groups.values, everyElement(isNotEmpty));
    expect(
      groups.values.expand((ids) => ids),
      unorderedEquals(ChoiceVisualCatalog.icons.map((icon) => icon.id)),
    );
  });
}
