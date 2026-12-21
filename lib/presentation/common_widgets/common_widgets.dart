import 'package:davebarzz/presentation/onboarding/controller/onboarding_controller.dart';
import 'package:davebarzz/presentation/sign_up/privacy_policy_screen.dart';
import 'package:davebarzz/presentation/upgrade_screen/upgrade_plan.dart';
import 'package:flutter/material.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/presentation/onboarding/onboarding_interest_screen.dart';
import 'package:davebarzz/presentation/profile_section/recent_activity_screen.dart';
import 'package:davebarzz/presentation/profile_section/saved_polls_screen.dart';
import 'package:davebarzz/presentation/profile_section/settings_screen.dart';
import 'package:davebarzz/presentation/profile_section/update_profile_screen.dart';
import 'package:get/get.dart';
import '../../config/colors.dart';
import '../../data/providers/profile_provider.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/usecases/get_topics_usecase.dart';
import '../../domain/usecases/onboard_usecase.dart';
import '../../domain/usecases/update_interests_usecase.dart';
import '../../services/secure_storage_service.dart';
import '../profile_section/binding/recent_activity_binding.dart';
import '../profile_section/terms_conditions_screen.dart';

Widget buildPollImage(String percent, String title, String imageUrl, BuildContext context) {
  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      image: DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover),
    ),
    child: Stack(
      children: [
        Container(decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), borderRadius: BorderRadius.circular(12))),
        Center(
          child: Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0XFF203580).withOpacity(0.4),
            ),
            child: Text(percent, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
        Positioned(
          bottom: 8,
          left: 8,
          child: Text(title, style: ContextExtension(context).textTheme.bodyMedium?.copyWith(color: Colors.white, fontSize: 14)),
        )
      ],
    ),
  );
}

Widget buildMenuItem(IconData icon, String title, String id, BuildContext context) {
  return Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(
          title,
          style: ContextExtension(context).textTheme.bodyMedium,
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF5E677F)),
        onTap: () {
          switch (id) {
            case 'profile':
              Navigator.pop(context);
              context.screenPush(const UpdateProfileScreen());
              break;
            case 'interest':
              final repository = ProfileRepositoryImpl(
                profileProvider: ProfileProvider(
                  secureStorageService: SecureStorageService(),
                ),
              );

              Get.put(
                OnboardingController(
                  onboardUseCase: OnboardUseCase(repository: repository),
                  getTopicsUseCase: GetTopicsUseCase(repository: repository),
                  updateInterestsUseCase: UpdateInterestsUseCase(repository: repository),
                ),
              );
              context.screenPush(OnboardingInterestsScreen(isEdit: true,));
              break;
            case 'polls':
              context.screenPush(SavedPollsScreen());
              break;
            case 'recent':
              RecentActivityBinding().dependencies();
              Navigator.pop(context);
              context.screenPush(const RecentActivityScreen());
              break;
            case 'settings':
              context.screenPush(SettingsScreen());
              break;
            case 'terms':
              context.screenPush(TermsConditionsScreen());
              break;
            case 'policy':
              context.screenPush(PrivacyPolicyScreen());
              break;
            case 'plan':
              Navigator.pop(context);
              context.screenPush(UpgradePlanScreen());
              break;
          }
        },
      ),
      Divider(color: context.colorScheme.outline, height: 1),
    ],
  );
}

Widget buildStatCard(String count, String label, void Function()? onTap, BuildContext context) {
  return Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: context.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(count, style: ContextExtension(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
            Text(label, style: ContextExtension(context).textTheme.bodySmall),
          ],
        ),
      ),
    ),
  );
}

Widget shaderMask({required Widget child}) {
  return ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: (Rect bounds) {
      return LinearGradient(
        colors: [gradientBlue, gradientPurple],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds);
    },
    child: child,
  );
}