import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';
import 'app_theme.dart';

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
    final isDark = context.isDarkTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Asisten Mitra Kirim',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: context.themeText,
                      ),
                    ),
                    Text(
                      'Teman konsultasi bisnis UMKM',
                      style: TextStyle(color: context.themeMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: context.themeMint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'AI Pintar',
                  style: TextStyle(
                    color: context.themePrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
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
                    child: _TypingBubble(),
                  ),
                );
              }
              final message = _messages[index];
              return Align(
                alignment: message.fromUser
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .82,
                  ),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: message.fromUser
                        ? (isDark ? AppColors.darkPrimary : AppColors.teal)
                        : context.themeSurface,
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
                        : Border.all(color: context.themeLine),
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: message.fromUser
                          ? (isDark ? AppColors.darkBackground : Colors.white)
                          : context.themeText,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: [
              for (final prompt in [
                'Kurir terbaik ke Papua?',
                'Kenapa ongkir tinggi?',
                'Strategi subsidi',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ActionChip(
                    label: Text(prompt, style: const TextStyle(fontSize: 10)),
                    onPressed: () => _send(prompt),
                    backgroundColor: context.themeSurface,
                    side: BorderSide(color: context.themeLine),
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
                    backgroundColor: context.themePrimary,
                    foregroundColor: context.isDarkTheme
                        ? AppColors.darkBackground
                        : Colors.white,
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

class _ChatMessage {
  const _ChatMessage(this.text, this.fromUser);

  final String text;
  final bool fromUser;
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: context.themeSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.themeLine),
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
        decoration: const BoxDecoration(
          color: AppColors.teal,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
