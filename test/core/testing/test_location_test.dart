import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/testing/test_location.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('TEST GPS switch: off by default, persisted, gives New Damietta',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    TestLocation.load(prefs);
    expect(TestLocation.toolsEnabled, isTrue); // tests are not release builds
    expect(TestLocation.active, isFalse);

    await TestLocation.setEnabled(true);
    expect(TestLocation.active, isTrue);
    expect(prefs.getBool('test_location_new_damietta'), isTrue);

    final p = TestLocation.position;
    expect(p.latitude, 31.4432597);
    expect(p.longitude, 31.67881495);
    expect(p.isMocked, isTrue);

    // Reloading keeps the choice.
    TestLocation.load(prefs);
    expect(TestLocation.active, isTrue);

    await TestLocation.setEnabled(false);
    expect(TestLocation.active, isFalse);
  });
}
