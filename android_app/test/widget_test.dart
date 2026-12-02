import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_theme_studio/main.dart';

void main() {
  test('project metadata serializes and restores its assets', () {
    final project = OrbitProject(
      id: 'test-project',
      name: 'ORBIT BLACK',
      createdAt: '2026-12-02T00:00:00.000Z',
      assets: [
        {'name': 'wallpaper.png', 'file': 'wallpaper.png', 'kind': 'image', 'bytes': '128'}
      ],
    );

    final restored = OrbitProject.fromJson(project.toJson());

    expect(restored.id, 'test-project');
    expect(restored.name, 'ORBIT BLACK');
    expect(restored.assets.single['name'], 'wallpaper.png');
    expect(restored.assets.single['kind'], 'image');
  });
}
