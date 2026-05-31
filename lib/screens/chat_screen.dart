import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/providers.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  final _quickPrompts = [
    'Is it worth the price?',
    'What should I check at inspection?',
    'Best offer to make?',
    'Any hidden costs I should know?',
    'Is the mileage reasonable?',
  ];

  @override
  void initState() {
    super.initState();
    // Auto-set context from current analysis if chat has no context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final result = ref.read(analysisProvider).result;
      final chatState = ref.read(chatProvider);
      if (result != null && chatState.messages.isEmpty) {
        ref.read(chatProvider.notifier).setContext(result);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _controller.clear();
    await ref.read(chatProvider.notifier).send(text);
    _scrollToBottom();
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

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatProvider);
    final result = ref.watch(analysisProvider).result;
    final apiKey = ref.watch(apiKeyProvider);

    final noContext = result == null;
    final noKey = apiKey == null || apiKey.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Row(
                children: [
                  const AppBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('AI Expert', style: titleSm.copyWith(fontSize: 15)),
                        Text(
                          result != null
                              ? result.listing.title
                              : 'No analysis loaded',
                          style: captionText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: (noContext || noKey) ? AppColors.amber : AppColors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
            const AppDivider(margin: EdgeInsets.zero),

            // Messages
            Expanded(
              child: noContext
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('No analysis loaded', style: titleSm),
                            const SizedBox(height: 8),
                            Text('Analyze a listing first to chat with AI about it.',
                                style: bodyText, textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            PrimaryButton(
                              label: 'Analyze a deal',
                              onTap: () => Navigator.pushNamed(context, '/upload'),
                              expanded: false,
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: chat.messages.length + (chat.isLoading ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == chat.messages.length) {
                          // Typing indicator
                          return const Align(
                            alignment: Alignment.centerLeft,
                            child: _TypingIndicator(),
                          );
                        }
                        final msg = chat.messages[i];
                        return _ChatBubble(
                          text: msg.text,
                          isUser: msg.isUser,
                        );
                      },
                    ),
            ),

            // Quick prompts
            if (chat.messages.length <= 1 && !noContext)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _quickPrompts.map((p) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AppChip(label: p, onTap: () => _send(p)),
                      );
                    }).toList(),
                  ),
                ),
              ),

            if (chat.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(chat.error!, style: captionText.copyWith(color: AppColors.red)),
              ),

            // Input
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.white12, width: 0.5)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !noContext && !chat.isLoading,
                      style: GoogleFonts.dmSans(fontSize: 14, color: AppColors.white),
                      onSubmitted: _send,
                      decoration: InputDecoration(
                        hintText: noContext ? 'Analyze a listing first...' : 'Ask anything about this deal...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(100),
                            borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(100),
                            borderSide: const BorderSide(color: AppColors.white12, width: 0.5)),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(100),
                            borderSide: const BorderSide(color: AppColors.white30, width: 0.5)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: chat.isLoading ? null : () => _send(_controller.text),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: chat.isLoading ? AppColors.white30 : AppColors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_upward_rounded,
                        color: chat.isLoading ? AppColors.white60 : Colors.black,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  const _ChatBubble({required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? AppColors.white : AppColors.bg3,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: isUser ? const Radius.circular(18) : const Radius.circular(4),
            bottomRight: isUser ? const Radius.circular(4) : const Radius.circular(18),
          ),
          border: isUser ? null : Border.all(color: AppColors.white12, width: 0.5),
        ),
        child: Text(
          text,
          style: GoogleFonts.dmSans(
              fontSize: 14, color: isUser ? Colors.black : AppColors.white, height: 1.5),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.bg3,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(18),
          topRight: Radius.circular(18),
          bottomRight: Radius.circular(18),
          bottomLeft: Radius.circular(4),
        ),
        border: Border.all(color: AppColors.white12, width: 0.5),
      ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.3, end: 1.0).animate(_ctrl),
        child: Text('Thinking...', style: GoogleFonts.dmSans(fontSize: 13, color: AppColors.white60)),
      ),
    );
  }
}
