import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const OrbitApp());

const crimson = Color(0xFFFF2448);
const panel = Color(0xFF111114);

class OrbitApp extends StatelessWidget {
  const OrbitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ORBIT THEME STUDIO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: crimson,
          surface: panel,
          secondary: Color(0xFFC5C7CE),
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF34343A)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF34343A)),
          ),
        ),
      ),
      home: const OrbitHome(),
    );
  }
}

class OrbitHome extends StatefulWidget {
  const OrbitHome({super.key});

  @override
  State<OrbitHome> createState() => _OrbitHomeState();
}

class _OrbitHomeState extends State<OrbitHome> {
  final address = TextEditingController(text: 'http://127.0.0.1:8000');
  WebViewController? browser;
  String? error;

  void connect() {
    final uri = Uri.tryParse(address.text.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty ||
        !{'http', 'https'}.contains(uri.scheme)) {
      setState(() => error = 'Enter a valid local studio URL.');
      return;
    }
    setState(() {
      error = null;
      browser = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(
          onWebResourceError: (e) {
            if (e.isForMainFrame ?? false) {
              setState(() => error = 'Cannot reach the studio. Start the ORBIT/PS4 theme server and check the address.');
            }
          },
        ))
        ..loadRequest(uri);
    });
  }

  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Row(children: [
          Icon(Icons.blur_on, color: crimson),
          SizedBox(width: 9),
          Text('ORBIT', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
          SizedBox(width: 7),
          Text('THEME STUDIO', style: TextStyle(color: Color(0xFFC5C7CE), fontSize: 12, letterSpacing: 1)),
        ]),
      ),
      body: Column(children: [
        if (browser == null) ...[
          const SizedBox(height: 24),
          const Icon(Icons.album_outlined, color: crimson, size: 58),
          const SizedBox(height: 12),
          const Text('YOUR THEMES. YOUR ORBIT.', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const Padding(
            padding: EdgeInsets.all(18),
            child: Text('Connect to the theme studio running on this phone or another device on your trusted Wi-Fi network.',
              textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: TextField(
              controller: address,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Studio address', hintText: 'http://127.0.0.1:8000'),
            ),
          ),
          if (error != null) Padding(
            padding: const EdgeInsets.all(14),
            child: Text(error!, style: const TextStyle(color: crimson)),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: connect,
              icon: const Icon(Icons.rocket_launch),
              label: const Text('OPEN THEME STUDIO'),
              style: FilledButton.styleFrom(backgroundColor: crimson, foregroundColor: Colors.white, padding: const EdgeInsets.all(16)),
            )),
          ),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.all(18),
            child: Text('ANDROID COMPANION • PS4 THEME WORKSPACE', style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 1)),
          ),
        ] else ...[
          Expanded(child: WebViewWidget(controller: browser!)),
          SafeArea(child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            IconButton(onPressed: () => browser?.goBack(), icon: const Icon(Icons.arrow_back)),
            IconButton(onPressed: () => browser?.reload(), icon: const Icon(Icons.refresh, color: crimson)),
            IconButton(onPressed: () => setState(() => browser = null), icon: const Icon(Icons.home_outlined)),
          ])),
        ],
      ]),
    );
  }
}
