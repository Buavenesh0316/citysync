import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  List<Map<String, String>> _messages = [];
  List<Map<String, String>> _history = [];
  bool _loading = false;

  static const String baseUrl = 'https://citysync-backend-production-a401.up.railway.app';

  final suggestions = [
    '🚇 Chennai Metro routes',
    '🌤️ Chennai weather today',
    '🚌 Bus from T.Nagar to Airport',
    '🏖️ Best places in Chennai',
    '🍽️ Famous Chennai food',
  ];

  @override
  void dispose() { _ctrl.dispose(); _scroll.dispose(); super.dispose(); }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _loading) return;
    _ctrl.clear();

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _loading = true;
    });
    _scrollToBottom();

    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'message': text, 'history': _history.take(6).toList()}),
      ).timeout(const Duration(seconds: 20));

      final data = jsonDecode(res.body);
      final reply = data['reply'] ?? 'Sorry, I could not process that.';

      setState(() {
        _messages.add({'role': 'model', 'text': reply});
        _history.add({'role': 'user', 'text': text});
        _history.add({'role': 'model', 'text': reply});
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add({'role': 'model', 'text': '⚠️ Connection error. Please try again.'});
        _loading = false;
      });
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050810),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: SafeArea(
          child: Column(
            children: [

              // ── Header ──────────────────────────────────────
              Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
                decoration: const BoxDecoration(
                  color: Color(0xFF0D1220),
                  border: Border(bottom: BorderSide(color: Color(0xFF131928))),
                ),
                child: Row(children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(color: const Color(0xFF131928), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFF1C2A4A))),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)])),
                    child: const Center(child: Text('🤖', style: TextStyle(fontSize: 20))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Chennai AI Assistant', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                    Text('Powered by Groq · CitySync', style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11)),
                  ])),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF10D98C).withOpacity(0.08), border: Border.all(color: const Color(0xFF10D98C).withOpacity(0.2)), borderRadius: BorderRadius.circular(999)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(width: 5, height: 5, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF10D98C))),
                      const SizedBox(width: 4),
                      const Text('Online', style: TextStyle(color: Color(0xFF10D98C), fontSize: 9, fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ]),
              ),

              // ── Messages ─────────────────────────────────────
              Expanded(
                child: _messages.isEmpty
                    ? _buildWelcome()
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                        itemCount: _messages.length + (_loading ? 1 : 0),
                        itemBuilder: (ctx, i) {
                          if (i == _messages.length) return _buildTyping();
                          final msg = _messages[i];
                          return _buildBubble(msg['role']!, msg['text']!);
                        },
                      ),
              ),

              // ── Suggestions (only when no messages) ──────────
              if (_messages.isEmpty)
                _buildSuggestions(),

              // ── Input ─────────────────────────────────────────
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: const BoxDecoration(
                  color: Color(0xFF0D1220),
                  border: Border(top: BorderSide(color: Color(0xFF131928))),
                ),
                child: Row(children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF131928),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF1C2A4A)),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        maxLines: 3, minLines: 1,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _sendMessage,
                        decoration: InputDecoration(
                          hintText: 'Ask me about Chennai...',
                          hintStyle: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 13),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _sendMessage(_ctrl.text),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        gradient: LinearGradient(
                          colors: _loading
                              ? [const Color(0xFF1C2A4A), const Color(0xFF1C2A4A)]
                              : [const Color(0xFF2563EB), const Color(0xFF7C3AED)],
                        ),
                        boxShadow: _loading ? [] : [BoxShadow(color: const Color(0xFF2563EB).withOpacity(0.4), blurRadius: 12)],
                      ),
                      child: _loading
                          ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))
                          : const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('🤖', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          const Text("Hello! I'm CitySync\nAssistant",
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, height: 1.2),
              textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text('Ask me anything about Chennai — metro, buses, landmarks, weather & city services!',
              style: TextStyle(color: Colors.white.withOpacity(0.35), fontSize: 13, height: 1.5),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _buildSuggestions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Wrap(
        spacing: 8, runSpacing: 8,
        children: suggestions.map((s) => GestureDetector(
          onTap: () => _sendMessage(s),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF131928),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFF1C2A4A)),
            ),
            child: Text(s, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12)),
          ),
        )).toList(),
      ),
    );
  }

  Widget _buildBubble(String role, String text) {
    final isUser = role == 'user';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)])),
              child: const Center(child: Text('🤖', style: TextStyle(fontSize: 14))),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser ? null : const Color(0xFF131928),
                gradient: isUser ? const LinearGradient(colors: [Color(0xFF1D4ED8), Color(0xFF7C3AED)]) : null,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16),
                ),
                border: isUser ? null : Border.all(color: const Color(0xFF1C2A4A)),
              ),
              child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5)),
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(color: const Color(0xFF131928), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF1C2A4A))),
              child: Center(child: Text('👤', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14))),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTyping() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)])),
            child: const Center(child: Text('🤖', style: TextStyle(fontSize: 14))),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(color: const Color(0xFF131928), borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16), bottomRight: Radius.circular(16), bottomLeft: Radius.circular(4)), border: Border.all(color: const Color(0xFF1C2A4A))),
            child: Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) =>
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 600 + i * 200),
                builder: (_, v, __) => Container(
                  margin: EdgeInsets.only(right: i < 2 ? 4 : 0),
                  width: 7, height: 7,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.2 + 0.5 * v)),
                ),
              ),
            )),
          ),
        ],
      ),
    );
  }
}