import 'package:spotter/src/core/storage/app_storage.dart';

final class FakeLocalStorage implements AppLocalStorage {
  final _values = <String, Object>{};
  bool throwOnRead = false;
  bool throwOnWrite = false;

  void setString(String key, String value) {
    _values[key] = value;
  }

  @override
  Future<bool> readBool(String key) async {
    if (throwOnRead) {
      throw StateError('read failed');
    }
    return (_values[key] as bool?) ?? false;
  }

  @override
  Future<void> writeBool(String key, bool value) async {
    if (throwOnWrite) {
      throw StateError('write failed');
    }
    _values[key] = value;
  }

  @override
  Future<String?> readString(String key) async {
    if (throwOnRead) {
      throw StateError('read failed');
    }
    return _values[key] as String?;
  }

  @override
  Future<void> writeString(String key, String value) async {
    if (throwOnWrite) {
      throw StateError('write failed');
    }
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (throwOnWrite) {
      throw StateError('write failed');
    }
    _values.remove(key);
  }
}

final class FakeSecureStorage implements SecureKeyValueStorage {
  final _values = <String, String>{};

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _values.clear();
  }

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}
