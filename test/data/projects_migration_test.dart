import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pauz/data/local/database.dart';

void main() {
  test('v2 database has a usable projects table', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db.insertProject(
      ProjectsCompanion.insert(
        id: 'p1',
        userId: 'u',
        name: 'Pauz',
        createdAt: 1,
        updatedAt: 1,
      ),
    );
    final got = await db.getProjectById('p1');
    expect(got?.name, 'Pauz');
    expect(got?.color, '#534AB7');
  });
}
