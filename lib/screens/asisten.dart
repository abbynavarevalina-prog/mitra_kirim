import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'package:mitra_kirim/services/api_service.dart';
import 'package:mitra_kirim/theme/app_theme.dart';

const _quickPrompts = [
  'Kurir terbaik ke Papua?',
  'Kenapa churn tinggi?',
  'Strategi subsidi ongkir 3T',
  'Kurir termurah untuk rute saya?',
  'Bagaimana cara menghitung ongkir?',
  'Cara mengurangi risiko paket terlambat?',
  'Tips menurunkan pelanggan churn?',
  'Strategi promo untuk pelanggan baru?',
  'Bagaimana meningkatkan rating toko?',
  'Tips kemasan aman untuk produk?',
];

class AsistenPage extends StatefulWidget {
  const AsistenPage({super.key});

  @override
  State<AsistenPage> createState() => _AsistenPageState();
}

class _AsistenPageState extends State<AsistenPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _isLoading = false;
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      'Halo! Ada yang bisa dibantu seputar ongkir, kurir, atau bisnis tokomu?',
      false,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? suggestion]) async {
    final text = (suggestion ?? _controller.text).trim();
    if (text.isEmpty || _isLoading) return;
    setState(() {
      _messages.add(_ChatMessage(text, true));
      _controller.clear();
      _isLoading = true;
    });
    _scrollToBottom();

    String reply;
    try {
      final res = await ApiService.chat(text);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        reply = body['jawaban']?.toString() ?? 'Maaf, jawaban kosong.';
      } else {
        reply = _errorMessage(res);
      }
    } catch (_) {
      reply = 'Tidak bisa terhubung ke server. Periksa koneksi & coba lagi.';
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _messages.add(_ChatMessage(reply, false));
    });
    _scrollToBottom();
  }

  String _errorMessage(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      final detail = body['detail'];
      if (detail is String) return detail;
    } catch (_) {}
    if (res.statusCode == 401) return 'Sesi berakhir, silakan login ulang.';
    return 'Asisten sedang tidak tersedia (kode ${res.statusCode}). Coba lagi nanti.';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: _AssistantHeader(),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _messages.length + (_isLoading ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= _messages.length) {
                return const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(right: 7),
                          child: _AssistantAvatar(size: 30),
                        ),
                        _TypingBubble(),
                      ],
                    ),
                  ),
                );
              }
              final message = _messages[index];
              final p = context.palette;
              final bubble = Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .78,
                ),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: message.fromUser ? p.buttonTeal : p.surface,
                  borderRadius: BorderRadius.circular(18).copyWith(
                    bottomRight: message.fromUser
                        ? const Radius.circular(5)
                        : null,
                    bottomLeft: message.fromUser
                        ? null
                        : const Radius.circular(5),
                  ),
                  border: message.fromUser
                      ? null
                      : Border.all(color: p.line),
                  boxShadow: message.fromUser
                      ? null
                      : [
                          BoxShadow(
                            color: p.shadow,
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                ),
                child: Text(
                  message.text,
                  style: TextStyle(
                    color: message.fromUser ? Colors.white : p.ink,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              );
              return Align(
                alignment: message.fromUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: message.fromUser
                    ? bubble
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 10, right: 7),
                            child: _AssistantAvatar(size: 30),
                          ),
                          Flexible(child: bubble),
                        ],
                      ),
              );
            },
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            key: const ValueKey('assistant-quick-prompts'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: [
              for (final prompt in _quickPrompts)
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ActionChip(
                    label: Text(
                      prompt,
                      style: TextStyle(fontSize: 10, color: context.palette.ink),
                    ),
                    onPressed: () => _send(prompt),
                    backgroundColor: context.palette.surface,
                    side: BorderSide(color: context.palette.line),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 9),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'Tanya soal ongkir, kurir, atau bisnis...',
                      prefixIcon: Icon(Icons.chat_bubble_outline, size: 18),
                      contentPadding: EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isLoading ? null : _send,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  style: IconButton.styleFrom(
                    backgroundColor: context.palette.buttonTeal,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AssistantHeader extends StatefulWidget {
  const _AssistantHeader();

  @override
  State<_AssistantHeader> createState() => _AssistantHeaderState();
}

class _AssistantHeaderState extends State<_AssistantHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: p.isDark
              ? const [Color(0xFF1F2D2B), Color(0xFF243432)]
              : const [Color(0xFFFFF1F0), Color(0xFFFFFCF6)],
        ),
        border: Border.all(
          color: p.isDark ? p.line : const Color(0xFFF0DDD7),
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              final wave = math.sin(_animation.value * math.pi * 2);
              return Transform.translate(
                offset: Offset(0, wave * 2.2),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: p.surface,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.surface, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: p.teal.withValues(
                              alpha: .10 + ((wave + 1) * .04),
                            ),
                            blurRadius: 10 + ((wave + 1) * 2),
                          ),
                        ],
                      ),
                      child: const _AssistantAvatar(size: 58),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 1,
                      child: Container(
                        width: 15,
                        height: 15,
                        decoration: BoxDecoration(
                          color: p.teal,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.surface, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Asisten Mitra Kirim',
                  style: TextStyle(
                    color: p.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Aktif • Berbasis 5.000 data transaksi UMKM',
                  style: TextStyle(
                    color: p.teal,
                    fontSize: 11,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: p.surface.withValues(alpha: .88),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: p.isDark ? p.line : const Color(0xFFF0DDD7),
              ),
            ),
            child: Text(
              'AI Pintar',
              style: TextStyle(
                color: p.teal,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AssistantAvatar extends StatelessWidget {
  const _AssistantAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/images/robot.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        semanticLabel: 'Avatar Asisten Mitra Kirim',
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage(this.text, this.fromUser);

  final String text;
  final bool fromUser;
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Dot(duration: 800),
          const SizedBox(width: 4),
          _Dot(duration: 1000),
          const SizedBox(width: 4),
          _Dot(duration: 1200),
        ],
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  const _Dot({required this.duration});

  final int duration;

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.duration),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 1.0).animate(_controller),
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: context.palette.teal,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
