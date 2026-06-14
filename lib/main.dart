import 'package:borascan/app.dart';
import 'package:borascan/services/security_service.dart';
import 'package:borascan/services/temp_file_service.dart';
import 'package:cryptography_flutter/cryptography_flutter.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterCryptography.registerWith();
  await SecurityService.instance.initialize();
  await TempFileService.instance.cleanupOnStartup();
  runApp(const BoraScanApp());
}
