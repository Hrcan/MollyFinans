import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'data/app_store.dart';
import 'data/file_app_store.dart';
import 'demo_data.dart';
import 'state/app_controller.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tarayıcı sürümü yalnızca önizlemedir: örnek veri gösterir, kayıt tutmaz.
  final AppStore store = kIsWeb
      ? MemoryAppStore(demoData(DateTime.now()))
      : FileAppStore(await getApplicationSupportDirectory());
  final controller = AppController(store);
  runApp(MollyFinansApp(controller: controller));
  await controller.load();
}
