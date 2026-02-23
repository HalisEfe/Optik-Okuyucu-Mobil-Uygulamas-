import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, required this.onFinish});
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Page(
        title: 'Hoş geldin',
        desc: 'Mavi tema ile şık, hızlı ve doğru optik okuma.',
        asset: 'https://assets4.lottiefiles.com/packages/lf20_tQ1VZC.json',
      ),
      _Page(
        title: 'Cevap Anahtarı',
        desc: 'Anahtarı gir, arşive kaydet ve istediğini seç.',
        asset: 'https://assets10.lottiefiles.com/packages/lf20_kxsd2ytq.json',
      ),
      _Page(
        title: 'Tara ve Önizle',
        desc: 'Hizalamayı ayarla, seçilen baloncukları gör.',
        asset: 'https://assets2.lottiefiles.com/packages/lf20_vnikrcia.json',
      ),
    ];
    final controller = PageController();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: controller,
                itemCount: pages.length,
                itemBuilder: (context, index) => pages[index],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onFinish,
                  child: const Text('Başlayalım'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.desc, required this.asset});
  final String title;
  final String desc;
  final String asset;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.network(asset, height: 220),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(desc, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}


