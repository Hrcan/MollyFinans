import 'dart:io';
import '../domain/models.dart';
import 'app_store.dart';

/// Veriyi tek JSON dosyasında tutar ve son sağlam kopyayı yanında saklar.
class FileAppStore implements AppStore {
  FileAppStore(this.directory);
  final Directory directory;

  Future<void> _queue = Future.value();

  File _file(String name) => File('${directory.path}/$name');
  File get _main => _file('data.json');
  File get _previous => _file('data.previous.json');

  Future<AppData?> _read(File file) async =>
      await file.exists() ? decodeBackup(await _readText(file)) : null;

  Future<String> _readText(File file) async {
    try {
      return await file.readAsString();
    } on FileSystemException {
      throw const BackupFormatException('Dosya okunamadı');
    }
  }

  @override
  Future<AppData> load() async {
    BackupFormatException? failure;
    for (final file in [_main, _previous]) {
      try {
        final data = await _read(file);
        if (data != null) return data;
      } on BackupFormatException catch (e) {
        failure = e;
      }
    }
    if (failure != null) throw failure;
    return AppData();
  }

  /// Kayıtlar sıraya girer; önce geçici dosya yazılır, sonra yerine taşınır.
  @override
  Future<void> save(AppData data) {
    final text = encodeBackup(data);
    final result = _queue.then((_) => _write(text));
    _queue = result.catchError((_) {});
    return result;
  }

  Future<void> _write(String text) async {
    final temp = _file('data.tmp');
    await temp.writeAsString(text, flush: true);
    if (await _isValid(_main)) await _main.rename(_previous.path);
    await temp.rename(_main.path);
  }

  Future<bool> _isValid(File file) async {
    try {
      return await _read(file) != null;
    } on BackupFormatException {
      return false;
    }
  }
}
