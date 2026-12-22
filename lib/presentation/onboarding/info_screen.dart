import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/user_choices.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/gen/assets.gen.dart';
import 'package:davebarzz/presentation/onboarding/controller/onboarding_controller.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/providers/auth_provider.dart';
import '../../data/providers/profile_provider.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/usecases/get_topics_usecase.dart';
import '../../domain/usecases/onboard_usecase.dart';
import '../../domain/usecases/update_interests_usecase.dart';
import 'onboarding_interest_screen.dart';

class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key});

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  DateTime? birthDate;
  String? gender;
  String? ethnicity;

  // key = value sent to the backend, value = label shown in the dropdown
  final Map<String, String> genders = UserChoices.genders;
  final Map<String, String> ethnicities = UserChoices.ethnicities;

  late final OnboardingController controller;

  @override
  void initState() {
    super.initState();

    final profileRepository = ProfileRepositoryImpl(
      profileProvider: ProfileProvider(secureStorageService: SecureStorageService()),
    );

    controller = Get.put(
      OnboardingController(
        onboardUseCase: OnboardUseCase(
          repository: profileRepository,
        ),
        getTopicsUseCase: GetTopicsUseCase(
          repository: profileRepository,
        ),
        updateInterestsUseCase: UpdateInterestsUseCase(
          repository: profileRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              verticalSpace(context.deviceScreenHeight * 0.03),
              Text(
                "Unlock Demographic Insights",
                textAlign: TextAlign.center,
                style: ContextExtension(context).textTheme.headlineMedium?.copyWith(color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(
                textAlign: TextAlign.center,
                "Share your demographics to see how different groups vote on polls.",
                style: ContextExtension(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 24),

              Text("Birth Date", style: ContextExtension(context).textTheme.labelMedium?.copyWith(color: Colors.black87)),
              verticalSpace(8),
              // Birth Date field
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setState(() {
                      birthDate = picked;
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade400),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        birthDate != null
                            ? "${birthDate!.month.toString().padLeft(2, '0')}.${birthDate!.day.toString().padLeft(2, '0')}.${birthDate!.year % 100}"
                            : "01.25.26",
                        style: TextStyle(
                          color: birthDate != null ? Colors.black87 : Colors.black45,
                        ),
                      ),
                      const Icon(Icons.calendar_month_outlined, color: Colors.black54),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Gender dropdown
              Text("Gender", style: ContextExtension(context).textTheme.labelMedium?.copyWith(color: Colors.black87)),
              verticalSpace(8),
              DropdownButtonFormField<String>(
                hint: const Text("Select one", style: TextStyle(color: Colors.black45)),
                style: const TextStyle(color: Colors.black87, fontSize: 16),
                dropdownColor: Colors.white,
                value: gender,
                icon: const Icon(Icons.keyboard_arrow_down_outlined, color: Colors.black54),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: genders.entries.map((g) {
                  return DropdownMenuItem(value: g.key, child: Text(g.value));
                }).toList(),
                onChanged: (val) => setState(() => gender = val),
              ),
              const SizedBox(height: 16),

              // Ethnicity dropdown
              Text("Ethnicity", style: ContextExtension(context).textTheme.labelMedium?.copyWith(color: Colors.black87)),
              verticalSpace(8),
              DropdownButtonFormField<String>(
                hint: const Text("Select one", style: TextStyle(color: Colors.black45)),
                style: const TextStyle(color: Colors.black87, fontSize: 16),
                dropdownColor: Colors.white,
                value: ethnicity,
                icon: const Icon(Icons.keyboard_arrow_down_outlined, color: Colors.black54),
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: ethnicities.entries.map((e) {
                  return DropdownMenuItem(value: e.key, child: Text(e.value));
                }).toList(),
                onChanged: (val) => setState(() => ethnicity = val),
              ),
              const SizedBox(height: 24),

              // Info box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: appBlue200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "Why share this? When you provide demographics, you'll see how different age groups, genders, and ethnicities vote on polls.",
                  style: ContextExtension(context).textTheme.bodyMedium?.copyWith(color: appTextBlue, fontSize: 13),
                ),
              ),
              const Spacer(),

              // Bottom buttons
              Column(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [gradientBlue, gradientPurple],
                      ),
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        controller.selectedBirthDate.value = birthDate;
                        controller.selectedGender.value = gender;
                        controller.selectedEthnicity.value = ethnicity;

                        final message = controller.validateInfoStep();
                        if (message != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(message)),
                          );
                          return;
                        }

                        context.screenPush(
                          const OnboardingInterestsScreen(isEdit: false),
                        );
                      },
                      child: const Text(
                        "Continue",
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      context.screenPush(
                        const OnboardingInterestsScreen(isEdit: false),
                      );
                    },
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (Rect bounds) {
                        return LinearGradient(
                          colors: [gradientBlue, gradientPurple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds);
                      },
                      child: Text('Skip', style: ContextExtension(context).textTheme.bodyMedium),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
