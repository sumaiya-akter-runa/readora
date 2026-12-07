import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../settings/legal_page.dart';
import '../shell/main_shell.dart';

// Same purple as the rest of the app (AppColors). The screen itself stays light in
// light and dark mode, like the original design.
const Color _accent = AppColors.violet;
const Color _background = AppColors.onboardingBackground;

/// Three onboarding pages (first launch only).
/// Skip (top right) and Get Started both open the Home screen.
/// The English / Bangla switch sits at the top left.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  bool isLastPage = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> goToNextScreen() async {
    await appSettings.markOnboardingSeen();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MainShell()),
    );
  }

  Widget _legalLink(String label, String kind) => GestureDetector(
        onTap: isLastPage
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => LegalPage(kind: kind)),
                )
            : null,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
            decoration: TextDecoration.underline,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              children: [
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (index) {
                      setState(() {
                        isLastPage = (index == 2);
                      });
                    },
                    children: [
                      OnboardingPage(
                        image: AppAssets.onboarding1,
                        title: context.tr('ob1_title'),
                        description: context.tr('ob1_desc'),
                      ),
                      OnboardingPage(
                        image: AppAssets.onboarding2,
                        title: context.tr('ob2_title'),
                        description: context.tr('ob2_desc'),
                      ),
                      OnboardingPage(
                        image: AppAssets.onboarding3,
                        title: context.tr('ob3_title'),
                        description: context.tr('ob3_desc'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SmoothPageIndicator(
                  controller: _controller,
                  count: 3,
                  effect: const ExpandingDotsEffect(
                    dotColor: Color(0xFFD3D3D3),
                    activeDotColor: _accent,
                    dotHeight: 10,
                    dotWidth: 10,
                  ),
                ),
                const SizedBox(height: 30),
                isLastPage
                    ? ElevatedButton(
                        onPressed: goToNextScreen,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 40, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          context.tr('get_started'),
                          style: const TextStyle(
                              fontSize: 16, color: Colors.white),
                        ),
                      )
                    : TextButton(
                        onPressed: () {
                          _controller.nextPage(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeInOut,
                          );
                        },
                        child: Text(
                          context.tr('next'),
                          style: const TextStyle(color: _accent, fontSize: 16),
                        ),
                      ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: isLastPage ? 1 : 0,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _legalLink(context.tr('terms'), 'terms'),
                      const Text('  •  ',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                      _legalLink(context.tr('privacy_policy'), 'privacy'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // language switch (top left)
          Positioned(
            top: 20,
            left: 12,
            child: SafeArea(
              child: TextButton.icon(
                onPressed: appSettings.toggleLang,
                icon: const Icon(Icons.language, size: 18, color: _accent),
                label: Text(
                  context.isBn ? 'English' : 'বাংলা',
                  style: const TextStyle(
                      color: _accent, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
          // skip (top right)
          Positioned(
            top: 20,
            right: 20,
            child: SafeArea(
              child: TextButton(
                onPressed: goToNextScreen,
                child: Text(
                  context.tr('skip'),
                  style: const TextStyle(
                    color: _accent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingPage extends StatelessWidget {
  final String image;
  final String title;
  final String description;

  const OnboardingPage({
    super.key,
    required this.image,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SvgPicture.asset(
            image,
            placeholderBuilder: (context) =>
                const Center(child: CircularProgressIndicator()),
          ),
        ),
        const SizedBox(height: 30),
        Text(
          title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: _accent, // headline colour
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 15),
        Text(
          description,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black, // description colour
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}
