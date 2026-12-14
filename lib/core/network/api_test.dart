import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ApiTestScreen extends StatefulWidget {
  const ApiTestScreen({super.key});

  @override
  State<ApiTestScreen> createState() => _ApiTestScreenState();
}

class _ApiTestScreenState extends State<ApiTestScreen> {
  String result = 'Testing connection...';

  @override
  void initState() {
    super.initState();
    testConnection();
  }

  Future<void> testConnection() async {
    try {
      final response = await http
          .get(
            Uri.parse(
              'http://10.0.2.2:8000/api/User/auth/me',
            ),
          )
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      setState(() {
        result = 'HTTP ${response.statusCode}\n${response.body}';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        result = 'Connection failed:\n$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Connection Test')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SelectableText(result),
        ),
      ),
    );
  }
}