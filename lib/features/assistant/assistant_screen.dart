import 'package:flutter/material.dart';

import '../../core/widgets/main_header.dart';
import '../../core/services/ai_chat_api_service.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';

class AssistantScreen extends StatefulWidget {
  final VoidCallback onProfileTap;

  const AssistantScreen({
    super.key,
    required this.onProfileTap,
  });

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [];

  List<Map<String, dynamic>> _conversations = [];

  String? _conversationId;

  bool _isLoadingHistory = false;
  bool _isSending = false;
  bool _isLoadingConversation = false;

  bool get _isArabic =>
      Localizations.localeOf(context).languageCode == 'ar';

  String _text(String english, String arabic) {
    return _isArabic ? arabic : english;
  }

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ============================================================
  // LANGUAGE AND TEXT DIRECTION
  // ============================================================

  bool _containsArabic(String text) {
    return RegExp(
      r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]',
    ).hasMatch(text);
  }

  TextDirection _messageDirection(String text) {
    return _containsArabic(text)
        ? TextDirection.rtl
        : TextDirection.ltr;
  }

  // ============================================================
  // CONVERSATION HISTORY
  // ============================================================

  Future<void> _loadConversations() async {
    if (_isLoadingHistory) return;

    setState(() {
      _isLoadingHistory = true;
    });

    try {
      final conversations =
          await AIChatApiService.fetchConversations();

      if (!mounted) return;

      setState(() {
        _conversations = conversations;
      });
    } catch (e) {
      if (!mounted) return;
      _showError(_cleanError(e));
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingHistory = false;
        });
      }
    }
  }

  Future<void> _startNewChat() async {
    if (_isSending) return;

    setState(() {
      _conversationId = null;
      _messages.clear();
      _messageController.clear();
    });

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _openConversation(String conversationId) async {
    if (_isSending || _isLoadingConversation) return;

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }

    setState(() {
      _isLoadingConversation = true;
      _messages.clear();
      _conversationId = conversationId;
    });

    try {
      final result =
          await AIChatApiService.fetchConversation(conversationId);

      final conversation = result['conversation'];
      final messagesResponse = result['messages'];

      List<dynamic> serverMessages = [];

      if (messagesResponse is Map &&
          messagesResponse['data'] is List) {
        serverMessages = messagesResponse['data'];
      } else if (messagesResponse is List) {
        serverMessages = messagesResponse;
      }

      if (!mounted) return;

      setState(() {
        _messages
          ..clear()
          ..addAll(
            serverMessages.whereType<Map>().map(
              (message) => {
                'role': message['role']?.toString() ?? 'model',
                'content': message['content']?.toString() ?? '',
              },
            ),
          );

        if (conversation is Map) {
          _conversationId =
              conversation['id']?.toString() ?? conversationId;
        }
      });

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      _showError(_cleanError(e));
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingConversation = false;
        });
      }
    }
  }

  // ============================================================
  // SEND MESSAGE
  // ============================================================

  Future<void> _sendMessage([String? suggestedMessage]) async {
    final message =
        (suggestedMessage ?? _messageController.text).trim();

    if (message.isEmpty || _isSending) return;

    final userMessage = {
      'role': 'user',
      'content': message,
    };

    setState(() {
      _isSending = true;
      _messages.add(userMessage);
      _messageController.clear();
    });

    _scrollToBottom();

    try {
      final response = await AIChatApiService.sendMessage(
        message: message,
        conversationId: _conversationId,
      );

      if (!mounted) return;

      final returnedConversationId =
          response['conversation_id']?.toString();

      final answer = response['message']?.toString();

      if (returnedConversationId == null ||
          returnedConversationId.isEmpty ||
          answer == null ||
          answer.isEmpty) {
        throw Exception(
          _text(
            'The server returned an incomplete response.',
            'أعاد الخادم استجابة غير مكتملة.',
          ),
        );
      }

      setState(() {
        _conversationId = returnedConversationId;

        _messages.add({
          'role': 'model',
          'content': answer,
        });
      });

      await _loadConversations();

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.remove(userMessage);
        _messageController.text = message;
      });

      _showError(_cleanError(e));
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  // ============================================================
  // RENAME CONVERSATION
  // ============================================================

  Future<void> _renameConversation(
    Map<String, dynamic> conversation,
  ) async {
    final id = conversation['id']?.toString();

    if (id == null || id.isEmpty) return;

    final controller = TextEditingController(
      text: conversation['title']?.toString() ?? '',
    );

    final newTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.white,
          title: Text(
            _text('Rename conversation', 'إعادة تسمية المحادثة'),
          ),
          content: TextField(
            controller: controller,
            maxLength: 100,
            autofocus: true,
            textDirection: _messageDirection(controller.text),
            decoration: InputDecoration(
              hintText: _text(
                'Conversation title',
                'عنوان المحادثة',
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(_text('Cancel', 'إلغاء')),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(_text('Save', 'حفظ')),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newTitle == null || newTitle.trim().isEmpty) return;

    try {
      await AIChatApiService.renameConversation(
        conversationId: id,
        title: newTitle,
      );

      if (!mounted) return;

      await _loadConversations();

      if (!mounted) return;

      _showMessage(
        _text(
          'Conversation renamed.',
          'تم تغيير اسم المحادثة.',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(_cleanError(e));
    }
  }

  // ============================================================
  // DELETE CONVERSATION
  // ============================================================

  Future<void> _deleteConversation(
    Map<String, dynamic> conversation,
  ) async {
    final id = conversation['id']?.toString();

    if (id == null || id.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.white,
          title: Text(
            _text('Delete conversation?', 'حذف المحادثة؟'),
          ),
          content: Text(
            _text(
              'This conversation and its messages will be permanently deleted.',
              'سيتم حذف هذه المحادثة ورسائلها نهائياً.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(_text('Cancel', 'إلغاء')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(_text('Delete', 'حذف')),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await AIChatApiService.deleteConversation(id);

      if (!mounted) return;

      setState(() {
        _conversations.removeWhere(
          (item) => item['id']?.toString() == id,
        );

        if (_conversationId == id) {
          _conversationId = null;
          _messages.clear();
        }
      });

      _showMessage(
        _text(
          'Conversation deleted.',
          'تم حذف المحادثة.',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(_cleanError(e));
    }
  }

  // ============================================================
  // NOTIFICATIONS
  // ============================================================

  String _cleanError(Object error) {
    return error
        .toString()
        .replaceFirst('Exception: ', '')
        .trim();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade800,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.darkGreen,
      ),
    );
  }

  // ============================================================
  // SCROLLING
  // ============================================================

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // ============================================================
  // SIDEBAR
  // ============================================================

  Widget _buildSidebar() {
    return Container(
      width: 285,
      decoration: const BoxDecoration(
        color: AppTheme.white,
        border: Border(
          right: BorderSide(color: AppTheme.border),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _isSending ? null : _startNewChat,
                icon: const Icon(Icons.add),
                label: Text(
                  _text('New conversation', 'محادثة جديدة'),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: AppTheme.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 8,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.history,
                  size: 19,
                  color: AppTheme.primaryGreen,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _text(
                      'Recent conversations',
                      'المحادثات السابقة',
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _text('Refresh', 'تحديث'),
                  onPressed: _loadConversations,
                  icon: const Icon(Icons.refresh, size: 19),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.border),
          Expanded(
            child: _isLoadingHistory && _conversations.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryGreen,
                    ),
                  )
                : _conversations.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            _text(
                              'Your conversations will appear here.',
                              'ستظهر محادثاتك هنا.',
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        itemCount: _conversations.length,
                        itemBuilder: (context, index) {
                          final conversation = _conversations[index];

                          final id =
                              conversation['id']?.toString() ?? '';

                          final title =
                              conversation['title']?.toString() ??
                                  _text(
                                    'Untitled conversation',
                                    'محادثة بدون عنوان',
                                  );

                          final selected = id == _conversationId;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 5),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.surfaceOlive
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: ListTile(
                              dense: true,
                              selected: selected,
                              leading: const Icon(
                                Icons.chat_bubble_outline,
                                size: 19,
                                color: AppTheme.primaryGreen,
                              ),
                              title: Text(
                                title,
                                textDirection: _messageDirection(title),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textDark,
                                ),
                              ),
                              onTap: () => _openConversation(id),
                              trailing: PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_vert,
                                  size: 19,
                                ),
                                onSelected: (action) {
                                  if (action == 'rename') {
                                    _renameConversation(conversation);
                                  } else if (action == 'delete') {
                                    _deleteConversation(conversation);
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.edit_outlined),
                                        const SizedBox(width: 10),
                                        Text(
                                          _text('Rename', 'إعادة تسمية'),
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          _text('Delete', 'حذف'),
                                          style: const TextStyle(
                                            color: Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // WELCOME SCREEN
  // ============================================================

  Widget _buildWelcome(AppLocalizations l10n) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceOlive,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: AppTheme.primaryGreen,
                  size: 38,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                l10n.assistantWelcome,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textDark,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _text(
                  'Ask Kazdura about Syria, destinations and travel planning.',
                  'اسأل كزدورة عن سوريا والوجهات والتخطيط لرحلتك.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 32),
              _suggestion(
                Icons.location_on_outlined,
                l10n.suggestionDamascus,
              ),
              const SizedBox(height: 10),
              _suggestion(
                Icons.hotel_outlined,
                l10n.suggestionHotel,
              ),
              const SizedBox(height: 10),
              _suggestion(
                Icons.local_parking_outlined,
                l10n.suggestionParking,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _suggestion(IconData icon, String text) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isSending ? null : () => _sendMessage(text),
        icon: Icon(
          icon,
          color: AppTheme.primaryGreen,
        ),
        label: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Text(
            text,
            textAlign: TextAlign.start,
            textDirection: _messageDirection(text),
            style: const TextStyle(
              color: AppTheme.textDark,
              fontSize: 14,
            ),
          ),
        ),
        style: OutlinedButton.styleFrom(
          alignment: AlignmentDirectional.centerStart,
          side: const BorderSide(color: AppTheme.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CHAT MESSAGES
  // ============================================================

  Widget _buildMessages() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 24,
      ),
      itemCount: _messages.length + (_isSending ? 1 : 0),
      itemBuilder: (context, index) {
        if (_isSending && index == _messages.length) {
          return _buildTypingIndicator();
        }

        final message = _messages[index];
        final isUser = message['role'] == 'user';
        final content = message['content']?.toString() ?? '';

        return Align(
          alignment: isUser
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 720),
            margin: const EdgeInsets.only(bottom: 18),
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 15,
            ),
            decoration: BoxDecoration(
              color: isUser
                  ? AppTheme.primaryGreen
                  : AppTheme.white,
              borderRadius: BorderRadius.circular(16),
              border: isUser
                  ? null
                  : Border.all(color: AppTheme.border),
            ),
            child: SelectableText(
              content,
              textDirection: _messageDirection(content),
              style: TextStyle(
                color: isUser
                    ? AppTheme.white
                    : AppTheme.textDark,
                fontSize: 15,
                height: 1.65,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.primaryGreen,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              _text(
                'Kazdura is thinking...',
                'كزدورة تفكر...',
              ),
              style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MESSAGE INPUT
  // ============================================================

  Widget _buildInput() {
    final hasText = _messageController.text.trim().isNotEmpty;
    final isMessageArabic = _containsArabic(_messageController.text);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      decoration: BoxDecoration(
        color: AppTheme.white,
        border: Border(
          top: BorderSide(color: AppTheme.border),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              minLines: 1,
              maxLines: 5,
              textDirection: isMessageArabic
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              textAlign: isMessageArabic
                  ? TextAlign.right
                  : TextAlign.left,
              autocorrect: true,
              enableSuggestions: true,
              style: const TextStyle(
                color: AppTheme.textDark,
                fontSize: 15,
                height: 1.5,
              ),
              onChanged: (_) {
                setState(() {});
              },
              onSubmitted: (_) {
                if (!_isSending && hasText) {
                  _sendMessage();
                }
              },
              decoration: InputDecoration(
                hintText: _text(
                  'Ask Kazdura anything about Syria...',
                  'اسأل كزدورة عن أي شيء يتعلق بسوريا...',
                ),
                hintTextDirection: _isArabic
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                hintStyle: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 14,
                ),
                filled: true,
                fillColor: AppTheme.ivory,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppTheme.border,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppTheme.border,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppTheme.primaryGreen,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 52,
            width: 52,
            child: IconButton(
              onPressed: !_isSending && hasText
                  ? () => _sendMessage()
                  : null,
              style: IconButton.styleFrom(
                backgroundColor: hasText && !_isSending
                    ? AppTheme.primaryGreen
                    : AppTheme.border,
                foregroundColor: AppTheme.white,
                disabledBackgroundColor: AppTheme.border,
                disabledForegroundColor: AppTheme.textMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: _isSending
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CHAT AREA
  // ============================================================

  Widget _buildChatArea(AppLocalizations l10n) {
    return Column(
      children: [
        Expanded(
          child: _isLoadingConversation
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryGreen,
                  ),
                )
              : _messages.isEmpty
                  ? _buildWelcome(l10n)
                  : _buildMessages(),
        ),
        _buildInput(),
      ],
    );
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 850;

        return Scaffold(
          backgroundColor: AppTheme.ivory,
          drawer: isDesktop
              ? null
              : Drawer(
                  width: 300,
                  backgroundColor: AppTheme.white,
                  child: SafeArea(
                    child: _buildSidebar(),
                  ),
                ),
          body: SafeArea(
            child: Column(
              children: [
                MainHeader(
                  onProfileTap: widget.onProfileTap,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      if (!isDesktop)
                        Builder(
                          builder: (context) => IconButton(
                            tooltip: _text(
                              'Conversation history',
                              'سجل المحادثات',
                            ),
                            onPressed: () {
                              Scaffold.of(context).openDrawer();
                            },
                            icon: const Icon(
                              Icons.menu,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.assistantTitle,
                              style: const TextStyle(
                                color: AppTheme.textDark,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l10n.assistantSubtitle,
                              style: const TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(
                  height: 1,
                  color: AppTheme.border,
                ),
                Expanded(
                  child: isDesktop
                      ? Row(
                          children: [
                            _buildSidebar(),
                            Expanded(
                              child: _buildChatArea(l10n),
                            ),
                          ],
                        )
                      : _buildChatArea(l10n),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}