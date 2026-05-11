import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'method_channel_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Go Example',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _hostController = TextEditingController(text: 'localhost');
  final TextEditingController _portController = TextEditingController(text: '8080');
  final TextEditingController _aController = TextEditingController(text: '10');
  final TextEditingController _bController = TextEditingController(text: '5');
  final TextEditingController _strAController = TextEditingController(text: 'Hello');
  final TextEditingController _strBController = TextEditingController(text: 'World');

  String _result = '';
  bool _isConnected = false;
  Socket? _socket;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      setState(() {
        _result = 'Web 平台不支持直接连接 Socket，请使用其他方式';
      });
    }
  }

  @override
  void dispose() {
    _socket?.destroy();
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _hostController.dispose();
    _portController.dispose();
    _aController.dispose();
    _bController.dispose();
    _strAController.dispose();
    _strBController.dispose();
  }

  Future<void> _connect() async {
    if (kIsWeb) {
      setState(() {
        _result = 'Web 平台不支持直接连接 Socket';
      });
      return;
    }

    try {
      final host = _hostController.text;
      final port = int.parse(_portController.text);

      _socket = await Socket.connect(host, port);
      setState(() {
        _isConnected = true;
        _result = '已连接到 Go 服务器 ($host:$port)';
      });
    } catch (e) {
      setState(() {
        _isConnected = false;
        _result = '连接失败: $e';
      });
    }
  }

  void _disconnect() {
    _socket?.destroy();
    _socket = null;
    setState(() {
      _isConnected = false;
      _result = '已断开连接';
    });
  }

  Future<void> _sendRequest(String method, Map<String, dynamic> args) async {
    if (_socket == null || !_isConnected) {
      setState(() {
        _result = '请先连接服务器';
      });
      return;
    }

    try {
      final request = {
        'method': method,
        'args': jsonEncode(args),
      };

      _socket!.write(jsonEncode(request));
      _socket!.writeln();

      await Future.delayed(const Duration(milliseconds: 100));

      final response = await _socket!.first;
      final responseData = jsonDecode(utf8.decode(response)) as Map<String, dynamic>;

      setState(() {
        if (responseData['success'] == true) {
          _result = '结果: ${responseData['result']}';
        } else {
          _result = '错误: ${responseData['error']}';
        }
      });
    } catch (e) {
      setState(() {
        _result = '请求失败: $e';
      });
    }
  }

  void _add() {
    final a = double.tryParse(_aController.text) ?? 0;
    final b = double.tryParse(_bController.text) ?? 0;
    _sendRequest('add', {'a': a, 'b': b});
  }

  void _subtract() {
    final a = double.tryParse(_aController.text) ?? 0;
    final b = double.tryParse(_bController.text) ?? 0;
    _sendRequest('subtract', {'a': a, 'b': b});
  }

  void _multiply() {
    final a = double.tryParse(_aController.text) ?? 0;
    final b = double.tryParse(_bController.text) ?? 0;
    _sendRequest('multiply', {'a': a, 'b': b});
  }

  void _divide() {
    final a = double.tryParse(_aController.text) ?? 0;
    final b = double.tryParse(_bController.text) ?? 0;
    _sendRequest('divide', {'a': a, 'b': b});
  }

  void _concat() {
    final a = _strAController.text;
    final b = _strBController.text;
    _sendRequest('concat', {'a': a, 'b': b});
  }

  Future<void> _methodChannelAdd() async {
    try {
      final a = int.tryParse(_aController.text) ?? 0;
      final b = int.tryParse(_bController.text) ?? 0;
      final result = await MethodChannelService.add(a, b);
      setState(() {
        _result = 'MethodChannel 结果: $result';
      });
    } catch (e) {
      setState(() {
        _result = 'MethodChannel 错误: $e';
      });
    }
  }

  Future<void> _methodChannelDivide() async {
    try {
      final a = int.tryParse(_aController.text) ?? 0;
      final b = int.tryParse(_bController.text) ?? 0;
      final result = await MethodChannelService.divide(a, b);
      setState(() {
        _result = 'MethodChannel 结果: $result';
      });
    } catch (e) {
      setState(() {
        _result = 'MethodChannel 错误: $e';
      });
    }
  }

  Future<void> _methodChannelConcat() async {
    try {
      final result = await MethodChannelService.concat(_strAController.text, _strBController.text);
      setState(() {
        _result = 'MethodChannel 结果: $result';
      });
    } catch (e) {
      setState(() {
        _result = 'MethodChannel 错误: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flutter 调用 Go 示例'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('服务器连接 (Socket 方式)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _isConnected ? Colors.green : Colors.grey,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _isConnected ? '已连接' : '未连接',
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _hostController,
                            decoration: const InputDecoration(
                              labelText: '主机',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _portController,
                            decoration: const InputDecoration(
                              labelText: '端口',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isConnected || kIsWeb ? null : _connect,
                            icon: const Icon(Icons.link),
                            label: const Text('连接'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isConnected ? _disconnect : null,
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            icon: const Icon(Icons.link_off),
                            label: const Text('断开'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('数学运算', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _aController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'A',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('操作', style: TextStyle(fontSize: 18)),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _bController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'B',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: _add,
                          icon: const Icon(Icons.add),
                          label: const Text('Socket 加'),
                        ),
                        ElevatedButton.icon(
                          onPressed: _subtract,
                          icon: const Icon(Icons.remove),
                          label: const Text('Socket 减'),
                        ),
                        ElevatedButton.icon(
                          onPressed: _multiply,
                          icon: const Icon(Icons.close),
                          label: const Text('Socket 乘'),
                        ),
                        ElevatedButton.icon(
                          onPressed: _divide,
                          icon: const Icon(Icons.safety_divider),
                          label: const Text('Socket 除'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('MethodChannel 方式 (仅 Android)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _aController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'A',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('+', style: TextStyle(fontSize: 18)),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _bController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'B',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _methodChannelAdd,
                      icon: const Icon(Icons.android),
                      label: const Text('MethodChannel 加法'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _methodChannelDivide,
                      icon: const Icon(Icons.android),
                      label: const Text('MethodChannel 除法'),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _strAController,
                            decoration: const InputDecoration(
                              labelText: '字符串 A',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 8),
                          child: Text('+', style: TextStyle(fontSize: 18)),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _strBController,
                            decoration: const InputDecoration(
                              labelText: '字符串 B',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _methodChannelConcat,
                      icon: const Icon(Icons.android),
                      label: const Text('MethodChannel 字符串连接'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('返回结果', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _result.isEmpty ? '等待操作...' : _result,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          color: _result.contains('错误') ? Colors.red : Colors.black,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('说明', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text('1. 首先启动 Go 后端服务'),
                    Text('2. 在此应用中输入服务器地址并连接'),
                    Text('3. 输入数字 A 和 B，点击运算按钮'),
                    Text('4. 结果将显示在下方'),
                    SizedBox(height: 8),
                    Text('启动 Go 服务器:', style: TextStyle(fontWeight: FontWeight.bold)),
                    SelectableText(
                      'cd go_backend\ngo run main.go',
                      style: TextStyle(fontFamily: 'monospace'),
                    ),
                    SizedBox(height: 8),
                    Text('MethodChannel 方式:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Android: MainActivity.kt 直接处理 MethodChannel 调用'),
                    Text('Desktop: 需要通过进程间通信 (IPC) 实现'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
