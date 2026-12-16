import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/session_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';

class OfferChatScreen extends StatefulWidget {
  final int offerId;
  final String offerTitle;
  final String otherPartyName;
  final String otherPartyPhone;

  const OfferChatScreen({
    super.key,
    required this.offerId,
    required this.offerTitle,
    required this.otherPartyName,
    required this.otherPartyPhone,
  });

  @override
  State<OfferChatScreen> createState() => _OfferChatScreenState();
}

class _OfferChatScreenState extends State<OfferChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  List<dynamic> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  Map<String, dynamic>? _currentUser;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadUserAndMessages();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _fetchMessages());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadUserAndMessages() async {
    _currentUser = await SessionService.getUser();
    await _fetchMessages();
  }

  Future<void> _fetchMessages() async {
    try {
      final res = await ApiClient.get('/car-offers/${widget.offerId}/messages');
      if (res.statusCode == 200 && res.data['data'] != null && mounted) {
        setState(() {
          _messages = List<dynamic>.from(res.data['data']);
          _isLoading = false;
        });
        _scrollToBottom();
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;

    _msgController.clear();
    setState(() => _isSending = true);

    try {
      final res = await ApiClient.post('/car-offers/${widget.offerId}/messages', data: {
        'message': text,
      });
      if ((res.statusCode == 200 || res.statusCode == 201) && res.data['data'] != null && mounted) {
        setState(() {
          _messages.add(res.data['data']);
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        _msgController.text = text;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e, 'تعذر إرسال الرسالة')), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceElevated,
        elevation: 0,
        title: Column(
          children: [
            Text(
              widget.otherPartyName,
              style: GoogleFonts.cairo(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            Text(
              widget.offerTitle,
              style: GoogleFonts.cairo(
                color: AppColors.accent,
                fontSize: 11,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone_rounded, color: Colors.greenAccent),
            tooltip: 'اتصال هاتف',
            onPressed: () => AppHelpers.callPhone(context, widget.otherPartyPhone),
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner Info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: AppColors.surfaceLight,
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, color: Colors.greenAccent, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'محادثة مباشرة وموثقة بين المشتري ومقدم عرض السيارة',
                    style: GoogleFonts.cairo(color: Colors.white70, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),

          // Messages List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isMe = (_currentUser?['id'] != null && msg['sender_id'] == _currentUser!['id']) ||
                          msg['sender_name'] == _currentUser?['name'];

                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.76,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isMe ? AppColors.accent : AppColors.surfaceElevated,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: Radius.circular(isMe ? 16 : 4),
                              bottomRight: Radius.circular(isMe ? 4 : 16),
                            ),
                            border: Border.all(
                              color: isMe ? AppColors.accent : AppColors.borderLight,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              if (!isMe)
                                Text(
                                  msg['sender_name'] ?? 'مستخدم',
                                  style: GoogleFonts.cairo(
                                    color: Colors.white54,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              Text(
                                msg['message'] ?? '',
                                style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Input Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.surfaceElevated,
              border: Border(top: BorderSide(color: AppColors.borderLight, width: 1)),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      style: GoogleFonts.cairo(color: Colors.white, fontSize: 13.5),
                      decoration: InputDecoration(
                        hintText: 'اكتب رسالتك واستفسارك عن السيارة...',
                        hintStyle: GoogleFonts.cairo(color: Colors.white38, fontSize: 12.5),
                        filled: true,
                        fillColor: AppColors.surfaceLight,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
