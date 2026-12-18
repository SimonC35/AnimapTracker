import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'package:animap_tracker/config.dart';
import 'package:animap_tracker/app_state.dart';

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
    // Premier animal seulement, en attendant la nouvelle carte (étape 2)
    final state = context.read<AppState>();
    final points = !demoMode || state.animals.isEmpty
        ? null
        : [
            for (final p in state.positionsOf(state.animals.first.id).reversed)
              p.toApi(),
          ];
    final String fileHtml = await rootBundle.loadString('assets/html/map.html');
    final WebViewController controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      // Sans baseUrl, aucun Referer n'est envoyé et OpenStreetMap bloque les tuiles
      ..loadHtmlString(
        fileHtml
            .replaceAll('__API_URL__', apiUrl)
            .replaceAll('__DEMO_POINTS__', jsonEncode(points)),
        baseUrl: demoMode ? 'http://animap-tracker.localhost/' : '$apiUrl/',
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
