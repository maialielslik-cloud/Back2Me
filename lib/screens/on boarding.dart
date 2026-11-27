import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _bg = Color(0xFF0099A0);
  static const _pink = Color(0xFFF43F7B);
  static const _ink = Color(0xFF0B1F1E);
  static const _btn = Color(0xFFDADDE1);
  static const _barOff = Color(0xFFE3E3E3);

  static const _pages = [
    _OnbData(
      imagePath: 'assets/design 3.png',
      title: 'Lost Something? Found Something?',
      body:
      'Report lost or found items quickly and help the community reunite people with their belongings.',
    ),
    _OnbData(
      imagePath: 'assets/design 2.png',
      title: 'Get Instant Matches & Alerts!',
      body:
      'Our search suggests potential matches and notifies you when someone finds your lost item.',
    ),
    _OnbData(
      imagePath: 'assets/design1 1.png',
      title: 'Connect, Verify & Reclaim Your Items!',
      body: 'Chat securely with finders, verify ownership, and reclaim your lost belongings with confidence.',
    ),
  ];

  final _ctrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_onboarding', true);
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  void _next() {
    if (_page == _pages.length - 1) {
      _finish();
    } else {
      _ctrl.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  void _back() {
    if (_page > 0) {
      _ctrl.previousPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 16, 0),
              child: Row(
                children: [
                  Opacity(
                    opacity: _page == 0 ? 0.0 : 1,
                    child: IconButton(
                      onPressed: _page == 0 ? null : _back,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 18, color: _ink),
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Skip',
                        style: TextStyle(
                            color: _ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _OnbPage(data: _pages[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: Row(
                children: [
                  for (int i = 0; i < _pages.length; i++) ...[
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 54,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i <= _page ? _pink : _barOff,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const Spacer(),
                  GestureDetector(
                    onTap: _next,
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                          color: _btn, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_forward_ios_rounded,
                          color: _pink, size: 22),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnbData {
  final String imagePath;
  final String title;
  final String body;
  const _OnbData(
      {required this.imagePath, required this.title, required this.body});
}

class _OnbPage extends StatelessWidget {
  final _OnbData data;
  const _OnbPage({required this.data});

  static const _ink = Color(0xFF0B1F1E);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 6,
            child: Align(
              alignment: const Alignment(0, 0.4),
              child: SizedBox(
                height: 240,
                width: double.infinity,
                child: Image.asset(
                  data.imagePath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.image_not_supported_outlined,
                          size: 64, color: Colors.white70),
                      const SizedBox(height: 8),
                      Text(
                        data.imagePath,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(data.title,
              style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                  color: _ink)),
          const SizedBox(height: 10),
          Text(data.body,
              style: const TextStyle(fontSize: 14, height: 1.5, color: _ink)),
          const Expanded(flex: 3, child: SizedBox()),
        ],
      ),
    );
  }
}