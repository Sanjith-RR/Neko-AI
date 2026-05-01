import 'package:flutter/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  static const _channel = MethodChannel('com.example.neko/assistant');
  final Connectivity _connectivity = Connectivity();

  Future<bool> hasInternet() async {
    final results = await _connectivity.checkConnectivity();
    if (results.contains(ConnectivityResult.none)) return false;
    
    // Even if connected to WiFi, there might be no actual internet.
    // We could do a quick lookup, but for now we'll trust the OS state.
    return true;
  }

  Future<void> attemptRestoreConnectivity() async {
    // Attempt to turn on WiFi
    await _channel.invokeMethod('toggleWifi', {'enabled': true});
    
    // Also open data settings for mobile data (cannot toggle directly on modern Android)
    await _channel.invokeMethod('openDataSettings');
  }
}
