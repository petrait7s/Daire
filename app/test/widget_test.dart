import 'package:flutter_test/flutter_test.dart';
import 'package:daire/models/diary_entry.dart';

void main() {
  test('diary entry round-trips through local map storage', () {
    final now = DateTime.utc(2026, 12, 28);
    final entry = DiaryEntry(
      id: 'entry-1',
      title: 'A quiet morning',
      content: 'I went for a walk.',
      createdAt: now,
      updatedAt: now,
    );

    final restored = DiaryEntry.fromMap(entry.toMap());
    expect(restored.id, entry.id);
    expect(restored.title, entry.title);
    expect(restored.content, entry.content);
  });
}
