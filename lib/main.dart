import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShopGuardApp());
}

class ShopGuardApp extends StatelessWidget {
  const ShopGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShopGuard AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF020617),
      ),
      home: const ShopGuardWebViewScreen(),
    );
  }
}

class ShopGuardWebViewScreen extends StatefulWidget {
  const ShopGuardWebViewScreen({super.key});

  @override
  State<ShopGuardWebViewScreen> createState() => _ShopGuardWebViewScreenState();
}

class _ShopGuardWebViewScreenState extends State<ShopGuardWebViewScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF020617))
      ..loadFlutterAsset('assets/web/index.html');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: WebViewWidget(controller: _controller),
      ),
    );
  }
}
