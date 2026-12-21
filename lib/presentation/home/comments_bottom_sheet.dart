import 'package:davebarzz/services/http_json_body.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../common_widgets/anonymous_avatar_helper.dart';
import '../common_widgets/user_social_action_helper.dart';

void showCommentsBottomSheet(
    BuildContext context, {
      required int pollId,
      required bool allowComment,
      String? profileImageUrl,
      Stream<int>? liveCommentStream,
      ValueChanged<int>? onCommentCountChanged,
    }) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.55),
    builder: (_) => _CommentsBottomSheet(
      pollId: pollId,
      allowComment: allowComment,
      profileImageUrl: profileImageUrl,
      liveCommentStream: liveCommentStream,
      onCommentCountChanged: onCommentCountChanged,
    ),
  );
}

class _CommentsBottomSheet extends StatefulWidget {
  final int pollId;
  final bool allowComment;
  final String? profileImageUrl;
  final Stream<int>? liveCommentStream;
  final ValueChanged<int>? onCommentCountChanged;

  const _CommentsBottomSheet({
    required this.pollId,
    required this.allowComment,
    required this.profileImageUrl,
    this.liveCommentStream,
    this.onCommentCountChanged,
  });

  @override
  State<_CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<_CommentsBottomSheet> {
  final TextEditingController _controller = TextEditingController();
  final SecureStorageService _secureStorageService = SecureStorageService();
  StreamSubscription<int>? _liveCommentSubscription;

  bool _isAnonymous = false;
  bool _isLoading = true;
  bool _isSending = false;
  String? _sendError;
  String? _errorMessage;

  List<CommentItem> _flatComments = [];
  List<CommentItem> _rootComments = [];

  CommentItem? _replyingTo;

  String _fullImageUrl(String value) {
    final image = value.trim();

    if (image.isEmpty) return '';
    if (image.startsWith('http://') || image.startsWith('https://')) {
      return image;
    }

    return '${ApiConstants.mediaBaseUrl}$image';
  }

  @override
  void initState() {
    super.initState();
    _fetchComments();

    _liveCommentSubscription = widget.liveCommentStream?.listen((pollId) {
      if (pollId == widget.pollId) {
        _fetchComments(showLoader: false);
      }
    });
  }

  @override
  void dispose() {
    _liveCommentSubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<String?> _getToken() async {
    try {
      final dynamic token = await _secureStorageService.getAccessToken();
      if (token is String && token.isNotEmpty) {
        return token;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  bool _isEmojiCodePoint(int codePoint) {
    return
      // Emoticons, symbols, pictographs, transport, flags, etc.
      (codePoint >= 0x1F000 && codePoint <= 0x1FAFF) ||

          // Misc symbols / dingbats often used as emoji
          (codePoint >= 0x2600 && codePoint <= 0x27BF) ||

          // Variation selector and zero-width joiner for emoji sequences
          codePoint == 0xFE0F ||
          codePoint == 0x200D;
  }

  String _encodeEmojisForApi(String input) {
    final buffer = StringBuffer();

    for (final codePoint in input.runes) {
      if (_isEmojiCodePoint(codePoint)) {
        buffer.write(
          '[[emoji:${codePoint.toRadixString(16).toUpperCase()}]]',
        );
      } else {
        buffer.write(String.fromCharCode(codePoint));
      }
    }

    return buffer.toString();
  }

  String _decodeEmojisFromApi(String input) {
    return input.replaceAllMapped(
      RegExp(r'\[\[emoji:([0-9A-Fa-f]+)\]\]'),
          (match) {
        final hex = match.group(1);
        if (hex == null || hex.isEmpty) {
          return match.group(0) ?? '';
        }

        final codePoint = int.tryParse(hex, radix: 16);
        if (codePoint == null) {
          return match.group(0) ?? '';
        }

        return String.fromCharCode(codePoint);
      },
    );
  }

  Future<List<CommentItem>> _getComments({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/comment/',
      );

      final client = HttpClient();

      try {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode < 200 || response.statusCode >= 300) {
          return [];
        }

        if (responseBody.isEmpty) return [];

        final decoded = jsonDecode(responseBody);
        if (decoded is! Map<String, dynamic>) return [];

        final data = (decoded['data'] as List?) ?? [];

        return data
            .whereType<Map<String, dynamic>>()
            .map(_mapComment)
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  CommentItem _mapComment(Map<String, dynamic> json) {
    final parentJson = json['parent'] as Map<String, dynamic>?;

    return CommentItem(
      id: _toInt(json['id']),
      parentId: parentJson == null ? null : _toInt(parentJson['id']),
      userId: _toInt(json['user']),
      username: (json['user_info']?['username'] ?? '').toString(),
      name: (json['user_info']?['name'] ?? '').toString(),
      profileImageUrl: _fullImageUrl(
        (json['user_info']?['profile_image'] ??
            json['user_info']?['full_image'] ??
            '')
            .toString(),
      ),
      content: _decodeEmojisFromApi(
        (json['content'] ?? '').toString(),
      ),
      isAnonymous: json['is_anonymous'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
      isPremium: json['user_info']?['is_premium'] == true,
    );
  }

  List<CommentItem> _buildCommentTree(List<CommentItem> items) {
    final Map<int, CommentItem> map = {
      for (final item in items) item.id: item.copyWith(replies: []),
    };

    final List<CommentItem> roots = [];

    for (final item in items) {
      final current = map[item.id]!;
      if (current.parentId == null) {
        roots.add(current);
      } else {
        final parent = map[current.parentId!];
        if (parent != null) {
          parent.replies.add(current);
        } else {
          roots.add(current);
        }
      }
    }

    return roots;
  }

  Future<void> _fetchComments({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    final comments = await _getComments(pollId: widget.pollId);

    if (!mounted) return;

    final roots = _buildCommentTree(comments);

    setState(() {
      _flatComments = comments;
      _rootComments = roots;
      _isLoading = false;
    });

    widget.onCommentCountChanged?.call(comments.length);
  }

  Future<bool> _submitComment({
    required int pollId,
    required String content,
    required bool isAnonymous,
    int? parentCommentId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/comment/',
      );

      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final body = <String, dynamic>{
          "content": _encodeEmojisForApi(content),
          "is_anonymous": isAnonymous,
        };

        if (parentCommentId != null) {
          body["parent_comment_id"] = parentCommentId;
        }

        writeJsonBody(request, jsonEncode(body));

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          // Most important: successful status means comment created.
          if (responseBody.isEmpty) return true;

          final decoded = jsonDecode(responseBody);

          if (decoded is Map<String, dynamic>) {
            final success = decoded['success'];

            return success == true ||
                success == 'success' ||
                decoded['statusCode'] == 200 ||
                decoded['statusCode'] == 201 ||
                decoded['data'] != null;
          }

          return true;
        }

        debugPrint('Comment failed: ${response.statusCode} $responseBody');
        // Backend errors look like {"success": false, "message": "..."},
        // e.g. "Comments are not allowed for this poll".
        String? message;
        try {
          final decoded = jsonDecode(responseBody);
          if (decoded is Map<String, dynamic>) {
            message = decoded['message']?.toString();
          }
        } catch (_) {}
        _sendError = (message != null && message.isNotEmpty)
            ? message
            : 'Could not post your comment. Please try again.';
        return false;
      } finally {
        client.close(force: true);
      }
    } catch (e) {
      debugPrint('Comment exception: $e');
      _sendError = 'Could not post your comment. Check your connection.';
      return false;
    }
  }

  Future<void> _onSend() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
    });

    final success = await _submitComment(
      pollId: widget.pollId,
      content: text,
      isAnonymous: _isAnonymous,
      parentCommentId: _replyingTo?.id,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _isSending = false;
      });
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(_sendError ?? 'Could not post your comment.')),
      );
      _sendError = null;
      return;
    }

    _controller.clear();
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _replyingTo = null;
      _isSending = false;
    });

    await _fetchComments();
  }

  void _setReply(CommentItem comment) {
    setState(() {
      _replyingTo = comment;
    });
  }

  void _clearReply() {
    setState(() {
      _replyingTo = null;
    });
  }

  String _timeAgo(String rawDate) {
    final parsed = DateTime.tryParse(rawDate);
    if (parsed == null) return '';

    final now = DateTime.now().toUtc();
    final diff = now.difference(parsed.toUtc());

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${(diff.inDays / 7).floor()}w';
  }

  @override
  Widget build(BuildContext context) {
    final sheetBg = context.isDarkMode
        ? context.colorScheme.secondaryContainer
        : Colors.white;
    final border = context.colorScheme.outline;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          height: 0.88.sh,
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
          ),
          child: Column(
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 56.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: context.colorScheme.onSurface.withAlpha(220),
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
              SizedBox(height: 18.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 18.w),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Comments (${_flatComments.length})",
                    style: context.textTheme.headlineMedium,
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                    ? Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: context.bodyMedium,
                    ),
                  ),
                )
                    : _rootComments.isEmpty
                    ? const _EmptyState()
                    : _CommentsList(
                  comments: _rootComments,
                  timeAgoBuilder: _timeAgo,
                  onReplyTap: _setReply,
                ),
              ),
              if (_replyingTo != null)
                Padding(
                  padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 8.h),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Replying to ${_replyingTo!.isAnonymous ? "Anonymous" : _replyingTo!.displayName}',
                            style: context.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: _clearReply,
                          child: Icon(
                            Icons.close,
                            size: 18.r,
                            color: context.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 14.h),
                child: widget.allowComment
                    ? Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18.r,
                          backgroundImage: buildAnonymousOrNetworkAvatar(
                            isAnonymous: _isAnonymous,
                            userId: 0,
                            fallbackId: widget.pollId,
                            imageUrl: widget.profileImageUrl ?? '',
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 14.w),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22.r),
                              border: Border.all(color: border),
                            ),
                            child: TextField(
                              controller: _controller,
                              minLines: 1,
                              maxLines: 4,
                              cursorColor: context.colorScheme.onSurface
                                  .withOpacity(0.85),
                              decoration: const InputDecoration(
                                hintText: "Add a comment...",
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                              ),
                              onSubmitted: (_) => _onSend(),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        _SendButton(
                          onTap: _onSend,
                          isLoading: _isSending,
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        SizedBox(width: 46.w),
                        Switch(
                          value: _isAnonymous,
                          onChanged: (value) {
                            setState(() {
                              _isAnonymous = value;
                            });
                          },
                          activeColor: Colors.white,
                          activeTrackColor: gradientPurple,
                          inactiveThumbColor: Colors.grey.shade400,
                          inactiveTrackColor: context.isDarkMode
                              ? Colors.white.withOpacity(0.15)
                              : Colors.black.withOpacity(0.15),
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          'Comment anonymously',
                          style: context.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
                    : Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 14.h,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(color: border),
                    color: context.isDarkMode
                        ? Colors.white.withOpacity(0.04)
                        : Colors.black.withOpacity(0.03),
                  ),
                  child: Text(
                    'Comment is not allowed for this post',
                    textAlign: TextAlign.center,
                    style: context.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.colorScheme.onSurface.withOpacity(0.65),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.only(bottom: 60.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "No comments yet",
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              "Be the first to comment!",
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 12.5.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentsList extends StatelessWidget {
  final List<CommentItem> comments;
  final String Function(String rawDate) timeAgoBuilder;
  final ValueChanged<CommentItem> onReplyTap;

  const _CommentsList({
    required this.comments,
    required this.timeAgoBuilder,
    required this.onReplyTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 10.h),
      itemCount: comments.length,
      itemBuilder: (context, index) {
        return _CommentThread(
          comment: comments[index],
          depth: 0,
          timeAgoBuilder: timeAgoBuilder,
          onReplyTap: onReplyTap,
        );
      },
    );
  }
}

class _CommentThread extends StatelessWidget {
  final CommentItem comment;
  final int depth;
  final String Function(String rawDate) timeAgoBuilder;
  final ValueChanged<CommentItem> onReplyTap;

  const _CommentThread({
    required this.comment,
    required this.depth,
    required this.timeAgoBuilder,
    required this.onReplyTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: depth == 0 ? 0 : 26.w,
        bottom: 14.h,
      ),
      child: Column(
        children: [
          _CommentTile(
            comment: comment,
            timeText: timeAgoBuilder(comment.createdAt),
            onReplyTap: () => onReplyTap(comment),
            isReply: depth > 0,
          ),
          if (comment.replies.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 10.h, left: 18.w),
              child: Column(
                children: comment.replies
                    .map(
                      (reply) => _CommentThread(
                    comment: reply,
                    depth: depth + 1,
                    timeAgoBuilder: timeAgoBuilder,
                    onReplyTap: onReplyTap,
                  ),
                )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final CommentItem comment;
  final String timeText;
  final VoidCallback onReplyTap;
  final bool isReply;

  const _CommentTile({
    required this.comment,
    required this.timeText,
    required this.onReplyTap,
    required this.isReply,
  });

  @override
  Widget build(BuildContext context) {
    final nameStyle = context.textTheme.bodyMedium?.copyWith(
      color: context.colorScheme.onSurface.withOpacity(0.92),
      fontWeight: FontWeight.w700,
      fontSize: 13.5.sp,
    );

    final metaStyle = context.textTheme.bodySmall?.copyWith(
      color: context.colorScheme.onSurface.withOpacity(0.45),
      fontSize: 11.5.sp,
      fontWeight: FontWeight.w500,
    );

    final textStyle = context.textTheme.bodyMedium?.copyWith(
      color: context.colorScheme.onSurface.withOpacity(0.62),
      fontSize: 13.sp,
      height: 1.35,
    );

    final replyStyle = context.textTheme.bodySmall?.copyWith(
      color: context.colorScheme.onSurface.withOpacity(0.45),
      fontSize: 12.sp,
      fontWeight: FontWeight.w600,
    );

    final bubbleColor = context.isDarkMode
        ? Colors.white.withOpacity(0.06)
        : Colors.black.withOpacity(0.04);

    final displayName = comment.isAnonymous ? 'Anonymous' : comment.displayName;
    final profileUrl = comment.isAnonymous ? '' : comment.profileImageUrl;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: comment.isAnonymous
              ? null
              : () {
            openSmartUserProfile(
              context,
              userId: comment.userId,
              name: comment.name,
              username: comment.username,
              imageUrl: comment.profileImageUrl,
            );
          },
          child: CircleAvatar(
            radius: isReply ? 16.r : 18.r,
            backgroundImage: buildAnonymousOrNetworkAvatar(
              isAnonymous: comment.isAnonymous,
              userId: comment.userId,
              fallbackId: comment.id,
              imageUrl: comment.profileImageUrl,
            ),
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: comment.isAnonymous
                            ? null
                            : () {
                          openSmartUserProfile(
                            context,
                            userId: comment.userId,
                            name: comment.name,
                            username: comment.username,
                            imageUrl: comment.profileImageUrl,
                          );
                        },
                        child: VerifiedNameRow(
                          name: displayName,
                          isPremium: !comment.isAnonymous && comment.isPremium,
                          style: nameStyle,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(comment.content, style: textStyle),
                    ],
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Text(timeText, style: metaStyle),
                    SizedBox(width: 14.w),
                    GestureDetector(
                      onTap: onReplyTap,
                      child: Text("Reply", style: replyStyle),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SendButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isLoading;

  const _SendButton({
    required this.onTap,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    const g1 = gradientBlue;
    const g2 = gradientPurple;

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 38.r,
        height: 38.r,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [g1, g2],
          ),
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
            width: 18.r,
            height: 18.r,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : Icon(
            Icons.send_rounded,
            size: 19.99.r,
            color: Colors.white.withOpacity(0.95),
          ),
        ),
      ),
    );
  }
}

class CommentItem {
  final int id;
  final int? parentId;
  final int userId;
  final String username;
  final String name;
  final String profileImageUrl;
  final String content;
  final bool isAnonymous;
  final String createdAt;
  final List<CommentItem> replies;
  final bool isPremium;

  const CommentItem({
    required this.id,
    required this.parentId,
    required this.userId,
    required this.username,
    required this.name,
    required this.profileImageUrl,
    required this.content,
    required this.isAnonymous,
    required this.createdAt,
    this.replies = const [],
    this.isPremium = false,
  });

  String get displayName => name.isNotEmpty ? name : username;

  CommentItem copyWith({
    int? id,
    int? parentId,
    int? userId,
    String? username,
    String? name,
    String? profileImageUrl,
    String? content,
    bool? isAnonymous,
    String? createdAt,
    List<CommentItem>? replies,
    bool? isPremium,
  }) {
    return CommentItem(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      name: name ?? this.name,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      content: content ?? this.content,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      createdAt: createdAt ?? this.createdAt,
      replies: replies ?? this.replies,
      isPremium: isPremium ?? this.isPremium,
    );
  }
}