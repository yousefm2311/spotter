import 'package:flutter/material.dart';
import 'package:spotter/src/app.dart';
import 'package:spotter/src/core/config/app_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final bootstrap = await AppBootstrap.initialize();
  runApp(SpotterApp(bootstrap: bootstrap));
}
