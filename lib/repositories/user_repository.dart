import '../database/app_database.dart';
import '../models/user_model.dart';

class UserRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<int> createUser(UserModel user) async {
    return _db.insert('users', user.toMap());
  }

  Future<UserModel?> getUserById(int id) async {
    final maps = await _db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return UserModel.fromMap(maps.first);
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final maps = await _db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.toLowerCase().trim()],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return UserModel.fromMap(maps.first);
  }

  Future<bool> emailExists(String email) async {
    final user = await getUserByEmail(email);
    return user != null;
  }

  Future<int> updateUser(UserModel user) async {
    return _db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  Future<int> deleteUser(int id) async {
    return _db.delete('users', where: 'id = ?', whereArgs: [id]);
  }
}
