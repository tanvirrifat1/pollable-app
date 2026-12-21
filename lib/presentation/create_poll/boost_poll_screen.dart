import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/create_poll/widgets/create_poll_dynamic_card.dart';
import 'package:davebarzz/presentation/create_poll/widgets/interactive_create_poll_dynamic_card.dart';
import 'package:davebarzz/presentation/home/home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:davebarzz/services/secure_storage_service.dart';

import 'controller/create_poll_controller.dart';

class BoostPollScreen extends StatefulWidget {
  final PollFeedItem? item;

  const BoostPollScreen({
    super.key,
    this.item,
  });

  @override
  State<BoostPollScreen> createState() => _BoostPollScreenState();
}

class _BoostPollScreenState extends State<BoostPollScreen>
    with WidgetsBindingObserver {
  // Server prices (GET /billing/boost/plans/); these are only shown until
  // they load and match the server's table.
  List<_BoostOption> _options = const [
    _BoostOption(durationDays: 1, amount: 5),
    _BoostOption(durationDays: 2, amount: 8),
    _BoostOption(durationDays: 3, amount: 12),
    _BoostOption(durationDays: 5, amount: 18),
    _BoostOption(durationDays: 7, amount: 22),
    _BoostOption(durationDays: 10, amount: 28),
    _BoostOption(durationDays: 15, amount: 40),
  ];

  _BoostOption _selectedOption = const _BoostOption(durationDays: 1, amount: 5);

  CreatePollController? controller;
  final SecureStorageService _storage = SecureStorageService();

  Map<String, dynamic> _summary = const {};
  DateTime? _boostedUntil;
  bool _isStarting = false;
  bool _awaitingPayment = false;

  bool get _hasCreatePollController => Get.isRegistered<CreatePollController>();

  int? get _pollId => widget.item?.id ?? controller?.createdPoll?.id;

  bool get _isBoosted =>
      _boostedUntil != null && _boostedUntil!.isAfter(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_hasCreatePollController) {
      controller = Get.find<CreatePollController>();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAll());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from Stripe Checkout: the return page has already confirmed the
    // payment with the server, so reload the boost status.
    if (state == AppLifecycleState.resumed && _awaitingPayment) {
      _awaitingPayment = false;
      _loadBoostStatus(afterPayment: true);
    }
  }

  Future<Map<String, dynamic>?> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final token = await _storage.getAccessToken();
    final client = HttpClient();
    try {
      final uri = Uri.parse('${ApiConstants.baseUrl}$path');
      final request =
          method == 'POST' ? await client.postUrl(uri) : await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null && token.toString().isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        // Fixed Content-Length: Daphne does not read chunked bodies.
        final bytes = utf8.encode(jsonEncode(body));
        request.headers.contentType = ContentType.json;
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      final decoded = text.isEmpty ? null : jsonDecode(text);
      final map = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
      map['_status'] = response.statusCode;
      return map;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadPlans(), _loadInsights(), _loadBoostStatus()]);
  }

  Future<void> _loadPlans() async {
    final res = await _request('GET', '/billing/boost/plans/');
    final data = res?['data'];
    if (!mounted || data is! List) return;
    final plans = data
        .whereType<Map>()
        .map((e) => _BoostOption(
              durationDays: (e['duration_days'] as num?)?.toInt() ?? 0,
              amount: double.tryParse('${e['price']}') ?? 0,
            ))
        .where((e) => e.durationDays > 0 && e.amount > 0)
        .toList();
    if (plans.isEmpty) return;
    setState(() {
      _options = plans;
      _selectedOption = plans.firstWhere(
        (e) => e.durationDays == _selectedOption.durationDays,
        orElse: () => plans.first,
      );
    });
  }

  Future<void> _loadInsights() async {
    final id = _pollId;
    if (id == null) return;
    final res = await _request('GET', '/polls/$id/insights/');
    final summary = (res?['data'] as Map?)?['interaction_summary'];
    if (!mounted || summary is! Map) return;
    setState(() => _summary = Map<String, dynamic>.from(summary));
  }

  Future<void> _loadBoostStatus({bool afterPayment = false}) async {
    final id = _pollId;
    if (id == null) return;
    final res = await _request('GET', '/billing/boost/$id/');
    if (!mounted) return;
    final data = res?['data'];
    DateTime? until;
    if (res?['_status'] == 200 && data is Map && data['is_active'] == true) {
      until = DateTime.tryParse('${data['expires_at']}')?.toLocal();
    }
    setState(() => _boostedUntil = until);
    if (afterPayment) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isBoosted
              ? 'Your poll is boosted!'
              : 'Payment not completed. Your poll was not boosted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _startBoost() async {
    final id = _pollId;
    if (id == null || _isStarting) return;
    setState(() => _isStarting = true);
    final res = await _request('POST', '/billing/boost/', body: {
      'poll_id': id,
      'duration_days': _selectedOption.durationDays,
      'return_to': 'app',
    });
    if (!mounted) return;
    setState(() => _isStarting = false);

    final url = (res?['data'] as Map?)?['checkout_url']?.toString();
    if (res?['_status'] != 200 || url == null || url.isEmpty) {
      final message = res?['message']?.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message != null && message.isNotEmpty
              ? message
              : 'Could not start the boost. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _awaitingPayment = true;
    final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _awaitingPayment = false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the payment page.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _count(String key, int fallback) {
    final value = _summary[key];
    if (value is int) return '$value';
    return '${int.tryParse('$value') ?? fallback}';
  }

  Future<void> _openDurationSheet() async {
    final selected = await showModalBottomSheet<_BoostOption>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(
        ContextExtension(context).isDarkMode ? 0.58 : 0.38,
      ),
      builder: (context) => _DurationPricingBottomSheet(
        options: _options,
        selectedOption: _selectedOption,
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedOption = selected;
      });
    }
  }

  Widget _scaffold(PollFeedItem item) {
    return _BoostPollScaffold(
      isDark: ContextExtension(context).isDarkMode,
      item: item,
      selectedOption: _selectedOption,
      onOpenDurationSheet: _openDurationSheet,
      insightsShares: _count('shares', 0),
      insightsReactions: _count('reactions', item.likes),
      insightsComments: _count('comments', item.comments),
      insightsSaves: _count('bookmarks', item.isBookmarked ? 1 : 0),
      insightsVotes: _count('votes', item.totalVotes),
      boostedUntil: _isBoosted ? _boostedUntil : null,
      isStarting: _isStarting,
      onBoostNow: _startBoost,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    if (widget.item == null && _hasCreatePollController && controller != null) {
      return GetBuilder<CreatePollController>(
        builder: (pollController) =>
            _scaffold(pollController.buildDynamicPollFeedItem()),
      );
    }

    final item = widget.item;
    if (item == null) {
      return Scaffold(
        backgroundColor: isDark ? appDarkBackground : appLightBackground,
        appBar: AppBar(
          backgroundColor: isDark ? appDarkBackground : appLightBackground,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            onPressed: context.screenPop,
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 20.sp,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
          ),
        ),
        body: const Center(
          child: Text('Poll data not found'),
        ),
      );
    }

    return _scaffold(item);
  }
}

class _BoostPollScaffold extends StatelessWidget {
  final bool isDark;
  final PollFeedItem item;
  final _BoostOption selectedOption;
  final VoidCallback onOpenDurationSheet;
  final String insightsShares;
  final String insightsReactions;
  final String insightsComments;
  final String insightsSaves;
  final String insightsVotes;
  final DateTime? boostedUntil;
  final bool isStarting;
  final VoidCallback onBoostNow;

  const _BoostPollScaffold({
    required this.isDark,
    required this.item,
    required this.selectedOption,
    required this.onOpenDurationSheet,
    required this.insightsShares,
    required this.insightsReactions,
    required this.insightsComments,
    required this.insightsSaves,
    required this.insightsVotes,
    required this.boostedUntil,
    required this.isStarting,
    required this.onBoostNow,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: isDark ? appDarkBackground : appLightBackground,
      appBar: AppBar(
        backgroundColor: isDark ? appDarkBackground : appLightBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          onPressed: context.screenPop,
          icon: Icon(
            Icons.arrow_back_ios_new,
            size: 20.sp,
            color: isDark ? appDarkTextPrimary : appLightTextPrimary,
          ),
        ),
        title: Text(
          'Boost Poll',
          style: ContextExtension(context).textTheme.headlineMedium,
        ),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1.h),
          child: Container(
            height: 1.h,
            color: isDark ? appDarkBorder : appLightBorder,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InteractiveCreatePollDynamicCard(
                item: item,
                showInsightAndBoostRow: false,
                showActions: true,
              ),
              verticalSpace(30),
              Text(
                'Poll Insights',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
              verticalSpace(22),
              _BoostInsightRow(title: 'Shares', value: insightsShares),
              verticalSpace(16),
              _BoostInsightRow(title: 'Reactions', value: insightsReactions),
              verticalSpace(16),
              _BoostInsightRow(title: 'Comments', value: insightsComments),
              verticalSpace(16),
              _BoostInsightRow(title: 'Saves', value: insightsSaves),
              verticalSpace(16),
              _BoostInsightRow(title: 'Total Votes', value: insightsVotes),
              verticalSpace(30),
              Text(
                'Boost Duration',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
              verticalSpace(16),
              _BoostDurationDropdown(
                selectedOption: selectedOption,
                onTap: onOpenDurationSheet,
              ),
              if (boostedUntil != null) ...[
                verticalSpace(18),
                Row(
                  children: [
                    const Icon(Icons.rocket_launch_rounded, size: 18, color: gradientPurple),
                    horizontalSpace(8),
                    Expanded(
                      child: Text(
                        'Boosted until ${DateFormat.yMMMd().format(boostedUntil!)}. '
                        'Boosting again adds to the remaining time.',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: isDark ? appDarkTextSecondary : appLightTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              verticalSpace(34),
              _BoostNowButton(
                label: isStarting
                    ? 'Opening checkout...'
                    : boostedUntil != null
                        ? 'Extend Boost'
                        : 'Boost Poll Now',
                onTap: isStarting ? null : onBoostNow,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BoostInsightRow extends StatelessWidget {
  final String title;
  final String value;

  const _BoostInsightRow({
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.w400,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w400,
            color: isDark ? appDarkTextPrimary : appLightTextPrimary,
          ),
        ),
      ],
    );
  }
}

class _BoostDurationDropdown extends StatelessWidget {
  final _BoostOption selectedOption;
  final VoidCallback onTap;

  const _BoostDurationDropdown({
    required this.selectedOption,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 46.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(
            color: isDark ? appDarkBorder : appLightBorder,
            width: 1.w,
          ),
        ),
        child: Row(
          children: [
            Text(
              selectedOption.days,
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w400,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            horizontalSpace(12),
            _PriceTag(price: selectedOption.price),
            const Spacer(),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 24.sp,
              color: isDark ? appDarkTextSecondary : appLightTextSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _BoostNowButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _BoostNowButton({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 46.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [gradientBlue, gradientPurple],
          ),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _DurationPricingBottomSheet extends StatelessWidget {
  final List<_BoostOption> options;
  final _BoostOption selectedOption;

  const _DurationPricingBottomSheet({
    required this.options,
    required this.selectedOption,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 24.h),
      decoration: BoxDecoration(
        color: isDark ? appDarkCardBG : appLightBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(26.r),
          topRight: Radius.circular(26.r),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            verticalSpace(24),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Duration & Pricing',
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
            ),
            verticalSpace(18),
            ...options.map(
                  (option) => GestureDetector(
                onTap: () => Navigator.pop(context, option),
                child: Container(
                  margin: EdgeInsets.only(bottom: 10.h),
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                  decoration: BoxDecoration(
                    color: selectedOption == option
                        ? (isDark ? appDarkBackground : const Color(0xFFF8FAFC))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: selectedOption == option
                          ? const Color(0xFF4F7BFF)
                          : (isDark ? appDarkBorder : appLightBorder),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          option.days,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w500,
                            color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                          ),
                        ),
                      ),
                      _PriceTag(price: option.price),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceTag extends StatelessWidget {
  final String price;

  const _PriceTag({
    required this.price,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [gradientBlue, gradientPurple],
        ),
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        price,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _BoostOption {
  final int durationDays;
  final double amount;

  const _BoostOption({
    required this.durationDays,
    required this.amount,
  });

  String get days => durationDays == 1 ? '1 Day' : '$durationDays Days';

  String get price => amount == amount.roundToDouble()
      ? '\$${amount.toStringAsFixed(0)}'
      : '\$${amount.toStringAsFixed(2)}';

  @override
  bool operator ==(Object other) =>
      other is _BoostOption && other.durationDays == durationDays;

  @override
  int get hashCode => durationDays.hashCode;
}