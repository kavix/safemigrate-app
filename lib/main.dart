import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const verdicts = <String>{
  'No red flags found',
  'Check these points',
  'High risk, do not pay or sign',
  'Could not verify',
};

class ApiClient {
  ApiClient({String? baseUrl})
      : baseUrl = (baseUrl ?? const String.fromEnvironment(
          'SAFEMIGRATE_API_URL',
          defaultValue: 'http://127.0.0.1:8000',
        )).replaceFirst(RegExp(r'/$'), '');

  final String baseUrl;

  Future<Map<String, dynamic>> chat({
    required String message,
    String? sessionId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/agent/chat'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'message': message,
        'session_id': sessionId,
        'user_id': 'flutter-user',
      }),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> fullCheck(String message) async {
    final response = await http.post(
      Uri.parse('$baseUrl/check/full'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({'message_text': message, 'channel': 'mobile', 'language': 'en'}),
    );
    return _decode(response);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final body = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Request failed (${response.statusCode})');
    }
    return Map<String, dynamic>.from(body as Map);
  }
}

class ChatMessage {
  ChatMessage(this.text, {required this.fromUser});
  final String text;
  final bool fromUser;
}

void main() => runApp(const SafeMigrateApp());

class SafeMigrateApp extends StatelessWidget {
  const SafeMigrateApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'SafeMigrate',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        home: const ChatPage(),
      );
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final api = ApiClient();
  final input = TextEditingController();
  final messages = <ChatMessage>[
    ChatMessage(
      'Hello. I can help you check a recruitment agency, job fee, or contract. Never share your passport or NIC number.',
      fromUser: false,
    ),
  ];
  String? sessionId;
  bool busy = false;

  List<String> get actions {
    final latest = messages.last.text.toLowerCase();
    if (latest.contains('1989') || latest.contains('emergency') || latest.contains('danger')) {
      return ['Call SLBFE 1989', 'Tell me what happened'];
    }
    if (latest.contains('agency')) return ['Check an agency', 'Check a job fee'];
    if (latest.contains('fee') || latest.contains('pay')) return ['Check a job fee', 'Run a full check'];
    return ['Check an agency', 'Check a job fee', 'Run a full check'];
  }

  Future<void> send([String? preset]) async {
    final text = (preset ?? input.text).trim();
    if (text.isEmpty || busy) return;
    input.clear();
    setState(() {
      messages.add(ChatMessage(text, fromUser: true));
      busy = true;
    });
    try {
      final result = await api.chat(message: text, sessionId: sessionId);
      sessionId = result['session_id'] as String? ?? sessionId;
      setState(() => messages.add(ChatMessage(
            result['reply'] as String? ?? 'I could not verify that request.',
            fromUser: false,
          )));
    } catch (error) {
      setState(() => messages.add(ChatMessage(
            'I could not reach SafeMigrate. Check your connection and try again.',
            fromUser: false,
          )));
    } finally {
      setState(() => busy = false);
    }
  }

  Future<void> runFullCheck() async {
    final text = input.text.trim().isNotEmpty
        ? input.text.trim()
        : messages.where((message) => message.fromUser).lastOrNull?.text ?? '';
    if (text.isEmpty) return;
    setState(() => busy = true);
    try {
      final result = await api.fullCheck(text);
      final verdict = result['verdict'] is Map ? result['verdict']['verdict'] : null;
      final safeVerdict = verdict is String && verdicts.contains(verdict) ? verdict : 'Could not verify';
      setState(() => messages.add(ChatMessage('Result: $safeVerdict\nPlease review the findings and source links returned by SafeMigrate.', fromUser: false)));
    } catch (_) {
      setState(() => messages.add(ChatMessage('The full check could not be completed. Please try again.', fromUser: false)));
    } finally {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('SafeMigrate'), actions: [
          IconButton(onPressed: () => setState(() => messages.clear()), icon: const Icon(Icons.refresh), tooltip: 'New chat'),
        ]),
        body: Column(children: [
          MaterialBanner(
            content: const Text('In danger or your passport is held? Call SLBFE 1989.'),
            leading: const Icon(Icons.warning_amber),
            actions: [TextButton(onPressed: () => send('I need urgent help. Please show official contacts.'), child: const Text('Get help'))],
          ),
          Expanded(child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: messages.length,
            itemBuilder: (context, index) => Align(
              alignment: messages[index].fromUser ? Alignment.centerRight : Alignment.centerLeft,
              child: Card(color: messages[index].fromUser ? Theme.of(context).colorScheme.primaryContainer : null, child: Padding(padding: const EdgeInsets.all(12), child: Text(messages[index].text))),
            ),
          )),
          if (!busy) SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(children: actions.map((action) => Padding(padding: const EdgeInsets.only(right: 8), child: ActionChip(label: Text(action), onPressed: action == 'Run a full check' ? runFullCheck : () => send(action)))).toList())),
          SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [Expanded(child: TextField(controller: input, textInputAction: TextInputAction.send, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: 'Ask about an agency, fee, or contract'))), IconButton(onPressed: busy ? null : send, icon: const Icon(Icons.send))]))),
        ]),
      );
}

extension<T> on Iterable<T> {
  T? get lastOrNull => isEmpty ? null : last;
}
