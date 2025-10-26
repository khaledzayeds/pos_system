import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'database/hive_service.dart';
import 'adapters/product_adapter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Hive
  await HiveService.init();

  // تسجيل Adapters
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(ProductAdapter());
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Prosto POS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
      ),
      home: const TestScreen(),
    );
  }
}

// شاشة اختبار مؤقتة
class TestScreen extends Scaffold {
  const TestScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hive Test'),
      ),
      body: Center(
        child: Text(
          'Hive initialized successfully! ✅',
          style: TextStyle(fontSize: 24, color: Colors.green),
        ),
      ),
    );
  }
}
