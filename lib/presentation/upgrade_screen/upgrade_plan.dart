import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/presentation/profile_section/controller/profile_controller.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class UpgradePlanScreen extends StatefulWidget {
  const UpgradePlanScreen({super.key});

  @override
  State<UpgradePlanScreen> createState() => _UpgradePlanScreenState();
}

class _UpgradePlanScreenState extends State<UpgradePlanScreen>
    with WidgetsBindingObserver {
  final SecureStorageService _storage = SecureStorageService();

  bool isMonthly = true;
  bool _isLoading = true;
  bool _isStartingCheckout = false;
  bool _isUpdatingSubscription = false;
  String? _error;

  _Plan? _plan;
  _CurrentSubscription? _current;

  /// True while the user is away paying in the browser.
  bool _awaitingPayment = false;

  bool get _isPremium => _current?.isActivePremium ?? false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from Stripe Checkout: the return page has already confirmed the
    // payment with the server, so reload the plan status.
    if (state == AppLifecycleState.resumed && _awaitingPayment) {
      _awaitingPayment = false;
      _load(afterPayment: true);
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
      final request = method == 'POST'
          ? await client.postUrl(uri)
          : await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (token != null && token.toString().isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        // Send a fixed Content-Length: Daphne does not read chunked bodies.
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

  Future<void> _load({bool afterPayment = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final results = await Future.wait([
      _request('GET', '/billing/subscription/?action=plans'),
      _request('GET', '/billing/subscription/?action=current'),
    ]);
    if (!mounted) return;

    final plansRes = results[0];
    final currentRes = results[1];

    final plans = (plansRes?['data'] as List?) ?? const [];
    final paid = plans
        .whereType<Map<String, dynamic>>()
        .map(_Plan.fromJson)
        .where((p) => p.monthlyPrice != null || p.yearlyPrice != null)
        .toList();

    _CurrentSubscription? current;
    if (currentRes?['_status'] == 200 && currentRes?['data'] is Map) {
      current = _CurrentSubscription.fromJson(
        currentRes!['data'] as Map<String, dynamic>,
      );
    }

    setState(() {
      _isLoading = false;
      _plan = paid.isNotEmpty ? paid.first : null;
      _current = current;
      if (plansRes == null) {
        _error = 'Could not load plans. Check your connection.';
      } else if (_plan == null) {
        _error = 'No plans are available right now.';
      }
      if (_current?.isYearly == true) isMonthly = false;
    });

    if (_isPremium && Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().fetchProfile();
    }

    if (afterPayment && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isPremium
                ? 'Welcome to Premium!'
                : 'Payment not completed. You are still on the Free plan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _startCheckout() async {
    final plan = _plan;
    if (plan == null || _isStartingCheckout || _isPremium) return;

    setState(() => _isStartingCheckout = true);
    final res = await _request('POST', '/billing/stripe/checkout/', body: {
      'plan_id': plan.id,
      'billing_type': isMonthly ? 'monthly' : 'yearly',
      'return_to': 'app',
    });
    if (!mounted) return;
    setState(() => _isStartingCheckout = false);

    final url = (res?['data'] as Map?)?['checkout_url']?.toString();
    if (res == null || res['_status'] != 200 || url == null || url.isEmpty) {
      final message = res?['message']?.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (message != null && message.isNotEmpty)
                ? message
                : 'Could not start checkout. Please try again.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _awaitingPayment = true;
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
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

  Future<void> _confirmCancel() async {
    final end = _current?.endDate;
    final until = end == null ? 'the end of your billing period' : DateFormat.yMMMd().format(end.toLocal());
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Premium?'),
        content: Text(
          "You'll keep Premium until $until. After that your plan won't renew "
          "and you won't be charged again.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Premium'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel subscription', style: TextStyle(color: Color(0xFFE53935))),
          ),
        ],
      ),
    );
    if (confirmed == true) await _changeSubscription('cancel');
  }

  /// [action] is 'cancel' (at period end) or 'resume'.
  Future<void> _changeSubscription(String action) async {
    if (_isUpdatingSubscription) return;
    setState(() => _isUpdatingSubscription = true);
    final res = await _request('POST', '/billing/subscription/', body: {
      'action': action,
      if (action == 'cancel') 'at_period_end': true,
    });
    if (!mounted) return;
    setState(() => _isUpdatingSubscription = false);

    final ok = res != null && res['_status'] == 200;
    final message = res?['message']?.toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (action == 'cancel'
                  ? "Subscription canceled. You'll keep Premium until the end of this period."
                  : 'Your Premium will renew again.')
              : (message != null && message.isNotEmpty ? message : 'Something went wrong. Please try again.'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (ok) await _load();
  }

  String _money(double value) => '\$${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.screenPop(),
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        title: Text("Upgrade Plan", style: Theme.of(context).textTheme.headlineMedium),
        centerTitle: true,
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Divider(color: context.colorScheme.outline),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            _buildCurrentPlanCard(),
                            const SizedBox(height: 30),
                            if (_error != null)
                              _buildError()
                            else ...[
                              const Text(
                                "Choose Your Plan",
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0D1B3E),
                                ),
                              ),
                              const SizedBox(height: 20),
                              _buildPlanCard(_plan!),
                            ],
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

  Widget _buildCurrentPlanCard() {
    final current = _current;
    String subtitle = 'Upgrade to Personalized, Voice-Guided Support';
    if (_isPremium && current?.endDate != null) {
      final date = DateFormat.yMMMd().format(current!.endDate!.toLocal());
      subtitle = current.autoRenew
          ? '${current.planName ?? 'Premium'} · renews $date'
          : 'Canceled · Premium until $date';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Current Plan",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [gradientBlue, gradientPurple]),
              borderRadius: BorderRadius.circular(18.r),
            ),
            child: Text(
              _isPremium ? "Premium" : "Free",
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Column(
      children: [
        Text(_error!, textAlign: TextAlign.center, style: context.bodyMedium),
        const SizedBox(height: 12),
        TextButton(onPressed: _load, child: const Text('Try again')),
      ],
    );
  }

  Widget _buildPlanCard(_Plan plan) {
    final hasMonthly = plan.monthlyPrice != null;
    final hasYearly = plan.yearlyPrice != null;
    final monthly = isMonthly && hasMonthly || !hasYearly;
    final price = monthly ? plan.monthlyPrice! : plan.yearlyPrice!;

    String? saving;
    if (!monthly && hasMonthly) {
      final full = plan.monthlyPrice! * 12;
      final pct = ((full - price) / full * 100).round();
      if (pct > 0) saving = 'Save $pct% vs monthly';
    }

    final buttonLabel = _isPremium
        ? "You're on Premium"
        : _isStartingCheckout
            ? "Opening checkout..."
            : "Get ${plan.name}";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF4FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(plan.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          if (hasMonthly && hasYearly)
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildToggleButton("Monthly", isMonthly),
                  _buildToggleButton("Yearly", !isMonthly),
                ],
              ),
            ),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(_money(price), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              Text(monthly ? " /month" : " /year",
                  style: const TextStyle(color: Colors.grey, fontSize: 16)),
            ],
          ),
          if (saving != null) ...[
            const SizedBox(height: 6),
            Text(saving,
                style: const TextStyle(color: Color(0xFF4CAF50), fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 25),
          ...plan.features.map(_buildFeatureRow),
          const SizedBox(height: 30),
          Opacity(
            opacity: _isPremium ? 0.6 : 1,
            child: Container(
              width: double.infinity,
              height: 55,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(colors: [gradientBlue, gradientPurple]),
              ),
              child: ElevatedButton(
                onPressed: (_isPremium || _isStartingCheckout) ? null : _startCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          if (_isPremium) ...[
            const SizedBox(height: 12),
            _buildManageSubscriptionButton(),
          ],
        ],
      ),
    );
  }

  Widget _buildManageSubscriptionButton() {
    final willRenew = _current?.autoRenew ?? true;
    if (_isUpdatingSubscription) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return TextButton(
      onPressed: willRenew ? _confirmCancel : () => _changeSubscription('resume'),
      child: Text(
        willRenew ? 'Cancel subscription' : 'Resume subscription',
        style: TextStyle(
          color: willRenew ? const Color(0xFFE53935) : gradientPurple,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildToggleButton(String label, bool active) {
    return GestureDetector(
      onTap: () => setState(() => isMonthly = (label == "Monthly")),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: active ? null : Colors.transparent,
          gradient: active ? const LinearGradient(colors: [gradientBlue, gradientPurple]) : null,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.grey[600],
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(String feature) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              feature,
              style: const TextStyle(fontSize: 16, color: Color(0xFF5E677F)),
            ),
          ),
        ],
      ),
    );
  }
}

double? _toPrice(dynamic v) {
  if (v == null) return null;
  final d = v is num ? v.toDouble() : double.tryParse(v.toString());
  return (d == null || d <= 0) ? null : d;
}

class _Plan {
  final int id;
  final String name;
  final double? monthlyPrice;
  final double? yearlyPrice;
  final List<String> features;

  _Plan({
    required this.id,
    required this.name,
    required this.monthlyPrice,
    required this.yearlyPrice,
    required this.features,
  });

  factory _Plan.fromJson(Map<String, dynamic> json) {
    final descriptions = (json['descriptions'] as List?) ?? const [];
    return _Plan(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? 'Premium').toString(),
      monthlyPrice: _toPrice(json['monthly_price'] ?? json['price']),
      yearlyPrice: _toPrice(json['yearly_price']),
      features: descriptions
          .map((d) => d is Map ? (d['text'] ?? '').toString() : d.toString())
          .where((t) => t.trim().isNotEmpty)
          .toList(),
    );
  }
}

class _CurrentSubscription {
  final String status;
  final bool isActive;
  final DateTime? endDate;
  final int durationDays;
  final String? planName;
  // false once the user cancelled: premium runs until endDate, then stops.
  final bool autoRenew;

  _CurrentSubscription({
    required this.status,
    required this.isActive,
    required this.endDate,
    required this.durationDays,
    required this.planName,
    required this.autoRenew,
  });

  bool get isActivePremium =>
      status == 'premium' &&
      isActive &&
      (endDate == null || endDate!.isAfter(DateTime.now()));

  bool get isYearly => durationDays >= 365;

  factory _CurrentSubscription.fromJson(Map<String, dynamic> json) {
    final plan = json['plan'];
    return _CurrentSubscription(
      status: (json['status'] ?? 'free').toString(),
      isActive: json['is_active'] == true,
      endDate: DateTime.tryParse((json['end_date'] ?? '').toString()),
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 30,
      planName: plan is Map ? plan['name']?.toString() : null,
      autoRenew: json['auto_renew'] == true,
    );
  }
}
