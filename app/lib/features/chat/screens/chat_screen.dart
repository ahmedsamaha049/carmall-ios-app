import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/session_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_helpers.dart';

class ChatScreen extends StatefulWidget {
  final String sellerName;
  final dynamic sellerId;
  final dynamic vehicleId;
  final String? sellerPhone;

  const ChatScreen({
    super.key,
    required this.sellerName,
    this.sellerId,
    this.vehicleId,
    this.sellerPhone,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> _messages = [];
  dynamic _conversationId;
  dynamic _currentUserId;
  bool _isLoading = true;
  bool _isSending = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _initConversation();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initConversation() async {
    final user = await SessionService.getUser();
    _currentUserId = user?['id'];

    if (!await SessionService.isLoggedIn()) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final res = await ApiClient.post('/conversations/start', data: {
        if (widget.sellerId != null) 'seller_id': widget.sellerId,
        if (widget.vehicleId != null) 'vehicle_id': widget.vehicleId,
      });

      if (res.statusCode == 200 && res.data['data'] != null && mounted) {
        final conv = res.data['data'];
        _conversationId = conv['id'];
        final rawMsgs = conv['messages'] as List? ?? [];
        setState(() {
          _messages = rawMsgs.map((m) => Map<String, dynamic>.from(m)).toList();
          _isLoading = false;
        });
        _scrollToBottom();
        _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _fetchMessages());
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchMessages() async {
    if (_conversationId == null) return;
    try {
      final res = await ApiClient.get('/conversations/$_conversationId/messages');
      if (res.statusCode == 200 && res.data['data'] is List && mounted) {
        setState(() {
          _messages = (res.data['data'] as List).map((m) => Map<String, dynamic>.from(m)).toList();
        });
      }
    } catch (_) {}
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

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    if (_conversationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تسجيل الدخول أولاً لإرسال الرسائل'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      final res = await ApiClient.post('/conversations/$_conversationId/messages', data: {
        'body': text,
      });
      if ((res.statusCode == 200 || res.statusCode == 201) && res.data['data'] != null && mounted) {
        setState(() {
          _messages.add(Map<String, dynamic>.from(res.data['data']));
          _isSending = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSending = false);
        _messageController.text = text;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppHelpers.extractErrorMessage(e, 'تعذر إرسال الرسالة')), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: Text(widget.sellerName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.phone, color: Colors.greenAccent),
            onPressed: () => AppHelpers.callPhone(context, widget.sellerPhone),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white70),
            color: const Color(0xFF1E232E),
            onSelected: (value) async {
              if (value == 'report') {
                await AppHelpers.showReportDialog(
                  context,
                  vehicleId: widget.vehicleId is int ? widget.vehicleId : int.tryParse('${widget.vehicleId ?? ''}'),
                  reportedUserId: widget.sellerId is int ? widget.sellerId : int.tryParse('${widget.sellerId ?? ''}'),
                  targetLabel: 'المحادثة مع ${widget.sellerName}',
                );
              } else if (value == 'block') {
                final sId = widget.sellerId is int ? widget.sellerId : int.tryParse('${widget.sellerId ?? ''}');
                if (sId != null) {
                  final blocked = await AppHelpers.blockUser(context, sId, widget.sellerName);
                  if (blocked && context.mounted) {
                    Navigator.pop(context);
                  }
                }
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.flag_outlined, color: Colors.orangeAccent, size: 18),
                    SizedBox(width: 8),
                    Text('إبلاغ عن إساءة', style: TextStyle(color: Colors.white, fontSize: 13)),
                  ],
                ),
              ),
              if (widget.sellerId != null)
                const PopupMenuItem(
                  value: 'block',
                  child: Row(
                    children: [
                      Icon(Icons.block, color: Colors.redAccent, size: 18),
                      SizedBox(width: 8),
                      Text('حظر المستخدم', style: TextStyle(color: Colors.white, fontSize: 13)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _messages.isEmpty
                    ? const Center(
                        child: Text('ابدأ المحادثة مع البائع الآن...', style: TextStyle(color: Colors.white54)),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = _currentUserId != null && msg['sender_id'] == _currentUserId;
                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: isMe ? AppColors.accent : AppColors.surfaceDark,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(isMe ? 16 : 0),
                                  bottomRight: Radius.circular(isMe ? 0 : 16),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    msg['body']?.toString() ?? '',
                                    style: const TextStyle(color: Colors.white, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: AppColors.surfaceDark,
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'اكتب رسالة...',
                        hintStyle: const TextStyle(color: Colors.white54),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        filled: true,
                        fillColor: AppColors.backgroundDark,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: _isSending
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send, color: Colors.white),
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
