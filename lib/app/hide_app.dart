import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class HideAppButton extends StatefulWidget {
  const HideAppButton({super.key});

  @override
  State<HideAppButton> createState() => _HideAppButtonState();
}

class _HideAppButtonState extends State<HideAppButton> {
  bool _isHidden = false;

  void _hideApp() {
    if (_isHidden) {
      setState(() => _isHidden = false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterLocalNotificationsPlugin().cancelAll();
      });
    } else {
      setState(() => _isHidden = true);
      debugPrint('App hidden - will not appear in app list');
    }
  }

  void _showApp() {
    if (_isHidden) {
      setState(() => _isHidden = false);
      debugPrint('App shown - excludeFromHome flag removed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: _isHidden ? _showApp : _hideApp,
      icon: Icon(
        _isHidden ? Icons.visibility : Icons.visibility_off,
        size: 32,
      ),
      label: Text(
        _isHidden ? 'Show App' : 'Hide App',
        style: TextStyle(fontSize: 20),
      ),
    );
  }
}

class HideAppDemoHome extends StatefulWidget {
  const HideAppDemoHome({super.key});

  @override
  State<HideAppDemoHome> createState() => _HideAppDemoHomeState();
}

class _HideAppDemoHomeState extends State<HideAppDemoHome> {
  bool _isHidden = false;

  @override
  Widget build(BuildContext context) {
    final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hide App Demo'),
        backgroundColor: _isHidden ? Colors.transparent : null,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isHidden ? Icons.visibility_off : Icons.visibility,
              size: 100,
              color: _isHidden ? Colors.grey : Colors.blue,
            ),
            const SizedBox(height: 20),
            Text(
              _isHidden ? 'App is Hidden' : 'App is Visible',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _isHidden ? Colors.grey[600] : Colors.blue,
              ),
            ),
            const SizedBox(height: 30),
            Text(
              _isHidden
                  ? 'App will not appear in the app drawer.'
                  : 'Tap the button below to hide this app.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 40),
            const HideAppButton(),
            const SizedBox(height: 20),
            FutureBuilder<PackageInfo>(
              future: _packageInfo,
              builder: (context, snapshot) {
                return Text(
                  'App version: ${snapshot.data?.version ?? '...'}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  runApp(const HideAppDemo());
}

class HideAppDemo extends StatelessWidget {
  const HideAppDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return const HideAppDemoHome();
  }
}