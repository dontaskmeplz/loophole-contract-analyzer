import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_language.dart';
import '../../core/services/contract_ai_repository.dart';
import '../../core/services/contract_repository.dart';
import '../../core/theme/app_theme.dart';

class AskContractScreen extends StatefulWidget {
  const AskContractScreen({
    required this.contract,
    required this.language,
    super.key,
  });

  final ContractRecord contract;
  final AppLanguage language;

  @override
  State<AskContractScreen> createState() => _AskContractScreenState();
}

class _AskContractScreenState extends State<AskContractScreen> {
  final _questionController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _isAsking = false;

  bool get _isArabic => widget.language.isArabic;

  @override
  void initState() {
    super.initState();
    final chunks = widget.contract.analysis['chunk_count'];
    _messages.add(
      _ChatMessage.intro(
        _isArabic
            ? 'العقد جاهز للأسئلة${chunks is int ? ' وفيه $chunks مقطع بحث' : ''}. اسأل عن الحقوق أو المواعيد أو الالتزامات.'
            : 'Your contract is ready${chunks is int ? ' with $chunks searchable passages' : ''}. Ask about your rights, dates, or obligations.',
      ),
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    if (_isAsking) return;
    final question = (preset ?? _questionController.text).trim();
    if (question.isEmpty) return;
    _questionController.clear();
    setState(() {
      _messages.add(_ChatMessage.user(question));
      _isAsking = true;
    });
    _scrollToBottom();

    try {
      final answer = await ContractAiRepository.ask(
        contractId: widget.contract.id,
        question: question,
      );
      if (mounted) setState(() => _messages.add(_ChatMessage.answer(answer)));
    } catch (error) {
      final text =
          ContractAiRepository.errorMessage(error) ??
          (_isArabic
              ? 'ماقدرناش نجيب إجابة دلوقتي. راجع الاتصال وحاول تاني.'
              : 'Could not get an answer. Check the connection and try again.');
      if (mounted) setState(() => _messages.add(_ChatMessage.error(text)));
    } finally {
      if (mounted) {
        setState(() => _isAsking = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final ar = _isArabic;
    final suggestions = ar
        ? ['هل أقدر أنهي العقد بدري؟', 'فيه رسوم مخفية؟', 'لخّص العقد']
        : ['Can I cancel early?', 'Are there hidden fees?', 'Summarize'];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(ar ? 'اسأل العقد' : 'Ask the contract'),
            Text(
              '${ar ? 'خاص بـ' : 'Scoped to'} ${widget.contract.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Divider(height: 1, color: AppColors.border),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
              color: AppColors.warningBackground,
              child: Text(
                ar ? 'الإجابات للمساعدة في فهم العقد وليست استشارة قانونية.' : 'Answers help explain the contract and are not legal advice.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.secondaryInk),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                itemCount: _messages.length + (_isAsking ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isAsking && index == _messages.length) {
                    return _TypingIndicator(isArabic: ar);
                  }
                  final message = _messages[index];
                  return _ChatBubble(message: message, isArabic: ar);
                },
              ),
            ),
            Divider(height: 1, color: AppColors.border),
            SizedBox(
              height: 48,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                scrollDirection: Axis.horizontal,
                children: suggestions
                    .map(
                      (suggestion) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 7),
                        child: ActionChip(
                          label: Text(suggestion),
                          onPressed: _isAsking ? null : () => _send(suggestion),
                          backgroundColor: AppColors.softSurface,
                          side: BorderSide.none,
                          labelStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1600,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: ar
                            ? 'اسأل عن أي بند...'
                            : 'Ask about any clause...',
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: FilledButton(
                      onPressed: _isAsking ? null : () => _send(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        foregroundColor: AppColors.white,
                        padding: EdgeInsets.zero,
                        shape: const CircleBorder(),
                      ),
                      child: _isAsking
                          ? SizedBox.square(
                              dimension: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Icon(Icons.arrow_upward_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage._({
    this.userText,
    this.answer,
    this.notice,
    this.isUser = false,
    this.isError = false,
  });
  const _ChatMessage.user(String text) : this._(userText: text, isUser: true);
  const _ChatMessage.answer(ContractAnswer value) : this._(answer: value);
  const _ChatMessage.intro(String text) : this._(notice: text);
  const _ChatMessage.error(String text) : this._(notice: text, isError: true);

  final String? userText;
  final ContractAnswer? answer;
  final String? notice;
  final bool isUser;
  final bool isError;
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.isArabic});
  final _ChatMessage message;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 290),
          margin: const EdgeInsets.only(bottom: 15),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            message.userText ?? '',
            style: TextStyle(color: AppColors.white, fontSize: 14, height: 1.4),
          ),
        ),
      );
    }

    final answer = message.answer;
    final error = message.isError;
    final body = answer?.answer ?? message.notice ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: AppColors.ink),
              const SizedBox(width: 6),
              Text(
                'Loophole AI',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(maxWidth: 320),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: error ? AppColors.errorBackground : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: error ? AppColors.errorBorder : AppColors.border,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  body,
                  style: TextStyle(
                    color: error ? AppColors.red : AppColors.ink,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
                if (answer != null) ...[
                  const SizedBox(height: 9),
                  _ConfidencePill(
                    confidence: answer.confidence,
                    isArabic: isArabic,
                  ),
                  if (answer.citations.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: answer.citations.map((citation) {
                        final label = citation.sourceType == 'law'
                            ? [
                                citation.sourceTitle ??
                                    (isArabic ? 'مرجع قانوني' : 'Legal source'),
                                if (citation.articleNumber?.isNotEmpty == true)
                                  '${isArabic ? 'مادة' : 'Article'} ${citation.articleNumber}',
                              ].join(' · ')
                            : [
                                if (citation.sourceTitle?.isNotEmpty == true)
                                  citation.sourceTitle!
                                else
                                  (isArabic ? 'العقد' : 'Contract'),
                                if (citation.clauseReference != null)
                                  '${isArabic ? 'بند' : 'Clause'} ${citation.clauseReference}',
                                if (citation.pageNumber != null &&
                                    citation.pageNumber! > 0)
                                  '${isArabic ? 'صفحة' : 'Page'} ${citation.pageNumber}',
                              ].join(' · ');
                        final url = citation.officialSourceUrl;
                        final uri = url == null ? null : Uri.tryParse(url);
                        final canOpen =
                            uri != null &&
                            (uri.scheme == 'https' || uri.scheme == 'http');
                        final maxCitationWidth =
                            (MediaQuery.sizeOf(context).width - 84)
                                .clamp(120, 300)
                                .toDouble();
                        return InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: canOpen
                              ? () => launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                )
                              : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: maxCitationWidth,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (canOpen) ...[
                                    const Icon(
                                      Icons.open_in_new_rounded,
                                      size: 12,
                                    ),
                                    const SizedBox(width: 4),
                                  ],
                                  Flexible(
                                    child: Text(
                                      label,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.secondaryInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      answer.citations
                          .map((citation) => citation.excerpt)
                          .where((text) => text.isNotEmpty)
                          .join('\n\n'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfidencePill extends StatelessWidget {
  const _ConfidencePill({required this.confidence, required this.isArabic});
  final String confidence;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final color = confidence == 'high'
        ? AppColors.green
        : confidence == 'medium'
        ? AppColors.amber
        : AppColors.red;
    final label = confidence == 'high'
        ? (isArabic ? 'ثقة عالية' : 'High confidence')
        : confidence == 'medium'
        ? (isArabic ? 'ثقة متوسطة' : 'Medium confidence')
        : (isArabic ? 'ثقة منخفضة' : 'Low confidence');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator({required this.isArabic});
  final bool isArabic;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        const SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Text(
          isArabic
              ? 'بدور في العقد والمراجع...'
              : 'Searching the contract and references...',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}
