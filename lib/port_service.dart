import 'package:flutter/services.dart';

class PortServiceHelper {
  static const platform = MethodChannel(
    'com.example.phone_mirror_app/port_service',
  );

  static Future<bool> startService() async {
    try {
      final result = await platform.invokeMethod('startService');
      return result as bool;
    } on PlatformException catch (e) {
      print("Failed to start service: ${e.message}");
      return false;
    }
  }

  static Future<bool> stopService() async {
    try {
      final result = await platform.invokeMethod('stopService');
      return result as bool;
    } on PlatformException catch (e) {
      print("Failed to stop service: ${e.message}");
      return false;
    }
  }

  static Future<bool> isServiceRunning() async {
    try {
      final result = await platform.invokeMethod('isServiceRunning');
      return result as bool;
    } on PlatformException catch (e) {
      print("Failed to check service status: ${e.message}");
      return false;
    }
  }

  static Future<String?> getIpAddress() async {
    try {
      final result = await platform.invokeMethod('getIpAddress');
      return result as String?;
    } on PlatformException catch (e) {
      print("Failed to get IP address: ${e.message}");
      return null;
    }
  }
}
