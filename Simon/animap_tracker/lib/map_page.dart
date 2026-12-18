import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:webview_flutter/webview_flutter.dart';

import 'package:animap_tracker/config.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  WebViewController? _controller;

  @override
  void initState() {
    super.initState();
    _loadHtml();
  }

  Future<void> _loadHtml() async {
    final String fileHtml = await rootBundle.loadString('assets/html/map.html');
    final WebViewController controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // Sans baseUrl, aucun Referer n'est envoyé et OpenStreetMap bloque les tuiles
      ..loadHtmlString(
        fileHtml.replaceAll('__API_URL__', apiUrl),
        baseUrl: '$apiUrl/',
      );

    if (!mounted) return;
    setState(() {
      _controller = controller;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body:
        _controller == null
          ? Center(child: CircularProgressIndicator())
          : WebViewWidget(controller: _controller!),
    );
  }
}
