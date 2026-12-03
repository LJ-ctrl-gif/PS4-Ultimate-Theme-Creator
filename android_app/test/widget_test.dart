import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_theme_studio/main.dart';

void main() {
  test('project metadata preserves imported assets and slot assignments', () {
    final project = OrbitProject(
      id: 'test-project',
      name: 'ORBIT BLACK',
      createdAt: '2026-12-03T00:00:00.000Z',
      assets: [
        {'name': 'wallpaper.png', 'file': 'wallpaper.png', 'kind': 'image', 'bytes': '128'},
        {'name': 'menu.mp3', 'file': 'menu.mp3', 'kind': 'audio', 'bytes': '256'},
      ],
      slots: {
        'background_home': 'wallpaper.png',
        'audio_bgm_home': 'menu.mp3',
      },
    );

    final restored = OrbitProject.fromJson(project.toJson());

    expect(restored.id, 'test-project');
    expect(restored.name, 'ORBIT BLACK');
    expect(restored.assets, hasLength(2));
    expect(restored.assets.first['name'], 'wallpaper.png');
    expect(restored.slots['background_home'], 'wallpaper.png');
    expect(restored.slots['audio_bgm_home'], 'menu.mp3');
  });

  test('legacy project metadata without slots remains readable', () {
    final restored = OrbitProject.fromJson({
      'schema': 1,
      'id': 'legacy',
      'name': 'Old project',
      'createdAt': '2026-01-01T00:00:00.000Z',
      'assets': [],
    });
    expect(restored.slots, isEmpty);
  });

  test('slot catalog contains 23 image slots and four audio slots', () {
    expect(orbitSlots.where((slot) => slot.kind == 'image'), hasLength(23));
    expect(orbitSlots.where((slot) => slot.kind == 'audio'), hasLength(4));
  });
}
