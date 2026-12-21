import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';

class UpgradePlanDetails extends StatelessWidget {
  const UpgradePlanDetails({super.key});

  @override
  Widget build(BuildContext context) {
    // Standardized spacing and colors to match your UI style
    const Color textBlue = Color(0xFF0D1B3E);
    const Color subTextGrey = Color(0xFF5E677F);
    const Color accentPurple = Color(0xFFB39DFF); // Lighter "Subscribed" shade

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: () {}, icon: Icon(Icons.arrow_back_ios_new)),
        title: Text("Subscription", style: context.textTheme.headlineMedium,),
        centerTitle: true,
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Divider(color: context.colorScheme.secondaryContainer,),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- Current Plan Header ---
                  const Text(
                    "Your Current Plan: Monthly Subscription",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textBlue,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // --- Info Fields ---
                  _buildInfoField("Next Renewal", "12/08/2026"),
                  const SizedBox(height: 20),
                  _buildInfoField("Billed", "\$7.99/month"),

                  const SizedBox(height: 40),

                  // --- Premium Features Section ---
                  const Text(
                    "Premium Features",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textBlue,
                    ),
                  ),
                  const SizedBox(height: 15),

                  // Reusing the feature row logic from your Upgrade screen
                  _buildFeatureItem("No Ads"),
                  _buildFeatureItem("View Demographic"),
                  _buildFeatureItem("Basic Journal"),
                  _buildFeatureItem("Milestone Tracking"),
                  _buildFeatureItem("Voice Responses"),
                  _buildFeatureItem("Advanced Analytics"),
                  _buildFeatureItem("Personalized Content"),
                  _buildFeatureItem("Priority Support"),

                  const SizedBox(height: 50),

                  // --- Subscribed Button (Disabled/Status Style) ---
                  Container(
                    width: double.infinity,
                    height: 55,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        colors: [
                          accentPurple.withOpacity(0.6),
                          accentPurple,
                        ],
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        "Subscribed",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget for the read-only date/price fields
  Widget _buildInfoField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0D1B3E),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF5E677F),
            ),
          ),
        ),
      ],
    );
  }

  // Helper for the green checkmark list
  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 22),
          const SizedBox(width: 12),
          Text(
            text,
            style: const TextStyle(
              fontSize: 16,
              color: Color(0xFF5E677F),
            ),
          ),
        ],
      ),
    );
  }
}