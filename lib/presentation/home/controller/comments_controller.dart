import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/poll/comment_model.dart';
import '../../../domain/repositories/poll_repository.dart';

class CommentsController extends GetxController {
  final PollRepository pollRepository;
  final int pollId;

  CommentsController({
    required this.pollRepository,
    required this.pollId,
  });

  final TextEditingController commentController = TextEditingController();

  final comments = <CommentModel>[].obs;
  final isLoading = false.obs;
  final isSending = false.obs;
  final replyToComment = Rxn<CommentModel>();

  @override
  void onInit() {
    super.onInit();
    loadComments();
  }

  Future<void> loadComments() async {
    try {
      isLoading.value = true;
      final result = await pollRepository.getComments(pollId: pollId);
      comments.assignAll(result);
    } finally {
      isLoading.value = false;
    }
  }

  void setReply(CommentModel comment) {
    replyToComment.value = comment;
  }

  void clearReply() {
    replyToComment.value = null;
  }

  Future<String?> sendComment({
    bool isAnonymous = false,
  }) async {
    final text = commentController.text.trim();
    if (text.isEmpty) return null;

    try {
      isSending.value = true;

      final result = await pollRepository.addComment(
        pollId: pollId,
        content: text,
        parentCommentId: replyToComment.value?.id,
        isAnonymous: replyToComment.value != null ? isAnonymous : null,
      );

      comments.add(result);
      commentController.clear();
      replyToComment.value = null;
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSending.value = false;
    }
  }

  int get totalComments => comments.length;

  @override
  void onClose() {
    commentController.dispose();
    super.onClose();
  }
}