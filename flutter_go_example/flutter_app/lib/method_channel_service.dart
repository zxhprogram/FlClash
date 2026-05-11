import 'package:flutter/services.dart';

class MethodChannelService {
  static const MethodChannel _channel = MethodChannel('com.example.flutter_go_example/method_channel');

  static Future<int> add(int a, int b) async {
    final result = await _channel.invokeMethod<int>('add', {'a': a, 'b': b});
    return result ?? 0;
  }

  static Future<int> subtract(int a, int b) async {
    final result = await _channel.invokeMethod<int>('subtract', {'a': a, 'b': b});
    return result ?? 0;
  }

  static Future<int> multiply(int a, int b) async {
    final result = await _channel.invokeMethod<int>('multiply', {'a': a, 'b': b});
    return result ?? 0;
  }

  static Future<double> divide(int a, int b) async {
    final result = await _channel.invokeMethod<double>('divide', {'a': a, 'b': b});
    return result ?? 0.0;
  }

  static Future<String> concat(String a, String b) async {
    final result = await _channel.invokeMethod<String>('concat', {'a': a, 'b': b});
    return result ?? '';
  }

  static Future<String> getPlatformVersion() async {
    final result = await _channel.invokeMethod<String>('getPlatformVersion');
    return result ?? 'Unknown';
  }
}
