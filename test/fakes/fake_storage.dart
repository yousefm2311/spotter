import 'dart:async';

import 'package:spotter/src/core/storage/app_storage.dart';

final class FakeLocalStorage implements AppLocalStorage {
  final _values = <String, Object>{};
  Completer<void>? readGate;
  bool throwOnRead = false;
  bool throwOnWrite = false;
  int writeStringCalls = 0;

  void setString(String key, String value) {
    _values[key] = value;
  }

  @override
  Future<bool> readBool(String key) async {
    await _waitForReadGate();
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
    await _waitForReadGate();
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
    writeStringCalls++;
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (throwOnWrite) {
      throw StateError('write failed');
    }
    _values.remove(key);
  }

  Future<void> _waitForReadGate() async {
    final gate = readGate;
    if (gate != null && !gate.isCompleted) {
      await gate.future;
    }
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
