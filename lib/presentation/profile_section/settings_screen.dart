import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/presentation/common_widgets/custom_dialog.dart';
import 'package:davebarzz/presentation/profile_section/account_privacy_screen.dart';
import 'package:davebarzz/presentation/profile_section/blocked_users_screen.dart';
import 'package:davebarzz/presentation/profile_section/update_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/providers/profile_provider.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/usecases/delete_profile_usecase.dart';
import '../../domain/usecases/get_notification_settings_usecase.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/update_account_privacy_usecase.dart';
import '../../domain/usecases/update_notification_settings_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../main.dart';
import '../../services/secure_storage_service.dart';
import '../sign_in/sign_in.dart';
import 'controller/profile_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final ProfileController controller;
  bool isPrivateAccount = false;

  ProfileController _initController() {
    if (Get.isRegistered<ProfileController>()) {
      return Get.find<ProfileController>();
    }

    final provider = ProfileProvider(
      secureStorageService: SecureStorageService(),
    );

    final repository = ProfileRepositoryImpl(
      profileProvider: provider,
    );

    return Get.put(
      ProfileController(
        getProfileUseCase: GetProfileUseCase(repository: repository),
        updateProfileUseCase: UpdateProfileUseCase(repository: repository),
        deleteProfileUseCase: DeleteProfileUseCase(repository: repository),
        updateAccountPrivacyUseCase: UpdateAccountPrivacyUseCase(repository: repository),
        getNotificationSettingsUseCase: GetNotificationSettingsUseCase(repository: repository),
        updateNotificationSettingsUseCase: UpdateNotificationSettingsUseCase(repository: repository),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    controller = _initController();
    _loadPrivacyState();
  }

  void _loadPrivacyState() {
    try {
      final dynamic profile = controller.profile.value;
      if (profile != null) {
        final dynamic value = profile.isPrivate;
        if (value is bool) {
          isPrivateAccount = value;
        }
      }
    } catch (_) {}
  }

  /// Asks for the password (required by the backend) and an optional reason.
  Future<({String password, String reason})?> _askDeleteCredentials() async {
    final passwordController = TextEditingController();
    final reasonController = TextEditingController();
    String? error;
    bool obscure = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Confirm account deletion'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter your password to delete your account.'),
                const SizedBox(height: 12),
                TextField(
                  controller: passwordController,
                  obscureText: obscure,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    errorText: error,
                    suffixIcon: IconButton(
                      icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Reason (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (passwordController.text.isEmpty) {
                  setDialogState(() => error = 'Password is required');
                  return;
                }
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );

    final password = passwordController.text;
    final reason = reasonController.text;
    if (confirmed != true) return null;
    return (password: password, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
          () => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => context.screenPop(),
            icon: const Icon(Icons.arrow_back_ios_new),
          ),
          title: Text(
            "Settings",
            style: ContextExtension(context).textTheme.headlineMedium,
          ),
          centerTitle: true,
          backgroundColor: context.colorScheme.surface,
          scrolledUnderElevation: 0,
        ),
        body: Column(
          children: [
            Divider(color: context.colorScheme.outline),
            ListTile(
              title: const Text("Account Privacy"),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Obx(
                        () => Text(
                      controller.accountPrivate.value ? "Private" : "Public",
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded),
                ],
              ),
              onTap: () {
                context.screenPush(const AccountPrivacyScreen());
              },
              /*onTap: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AccountPrivacyScreen(
                      initialIsPrivate: isPrivateAccount,
                    ),
                  ),
                );

                if (result != null) {
                  setState(() {
                    isPrivateAccount = result;
                  });
                }
              },*/
            ),
            ListTile(
              title: const Text("Change Password"),
              trailing: const Icon(Icons.arrow_forward_ios_rounded),
              onTap: () {
                context.screenPush(UpdatePasswordScreen());
              },
            ),
            ListTile(
              title: const Text("Blocked Users"),
              trailing: const Icon(Icons.arrow_forward_ios_rounded),
              onTap: () {
                context.screenPush(BlockedUsersScreen());
              },
            ),
            ListTile(
              title: const Text("Notification Settings"),
              trailing: Obx(
                    () => Theme(
                  data: Theme.of(context).copyWith(
                    switchTheme: SwitchThemeData(
                      thumbIcon: MaterialStateProperty.resolveWith<Icon?>(
                            (states) => null,
                      ),
                    ),
                  ),
                  child: Switch(
                    value: controller.notificationOn.value,
                    onChanged: controller.isNotificationUpdating.value
                        ? null
                        : (value) async {
                      await controller.updateNotificationSettings(value: value);
                    },
                  ),
                ),
              ),
              onTap: () {},
            ),
            ListTile(
              title: const Text("Theme"),
              subtitle: const Text("Dark Mode"),
              trailing: Switch(
                value: themeManager.themeMode == ThemeMode.dark,
                onChanged: (value) {
                  themeManager.toggleTheme();
                },
              ),
              onTap: () {},
            ),
            ListTile(
              title: const Text("Delete Account"),
              trailing: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                onPressed: controller.isDeleting.value
                    ? null
                    : () async {
                  final result = await showDeleteOrLogoutDialog(
                    label: "Are you sure you want to delete your account?",
                    content:
                    "Deleting your account will permanently erase all data within 30 days. Please note that once the data is erased, it cannot be recovered",
                    context: context,
                  );

                  if (result == true) {
                    final credentials = await _askDeleteCredentials();
                    if (credentials == null) return;
                    final isDeleted = await controller.deleteProfile(
                      password: credentials.password,
                      reason: credentials.reason,
                    );

                    if (isDeleted && mounted) {
                      await SecureStorageService().clearTokens();

                      Navigator.of(context, rootNavigator: true)
                          .pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const SignIn()),
                            (route) => false,
                      );
                    }
                  }
                },
                child: Text(
                  controller.isDeleting.value ? "Deleting..." : "Delete",
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 14,
                  ),
                ),
              ),
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}