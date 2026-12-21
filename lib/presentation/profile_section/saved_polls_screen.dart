import 'package:davebarzz/services/http_json_body.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/presentation/home/comments_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/other_profile_view.dart';
import 'package:davebarzz/presentation/home/poll_demographics_ui.dart';
import 'package:davebarzz/presentation/home/poll_options_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/reactors_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/vote_option_voters_view.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../config/api_constants.dart';
import '../../config/colors.dart';
import '../../gen/assets.gen.dart';
import '../common_widgets/anonymous_avatar_helper.dart';
import '../common_widgets/poll_sync_controller.dart';
import '../common_widgets/user_social_action_helper.dart';
import '../create_poll/binding/create_poll_binding.dart';
import '../create_poll/controller/create_poll_controller.dart';
import '../create_poll/create_image_per_option_poll_screen.dart';
import '../create_poll/create_single_image_poll_screen.dart';
import '../create_poll/create_text_only_poll_screen.dart';
import '../home/binding/other_profile_binding.dart';
import '../home/hashtag_polls_view.dart';
import '../home/home.dart';
import 'binding/saved_polls_binding.dart';
import 'controller/profile_controller.dart';
import 'controller/saved_polls_controller.dart';
import '../../services/poll_actions_api.dart';
import 'package:davebarzz/services/poll_share_tracker.dart';

class SavedPollsScreen extends StatefulWidget {
  const SavedPollsScreen({super.key});

  @override
  State<SavedPollsScreen> createState() => _SavedPollsScreenState();
}

class _SavedPollsScreenState extends State<SavedPollsScreen> {
  late final SavedPollsController controller;
  final SecureStorageService _secureStorageService = SecureStorageService();
  final PollSyncController pollSyncController = Get.find();
  late final ProfileController profileController;

  final Set<int> _votingPollIds = <int>{};
  final Set<int> _reactingPollIds = <int>{};
  final Set<String> _openingVoterListOptionIds = <String>{};
  final Set<int> _loadingTaggedPollIds = <int>{};

  final StreamController<int> _commentRefreshController =
  StreamController<int>.broadcast();
  final StreamController<int> _voteRefreshController =
  StreamController<int>.broadcast();

  @override
  void initState() {
    super.initState();

    SavedPollsBinding().dependencies();
    controller = Get.find<SavedPollsController>();
    profileController = Get.find<ProfileController>();

    // ✅ Every time SavedPollsScreen opens, refresh saved polls from API
    Future.microtask(() async {
      controller.polls.clear();
      controller.error.value = '';
      await controller.fetchSavedPolls();
    });
  }

  @override
  void dispose() {
    _commentRefreshController.close();
    _voteRefreshController.close();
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

  String _normalizeImageUrl(dynamic value) {
    final raw = (value ?? '').toString().trim();

    if (raw.isEmpty || raw == 'null') return '';

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }

    if (raw.startsWith('/')) {
      return '${ApiConstants.baseUrl}$raw';
    }

    return raw;
  }

  Future<bool> _submitVote({
    required int pollId,
    required int optionId,
    required bool isAnonymous,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/vote/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        writeJsonBody(request, jsonEncode({
          "option_id": optionId,
          "is_anonymous": isAnonymous,
        }));

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (responseBody.isEmpty) return true;

          final decoded = jsonDecode(responseBody);
          return decoded is Map<String, dynamic> && decoded['success'] == true;
        }

        return false;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  Future<bool> _submitReaction({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/react/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (responseBody.isEmpty) return true;

          final decoded = jsonDecode(responseBody);
          return decoded is Map<String, dynamic> && decoded['success'] == true;
        }

        return false;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  Future<bool> _toggleBookmark({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/bookmark/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (responseBody.isEmpty) return true;

          final decoded = jsonDecode(responseBody);
          return decoded is Map<String, dynamic> && decoded['success'] == true;
        }

        return false;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }


  Future<void> _sharePoll({
    required int pollId,
  }) async {
    PollShareTracker.record(pollId);
    final link = 'https://pollableapp.com/poll/$pollId';
    await Share.share(
      link,
      subject: 'Check out this poll',
    );
  }

  Future<void> _deletePollAndUpdate({
    required PollFeedItem item,
  }) async {
    final success = await _deletePoll(pollId: item.id);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete poll')),
      );
      return;
    }

    setState(() {
      controller.polls.removeWhere((e) => e.id == item.id);
    });

    try {
      pollSyncController.removePoll(item.id);
    } catch (_) {}

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Poll deleted successfully')),
    );
  }

  Future<bool> _deletePoll({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/');
      final client = HttpClient();

      try {
        final request = await client.deleteUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        writeJsonBody(request, jsonEncode({
          "poll_id": pollId,
        }));

        final response = await request.close();
        return response.statusCode == 204;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  Future<List<TaggedPersonItem>> _getTaggedPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/tag-people/');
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

        final people = (decoded['data'] as List?) ?? [];

        return people
            .whereType<Map<String, dynamic>>()
            .map((person) => TaggedPersonItem(
          id: _toInt(person['id']),
          name: (person['name'] ?? '').toString(),
          username: (person['username'] ?? '').toString(),
          phone: (person['phone'] ?? '').toString(),
          profileImageUrl: _normalizeImageUrl(
            person['full_image'] ??
                person['profile_image'] ??
                person['image'],
          ),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
        ))
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> _loadTaggedPeopleForPoll(PollFeedItem poll) async {
    if (_loadingTaggedPollIds.contains(poll.id)) return;
    if (poll.taggedPeople.isNotEmpty) return;

    _loadingTaggedPollIds.add(poll.id);

    try {
      final taggedPeople = await _getTaggedPeople(pollId: poll.id);
      if (!mounted) return;
      if (taggedPeople.isEmpty) return;

      setState(() {
        final index = controller.polls.indexWhere((e) => e.id == poll.id);
        if (index != -1) {
          controller.polls[index].taggedPeople = taggedPeople;
        } else {
          poll.taggedPeople = taggedPeople;
        }
      });

      pollSyncController.updatePoll(poll);
    } finally {
      _loadingTaggedPollIds.remove(poll.id);
    }
  }

  Future<List<VoterItem>> _getVotePeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/vote-people/?page_size=1000');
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

        final data = decoded['data'] as Map<String, dynamic>? ?? {};
        final people = (data['people'] as List?) ?? [];

        return people
            .whereType<Map<String, dynamic>>()
            .map((person) => VoterItem(
          userId: _toInt(person['user_id']),
          optionId: _toInt(person['option_id']),
          optionTitle: (person['option_title'] ?? '').toString(),
          name: (person['name'] ?? '').toString(),
          username: '@${(person['username'] ?? '').toString()}',
          imageUrl: (person['image'] ?? '').toString(),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
          votedAt: (person['voted_at'] ?? '').toString(),
        ))
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<List<ReactorItem>> _getReactPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/react-people/');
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

        final data = decoded['data'] as Map<String, dynamic>? ?? {};
        final people = (data['people'] as List?) ?? [];

        return people
            .whereType<Map<String, dynamic>>()
            .map((person) => ReactorItem(
          userId: _toInt(person['user_id']),
          username: '@${(person['username'] ?? '').toString()}',
          name: (person['name'] ?? '').toString(),
          imageUrl: (person['image'] ?? '').toString(),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
          reaction: (person['reaction'] ?? '').toString(),
          createdAt: (person['created_at'] ?? '').toString(),
        ))
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> _openOptionVoters({
    required BuildContext context,
    required PollFeedItem poll,
    required PollOption option,
  }) async {
    final lockKey = '${poll.id}_${option.id}';

    if (_openingVoterListOptionIds.contains(lockKey)) return;
    _openingVoterListOptionIds.add(lockKey);

    try {
      final voters = await _getVotePeople(pollId: poll.id);

      if (!mounted) return;

      setState(() {
        poll.votePeople = voters;

        if (voters.isNotEmpty) {
          final Map<int, int> countMap = <int, int>{};

          for (final voter in voters) {
            countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
          }

          for (final opt in poll.options) {
            opt.votes = countMap[opt.id] ?? 0;
          }
        }
      });

      pollSyncController.updatePoll(poll);

      final optionVoters =
      voters.where((voter) => voter.optionId == option.id).toList();

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VoteOptionVotersView(
            optionTitle: option.title,
            voters: optionVoters,
            pollId: poll.id,
            optionId: option.id,
            liveVoteStream: _voteRefreshController.stream,
            fetchVoters: _getVotePeople,
          ),
        ),
      );
    } finally {
      _openingVoterListOptionIds.remove(lockKey);
    }
  }

  Future<void> _openReactorsBottomSheet({
    required BuildContext context,
    required PollFeedItem poll,
  }) async {
    final reactors = await _getReactPeople(pollId: poll.id);

    if (!mounted) return;

    setState(() {
      poll.reactPeople = reactors;
      poll.likes = reactors.length;
    });

    pollSyncController.updatePoll(poll);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReactorsBottomSheet(
        reactors: reactors,
      ),
    );
  }

  Future<void> _vote({
    required PollFeedItem poll,
    required int optionIndex,
  }) async {
    if (poll.isVoted) return;
    if (_votingPollIds.contains(poll.id)) return;
    if (optionIndex < 0 || optionIndex >= poll.options.length) return;

    final selectedOption = poll.options[optionIndex];

    setState(() {
      _votingPollIds.add(poll.id);
    });

    final success = await _submitVote(
      pollId: poll.id,
      optionId: selectedOption.id,
      isAnonymous: poll.voteAnonymously,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _votingPollIds.remove(poll.id);
      });
      return;
    }

    setState(() {
      poll.isVoted = true;

      for (final opt in poll.options) {
        opt.isChosen = opt.id == selectedOption.id;
      }

      selectedOption.votes += 1;

      _votingPollIds.remove(poll.id);
    });

    final voters = await _getVotePeople(pollId: poll.id);

    if (!mounted) return;

    setState(() {
      poll.votePeople = voters;

      if (voters.isNotEmpty) {
        final Map<int, int> countMap = <int, int>{};

        for (final voter in voters) {
          countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
        }

        for (final opt in poll.options) {
          opt.votes = countMap[opt.id] ?? 0;
        }
      }
    });

    pollSyncController.updatePoll(poll);
    _voteRefreshController.add(poll.id);
  }

  void _openEditPoll(PollFeedItem item) {
    CreatePollBinding().dependencies();

    final controller = Get.find<CreatePollController>();
    controller.resetForm();
    controller.startEditPoll(item: item);

    Widget screen;

    switch (item.pollType) {
      case PollType.text:
        screen = const CreateTextOnlyPollScreen();
        break;
      case PollType.imageText:
        screen = const CreateSingleImagePollScreen();
        break;
      case PollType.image:
        screen = const CreateImagePerOptionPollScreen();
        break;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<void> _toggleReaction({
    required PollFeedItem poll,
  }) async {
    if (_reactingPollIds.contains(poll.id)) return;

    setState(() {
      _reactingPollIds.add(poll.id);
    });

    // Count before the request: the polls WebSocket can push the new
    // server count while the request is in flight, so don't add on top of it.
    final likesBeforeReact = poll.likes;
    final success = await _submitReaction(
      pollId: poll.id,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _reactingPollIds.remove(poll.id);
      });
      return;
    }

    setState(() {
      final wasReacted = poll.isReacted;
      poll.isReacted = !wasReacted;
      poll.likes =
      wasReacted ? (likesBeforeReact > 0 ? likesBeforeReact - 1 : 0) : likesBeforeReact + 1;

      poll.reactPeople = [];

      _reactingPollIds.remove(poll.id);
    });

    pollSyncController.updatePoll(poll);
  }

  List<String> _splitHashtags(String hashtagText) {
    return hashtagText
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e.startsWith('#'))
        .toList();
  }

  String _normalizeHashtagQuery(String hashtag) {
    return hashtag
        .replaceAll('#', '')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<PollSyncController>(
      builder: (_) {
        for (int i = 0; i < controller.polls.length; i++) {
          final updated = pollSyncController.getUpdatedPoll(controller.polls[i].id);
          if (updated != null) {
            controller.polls[i] = updated;
          }
        }

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () => context.screenPop(),
              icon: const Icon(Icons.arrow_back_ios_new),
            ),
            title: Text(
              "Saved Polls",
              style: ContextExtension(context).textTheme.headlineMedium,
            ),
            centerTitle: true,
            backgroundColor: context.colorScheme.surface,
            scrolledUnderElevation: 0,
          ),
          body: Column(
            children: [
              Divider(color: context.colorScheme.outline),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (controller.error.value.isNotEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          controller.error.value,
                          style: context.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  if (controller.polls.isEmpty) {
                    return Center(
                      child: Text(
                        "No saved polls",
                        style: context.bodyMedium,
                      ),
                    );
                  }

                  final polls = controller.polls
                      .where((poll) => !pollSyncController.isPollDeleted(poll.id))
                      .toList();

                  if (polls.isEmpty) {
                    return Center(
                      child: Text(
                        "No saved polls",
                        style: context.bodyMedium,
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: EdgeInsets.only(
                      left: 20.w,
                      right: 20.w,
                      top: 20.h,
                      bottom: 20.h,
                    ),
                    itemCount: polls.length,
                    separatorBuilder: (_, __) => SizedBox(height: 24.h),
                    itemBuilder: (context, index) {
                      final item = polls[index];
                      unawaited(_loadTaggedPeopleForPoll(item));
                      return _SavedPollCard(
                        item: item,
                        allPolls: polls,
                        splitHashtags: _splitHashtags,
                        normalizeHashtagQuery: _normalizeHashtagQuery,
                        onVote: (optionIndex) => _vote(
                          poll: item,
                          optionIndex: optionIndex,
                        ),
                        onOptionTap: (optionIndex) {
                          if (optionIndex < 0 || optionIndex >= item.options.length) {
                            return;
                          }
                          _openOptionVoters(
                            context: context,
                            poll: item,
                            option: item.options[optionIndex],
                          );
                        },
                        onReactTap: () => _toggleReaction(
                          poll: item,
                        ),
                        onReactCountTap: () => _openReactorsBottomSheet(
                          context: context,
                          poll: item,
                        ),
                        onCommentTap: () {
                          showCommentsBottomSheet(
                            context,
                            pollId: item.id,
                            allowComment: item.allowComment,
                            profileImageUrl: profileController.fullImageUrl,
                            liveCommentStream: _commentRefreshController.stream,
                            onCommentCountChanged: (count) {
                              if (!mounted) return;
                              setState(() {
                                item.comments = count;
                              });
                              pollSyncController.updatePoll(item);
                              _commentRefreshController.add(item.id);
                            },
                          );
                        },
                        onAnonymousVoteChanged: (value) {
                          setState(() {
                            item.voteAnonymously = value;
                          });
                          pollSyncController.updatePoll(item);
                        },
                        onBookmarkTap: () async {
                          final wasBookmarked = item.isBookmarked;
                          final success = await _toggleBookmark(pollId: item.id);

                          if (!mounted) return;

                          if (!success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Failed to update bookmark'),
                              ),
                            );
                            return;
                          }

                          setState(() {
                            item.isBookmarked = !wasBookmarked;

                            // ✅ Saved Polls screen:
                            // Bookmark remove korle ei screen theke poll ta shathe shathe remove hobe.
                            if (wasBookmarked && !item.isBookmarked) {
                              controller.polls.removeWhere((poll) => poll.id == item.id);
                            }
                          });

                          pollSyncController.updatePoll(item);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                item.isBookmarked ? 'Bookmark added' : 'Bookmark removed',
                              ),
                            ),
                          );
                        },
                        onReportTap: (reason) async {
                          final success = await PollActionsApi.reportPoll(pollId: item.id, reason: reason);

                          if (!mounted) return;

                          if (success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Poll reported successfully'),
                              ),
                            );
                          }
                        },
                        onShareTap: () => _sharePoll(
                          pollId: item.id,
                        ),
                        onEditPollTap: () => _openEditPoll(item),
                        onDeletePollTap: () => _deletePollAndUpdate(item: item),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SavedPollCard extends StatelessWidget {
  final PollFeedItem item;
  final List<PollFeedItem> allPolls;
  final List<String> Function(String hashtagText) splitHashtags;
  final String Function(String hashtag) normalizeHashtagQuery;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;
  final VoidCallback onReactTap;
  final VoidCallback onReactCountTap;
  final VoidCallback onCommentTap;
  final ValueChanged<bool> onAnonymousVoteChanged;
  final VoidCallback onBookmarkTap;
  final ValueChanged<String> onReportTap;
  final VoidCallback onShareTap;
  final VoidCallback onEditPollTap;
  final VoidCallback onDeletePollTap;

  const _SavedPollCard({
    required this.item,
    required this.allPolls,
    required this.splitHashtags,
    required this.normalizeHashtagQuery,
    required this.onVote,
    required this.onOptionTap,
    required this.onReactTap,
    required this.onReactCountTap,
    required this.onCommentTap,
    required this.onAnonymousVoteChanged,
    required this.onBookmarkTap,
    required this.onReportTap,
    required this.onShareTap,
    required this.onEditPollTap,
    required this.onDeletePollTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SavedPollHeader(
          item: item,
          onAnonymousVoteChanged: onAnonymousVoteChanged,
          onBookmarkTap: onBookmarkTap,
          onReportTap: onReportTap,
          onShareTap: onShareTap,
          onEditPollTap: onEditPollTap,
          onDeletePollTap: onDeletePollTap,
        ),
        SizedBox(height: 8.h),
        Text(
          item.question,
          style: context.bodyMedium?.copyWith(
            height: 1.5,
          ),
        ),
        if (item.hashtag.trim().isNotEmpty) ...[
          SizedBox(height: 6.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 4.h,
            children: splitHashtags(item.hashtag).map((tag) {
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HashtagPollsView(
                        hashtag: tag,
                        allPolls: allPolls,
                        initialQuery: normalizeHashtagQuery(tag),
                      ),
                    ),
                  );
                },
                child: Text(
                  tag,
                  style: context.bodyMedium!.copyWith(
                    color: appTextBlue,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        SizedBox(height: 10.h),
        _SavedPollBody(
          item: item,
          onVote: onVote,
          onOptionTap: onOptionTap,
        ),
        SizedBox(height: 15.h),
        _SavedActionsRow(
          likes: item.likes,
          comments: item.comments,
          isReacted: item.isReacted,
          onReactTap: onReactTap,
          onReactCountTap: onReactCountTap,
          onCommentTap: onCommentTap,
          onPollTap: () {
            showPollDemographicsBottomSheet(
              context,
              pollId: item.id,
            );
          },
          onShareTap: onShareTap,
        ),
      ],
    );
  }
}

class _SavedPollHeader extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<bool> onAnonymousVoteChanged;
  final VoidCallback onBookmarkTap;
  final ValueChanged<String> onReportTap;
  final VoidCallback onShareTap;
  final VoidCallback onEditPollTap;
  final VoidCallback onDeletePollTap;

  const _SavedPollHeader({
    required this.item,
    required this.onAnonymousVoteChanged,
    required this.onBookmarkTap,
    required this.onReportTap,
    required this.onShareTap,
    required this.onEditPollTap,
    required this.onDeletePollTap,
  });

  String _displayName(TaggedPersonItem person) {
    return person.name.trim().isNotEmpty
        ? person.name.trim()
        : person.username.replaceAll('@', '').trim();
  }

  String _displayUsername(TaggedPersonItem person) {
    final username = person.username.trim();
    if (username.isEmpty) return '';
    return username.startsWith('@') ? username : '@$username';
  }

  ImageProvider _taggedPersonAvatar(TaggedPersonItem person) {
    final raw = person.profileImageUrl.trim();

    if (raw.isEmpty || raw == 'null') {
      return AssetImage(Assets.images.dummyProfileImageLogo);
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return NetworkImage(raw);
    }

    if (raw.startsWith('/')) {
      return NetworkImage('${ApiConstants.baseUrl}$raw');
    }

    return NetworkImage(raw);
  }

  void _goToOtherProfile(BuildContext context) {
    if (item.isAnonymous) return;
    if (item.isMyPoll) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          OtherProfileBinding().dependencies();
          return OtherProfileView(
            userId: item.userId,
            userName: item.userName,
            userHandle: item.userHandle,
            profileImageUrl: item.profileImageUrl ?? "",
          );
        },
      ),
    );
  }

  void _goToTaggedProfile(BuildContext context, TaggedPersonItem person) {
    if (person.id == 0) return;

    final displayName = _displayName(person);
    final displayUsername = _displayUsername(person);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          OtherProfileBinding().dependencies();
          return OtherProfileView(
            userId: person.id,
            userName: displayName,
            userHandle: displayUsername,
            profileImageUrl: person.profileImageUrl,
          );
        },
      ),
    );
  }

  void _showTaggedPeoplePopup(
      BuildContext context,
      List<TaggedPersonItem> people,
      ) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          constraints: BoxConstraints(maxHeight: 420.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tagged People',
                        style: context.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(
                        Icons.close,
                        size: 20.r,
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: people.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    color: appDarkBorder.withOpacity(0.3),
                  ),
                  itemBuilder: (context, index) {
                    final person = people[index];

                    final displayName = _displayName(person);
                    final displayUsername = _displayUsername(person);

                    return ListTile(
                      onTap: () {
                        Navigator.pop(context);

                        openSmartUserProfile(
                          context,
                          userId: person.id,
                          name: _displayName(person),
                          username: _displayUsername(person),
                          imageUrl: person.profileImageUrl,
                        );
                      },
                      leading: CircleAvatar(
                        radius: 22.r,
                        backgroundImage: _taggedPersonAvatar(person),
                      ),
                      title: VerifiedNameRow(
                        name: _displayName(person),
                        isPremium: person.isPremium,
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: _displayUsername(person).isEmpty
                          ? null
                          : Text(
                        _displayUsername(person),
                        style: context.bodySmall,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FollowIconButton(
                            userId: person.id,
                            initialFollowing: person.isFollowing,
                          ),
                          SizedBox(width: 8.w),
                          UserActionMoreButton(
                            userId: person.id,
                            name: _displayName(person),
                            username: _displayUsername(person),
                            imageUrl: person.profileImageUrl,
                            initialFollowing: person.isFollowing,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InlineSpan _buildTaggedTitle(BuildContext context) {
    final nameStyle = context.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );

    final normalStyle = context.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
    );

    final taggedPeople = item.taggedPeople;

    TextSpan creatorNameSpan() {
      return TextSpan(
        text: item.userName,
        style: nameStyle,
        recognizer: TapGestureRecognizer()
          ..onTap = item.isAnonymous ? null : () => _goToOtherProfile(context),
      );
    }

    if (taggedPeople.isEmpty) {
      return creatorNameSpan();
    }

    if (taggedPeople.length == 1) {
      final person = taggedPeople[0];

      return TextSpan(
        children: [
          creatorNameSpan(),
          TextSpan(text: ' with ', style: normalStyle),
          TextSpan(
            text: person.name,
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person),
          ),
        ],
      );
    }

    final firstPerson = taggedPeople[0];
    final otherPeople = taggedPeople.sublist(1);

    return TextSpan(
      children: [
        creatorNameSpan(),
        TextSpan(text: ' with ', style: normalStyle),
        TextSpan(
          text: firstPerson.name,
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _goToTaggedProfile(context, firstPerson),
        ),
        TextSpan(text: ' and ', style: normalStyle),
        TextSpan(
          text: '${otherPeople.length} other${otherPeople.length > 1 ? 's' : ''}',
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _showTaggedPeoplePopup(context, otherPeople),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: item.isAnonymous ? null : () => _goToOtherProfile(context),
          child: CircleAvatar(
            radius: 16.r,
            backgroundImage: buildAnonymousOrNetworkAvatar(
              isAnonymous: item.isAnonymous,
              userId: item.userId,
              fallbackId: item.id,
              imageUrl: item.profileImageUrl,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                text: _buildTaggedTitle(context),
              ),
              Text(
                item.timeAgo,
                style: context.bodySmall,
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => showPollOptionsBottomSheet(
            context,
            item: item,
            onAnonymousVoteChanged: onAnonymousVoteChanged,
            onBookmarkTap: onBookmarkTap,
            onReportTap: onReportTap,
            onShareTap: onShareTap,
            onEditPollTap: onEditPollTap,
            onDeletePollTap: onDeletePollTap,
          ),
          child: Icon(
            Icons.more_vert,
            color: context.colorScheme.onSurface.withAlpha(180),
            size: 20.r,
          ),
        ),
      ],
    );
  }
}

class _SavedPollBody extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  const _SavedPollBody({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
  });

  /// Height of [count] stacked 58h options with 10h gaps; 0 when there are
  /// none (a header-image-only poll), never negative.
  static double _optionsHeight(int count) =>
      count <= 0 ? 0 : (count * 58.h) + ((count - 1) * 10.h);

  @override
  Widget build(BuildContext context) {
    switch (item.pollType) {
      case PollType.text:
        return SizedBox(
          height: _optionsHeight(item.options.length),
          child: _SavedTextPoll(
            item: item,
            onVote: onVote,
            onOptionTap: onOptionTap,
          ),
        );

      case PollType.image:
        final count = item.options.length;
        double height;
        if (count <= 2) {
          height = item.isVoted ? 260.h : 220.h;
        } else if (count == 3) {
          height = 320.h;
        } else {
          height = 360.h;
        }

        return SizedBox(
          height: height,
          child: _SavedImagePoll(
            item: item,
            onVote: onVote,
            onOptionTap: onOptionTap,
          ),
        );

      case PollType.imageText:
        return Column(
          children: [
            _SavedHeaderImage(url: item.headerImageUrl),
            if (item.options.isNotEmpty) SizedBox(height: 12.h),
            SizedBox(
              height: _optionsHeight(item.options.length),
              child: _SavedTextPoll(
                item: item,
                onVote: onVote,
                onOptionTap: onOptionTap,
              ),
            ),
          ],
        );
    }
  }
}

class _SavedTextPoll extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  const _SavedTextPoll({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalVotes = item.totalVotes;

    if (!item.isVoted) {
      return Column(
        children: List.generate(item.options.length, (i) {
          final opt = item.options[i];
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: i == item.options.length - 1 ? 0 : 10.h,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(8.r),
                onTap: () => onVote(i),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: context.colorScheme.outline.withAlpha(120),
                      width: 1,
                    ),
                    color: Colors.transparent,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      opt.title,
                      style: context.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      );
    }

    return Column(
      children: List.generate(item.options.length, (i) {
        final opt = item.options[i];
        final percent = totalVotes == 0 ? 0.0 : (opt.votes / totalVotes);
        final percentText = (percent * 100).round();
        final isSelected = opt.isChosen;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: i == item.options.length - 1 ? 0 : 10.h,
            ),
            child: _SavedResultProgressTile(
              title: opt.title,
              votesText: "${opt.votes} votes",
              percentText: "$percentText%",
              percent: percent,
              isSelected: isSelected,
              onTap: () => onOptionTap(i),
            ),
          ),
        );
      }),
    );
  }
}

class _SavedResultProgressTile extends StatefulWidget {
  final String title;
  final String votesText;
  final String percentText;
  final double percent;
  final bool isSelected;
  final VoidCallback onTap;

  const _SavedResultProgressTile({
    required this.title,
    required this.votesText,
    required this.percentText,
    required this.percent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_SavedResultProgressTile> createState() => _SavedResultProgressTileState();
}

class _SavedResultProgressTileState extends State<_SavedResultProgressTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: widget.percent,
    ).animate(_controller);

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _SavedResultProgressTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.percent != widget.percent) {
      _animation = Tween<double>(
        begin: 0.0,
        end: widget.percent,
      ).animate(_controller);
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = context.colorScheme.outline.withAlpha(110);

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: border),
          color: Colors.white.withOpacity(0.04),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.r),
          child: Stack(
            children: [
              AnimatedBuilder(
                animation: _animation,
                builder: (context, child) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: _animation.value.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: widget.isSelected
                              ? const LinearGradient(
                            colors: [Color(0xFFBE9DF6), Color(0xFFA5C7F1)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          )
                              : null,
                          color: widget.isSelected
                              ? null
                              : Colors.white.withOpacity(0.10),
                        ),
                      ),
                    ),
                  );
                },
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: Center(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.title,
                          style: context.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(widget.votesText, style: context.bodySmall),
                      SizedBox(width: 10.w),
                      Text(
                        widget.percentText,
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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

class _SavedRankedImageOption {
  final PollOption option;
  final double percent;

  _SavedRankedImageOption({
    required this.option,
    required this.percent,
  });
}

class _SavedImagePoll extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  const _SavedImagePoll({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
  });

  int _originalIndexOf(PollOption option) {
    return item.options.indexWhere((e) => e.id == option.id);
  }

  int _flexFromPercent(double percent) {
    return ((percent * 100).round() + 20).clamp(20, 120);
  }

  Widget _networkImageTile(BuildContext context, String image) {
    if (image.trim().isEmpty) {
      return Container(
        color: context.colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.broken_image_outlined),
      );
    }

    return Image.network(
      image,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: context.colorScheme.surfaceContainerHighest,
        child: const Icon(Icons.broken_image_outlined),
      ),
    );
  }

  Widget _buildUnvotedImageOption(
      BuildContext context,
      PollOption option,
      int index,
      ) {
    return GestureDetector(
      onTap: () => onVote(index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _networkImageTile(context, option.imageUrl ?? ''),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0),
                    Colors.black.withOpacity(0.75),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12.w,
              right: 12.w,
              bottom: 10.h,
              child: Text(
                option.title,
                style: context.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVotedImageTile(
      BuildContext context,
      _SavedRankedImageOption data,
      ) {
    final percentText = '${(data.percent * 100).round()}%';
    final votesText = '(${data.option.votes} Votes)';

    return GestureDetector(
      onTap: () => onOptionTap(_originalIndexOf(data.option)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _networkImageTile(context, data.option.imageUrl ?? ''),
            Container(color: Colors.black.withOpacity(0.22)),
            if (data.option.isChosen)
              Container(
                color: gradientPurple.withOpacity(0.28),
              ),
            if (data.option.isChosen)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6.r),
                    border: Border.all(
                      color: gradientBlue,
                      width: 2,
                    ),
                  ),
                ),
              ),
            Center(
              child: Container(
                width: 90.r,
                height: 90.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.35),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      percentText,
                      style: context.bodyLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      votesText,
                      style: context.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12.w,
              right: 12.w,
              bottom: 10.h,
              child: Text(
                data.option.title,
                style: context.bodySmall?.copyWith(
                  color: Colors.white.withOpacity(0.95),
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (item.options.isEmpty) {
      return const SizedBox.shrink();
    }

    if (!item.isVoted) {
      return GridView.builder(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 4.w,
          mainAxisSpacing: 4.h,
          childAspectRatio: 0.98,
        ),
        itemCount: item.options.length,
        itemBuilder: (context, index) {
          return _buildUnvotedImageOption(
            context,
            item.options[index],
            index,
          );
        },
      );
    }

    final totalVotes = item.totalVotes;
    final rankedOptions = item.options.map((option) {
      final percent = totalVotes == 0 ? 0.0 : option.votes / totalVotes;
      return _SavedRankedImageOption(
        option: option,
        percent: percent,
      );
    }).toList();

    if (rankedOptions.length == 1) {
      final first = rankedOptions[0];
      return _buildVotedImageTile(context, first);
    }

    if (rankedOptions.length == 2) {
      final first = rankedOptions[0];
      final second = rankedOptions[1];

      return Row(
        children: [
          Expanded(
            flex: _flexFromPercent(first.percent),
            child: _buildVotedImageTile(context, first),
          ),
          SizedBox(width: 4.w),
          Expanded(
            flex: _flexFromPercent(second.percent),
            child: _buildVotedImageTile(context, second),
          ),
        ],
      );
    }

    final first = rankedOptions[0];
    final second = rankedOptions.length > 1 ? rankedOptions[1] : rankedOptions[0];
    final third = rankedOptions.length > 2 ? rankedOptions[2] : rankedOptions[0];
    final fourth = rankedOptions.length > 3 ? rankedOptions[3] : rankedOptions[1];

    final leftMax = first.percent > third.percent ? first.percent : third.percent;
    final rightMax = second.percent > fourth.percent ? second.percent : fourth.percent;

    return Row(
      children: [
        Expanded(
          flex: _flexFromPercent(leftMax),
          child: Column(
            children: [
              Expanded(
                flex: _flexFromPercent(first.percent),
                child: _buildVotedImageTile(context, first),
              ),
              SizedBox(height: 4.h),
              Expanded(
                flex: _flexFromPercent(third.percent),
                child: _buildVotedImageTile(context, third),
              ),
            ],
          ),
        ),
        SizedBox(width: 4.w),
        Expanded(
          flex: _flexFromPercent(rightMax),
          child: Column(
            children: [
              Expanded(
                flex: _flexFromPercent(second.percent),
                child: _buildVotedImageTile(context, second),
              ),
              SizedBox(height: 4.h),
              Expanded(
                flex: _flexFromPercent(fourth.percent),
                child: _buildVotedImageTile(context, fourth),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SavedHeaderImage extends StatelessWidget {
  final String? url;

  const _SavedHeaderImage({required this.url});

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url!,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _SavedActionsRow extends StatelessWidget {
  final int likes;
  final int comments;
  final bool isReacted;
  final VoidCallback onReactTap;
  final VoidCallback onReactCountTap;
  final VoidCallback onCommentTap;
  final VoidCallback onPollTap;
  final VoidCallback onShareTap;

  const _SavedActionsRow({
    required this.likes,
    required this.comments,
    required this.isReacted,
    required this.onReactTap,
    required this.onReactCountTap,
    required this.onCommentTap,
    required this.onPollTap,
    required this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = context.colorScheme.onSurface.withAlpha(180);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _SavedReactActionIcon(
          isReacted: isReacted,
          label: likes.toString(),
          onTap: onReactTap,
          onCountTap: onReactCountTap,
        ),
        _SavedSvgActionIcon(
          svgPath: 'images/ic_comment.svg',
          label: comments.toString(),
          color: iconColor,
          onTap: onCommentTap,
          onLabelTap: onCommentTap,
        ),
        _SavedSvgActionIcon(
          svgPath: 'images/ic_poll.svg',
          label: '',
          color: iconColor,
          onTap: onPollTap,
        ),
        GestureDetector(
          onTap: onShareTap,
          child: SvgPicture.asset(
            'images/ic_share.svg',
            width: 22.r,
            height: 22.r,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
        ),
      ],
    );
  }
}

class _SavedReactActionIcon extends StatelessWidget {
  final bool isReacted;
  final String label;
  final VoidCallback onTap;
  final VoidCallback onCountTap;

  const _SavedReactActionIcon({
    required this.isReacted,
    required this.label,
    required this.onTap,
    required this.onCountTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = Colors.red;
    final normalColor = context.colorScheme.onSurface.withAlpha(180);

    return Row(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Icon(
            isReacted ? Icons.favorite : Icons.favorite_border,
            size: 24.r,
            color: isReacted ? activeColor : normalColor,
          ),
        ),
        SizedBox(width: 8.w),
        GestureDetector(
          onTap: onCountTap,
          child: Text(
            label,
            style: context.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _SavedSvgActionIcon extends StatelessWidget {
  final String svgPath;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onLabelTap;

  const _SavedSvgActionIcon({
    required this.svgPath,
    required this.label,
    required this.color,
    required this.onTap,
    this.onLabelTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onTap,
          child: SvgPicture.asset(
            svgPath,
            width: 22.r,
            height: 22.r,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          ),
        ),
        if (label.isNotEmpty) ...[
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: onLabelTap ?? onTap,
            child: Text(
              label,
              style: context.bodyMedium,
            ),
          ),
        ],
      ],
    );
  }
}