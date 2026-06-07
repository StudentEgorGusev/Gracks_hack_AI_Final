import 'package:flutter/material.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../widgets/intro_page.dart';
import '../widgets/custom_button.dart';
import '../services/storage_service.dart';
import '../services/audio_service.dart';
import '../services/analytics_service.dart';
import '../data/intro_data.dart';
import 'planet_select_screen.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final PageController _pageController = PageController();
  final StorageService _storage = StorageService();
  final AudioService _audio = AudioService();
  int _currentPage = 0;

  // Отслеживаем, какие слайды уже проигрывали звук (только вперёд, один раз)
  final Set<int> _playedSlides = {};

  // Контент онбординга берём из lib/data/intro_data.dart
  final List<Map<String, dynamic>> _introPages = introPages;

  @override
  void initState() {
    super.initState();

    // Воспроизводим звук первого слайда при загрузке
    _playSlideSound(0);

    _pageController.addListener(() {
      final page = _pageController.page?.round() ?? 0;
      if (page != _currentPage) {
        setState(() {
          _currentPage = page;
        });
        // Воспроизводим звук только при движении вперёд и только один раз
        _playSlideSound(page);
      }
    });
  }

  void _playSlideSound(int page) {
    if (!_playedSlides.contains(page)) {
      _playedSlides.add(page);
      // Если в data-файле задан 'озвучка_индекс' — используем его,
      // иначе берём порядковый номер страницы
      final voiceIndex =
          (_introPages[page]['озвучка_индекс'] as int?) ?? page;
      _audio.playGraxSpeech(voiceIndex);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _audio.stopVoice();
    super.dispose();
  }

  void _skipIntro() async {
    await _audio.stopVoice();
    await _storage.setIntroSeen();
    AnalyticsService.introCompleted();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PlanetSelectScreen()),
      );
    }
  }

  /// Определяет текст кнопки для данной страницы.
  /// Приоритет: явное поле 'кнопка' в data-файле -> дефолт (последняя/не последняя)
  String _buttonTextForPage(int page) {
    final explicit = _introPages[page]['кнопка'] as String?;
    if (explicit != null) return explicit;
    return page == _introPages.length - 1
        ? introFinishButtonText
        : introNextButtonText;
  }

  void _nextPage() {
    if (_currentPage < _introPages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _skipIntro();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Страницы интро
          PageView.builder(
            controller: _pageController,
            itemCount: _introPages.length,
            itemBuilder: (context, index) {
              final page = _introPages[index];
              return IntroPage(
                text: page['текст'] as String,
                characterImage: page['картинка'] as String,
              );
            },
          ),

          // Индикатор страниц и кнопка
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Индикатор точек
                  SmoothPageIndicator(
                    controller: _pageController,
                    count: _introPages.length,
                    effect: ExpandingDotsEffect(
                      dotHeight: 10,
                      dotWidth: 10,
                      activeDotColor: Colors.white,
                      dotColor: Colors.white.withValues(alpha: 0.3),
                      expansionFactor: 3,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Кнопка
                  CustomButton(
                    text: _buttonTextForPage(_currentPage),
                    onPressed: _nextPage,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}