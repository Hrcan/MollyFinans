/// Verinin saklanması ve yedek dosyası biçimi.
library;

import 'dart:convert';
import '../domain/models.dart';

/// Dosya okunabiliyor ama içeriği geçerli bir MollyFinans verisi değil.
class BackupFormatException implements Exception {
  const BackupFormatException(this.reason);
  final String reason;
  @override
  String toString() => reason;
}

abstract class AppStore {
  Future<AppData> load();
  Future<void> save(AppData data);
}

/// Testler ve tarayıcı önizlemesi için; kapanınca veri silinir.
class MemoryAppStore implements AppStore {
  MemoryAppStore([AppData? initial]) : data = initial ?? AppData();
  AppData data;
  @override
  Future<AppData> load() async => data;
  @override
  Future<void> save(AppData value) async => data = value;
}

String encodeBackup(AppData data) => jsonEncode(data.toJson());

AppData decodeBackup(String text) {
  try {
    return AppData.fromJson(jsonDecode(text) as Map<String, dynamic>);
  } on FormatException catch (e) {
    throw BackupFormatException(e.message);
  } on TypeError {
    throw const BackupFormatException('Dosyada eksik veya hatalı alan var');
  } on ArgumentError {
    throw const BackupFormatException('Dosyada tanınmayan bir değer var');
  }
}
