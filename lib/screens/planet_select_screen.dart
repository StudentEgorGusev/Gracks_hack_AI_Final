import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/planet_model.dart';
import '../models/narrative_model.dart';
import '../config/debug_config.dart';
import '../data/narrative_data_parser.dart';
import '../services/storage_service.dart';
import '../services/analytics_service.dart';
import '../widgets/custom_button.dart';
import '../widgets/narrative_block_widget.dart';
import '../widgets/planet_tasks_bottom_sheet.dart';

class PlanetSelectScreen extends StatefulWidget {
  const PlanetSelectScreen({super.key});

  @override
  State<PlanetSelectScreen> createState() => _PlanetSelectScreenState();
}

class _PlanetSelectScreenState extends State<PlanetSelectScreen>
    with SingleTickerProviderStateMixin {

  // ============================================================
  // НАСТРАИВАЕМЫЕ ПАРАМЕТРЫ
  // Все основные визуальные настройки экрана выбора планет
  // собраны здесь для удобства редактирования.
  // ============================================================

  /// Размер центральной (фокусной) планеты в пикселях.
  static const double kFocusedSize = 480.0;

  /// Размер боковых планет (соседних с фокусной) в пикселях.
  static const double kSideSize = 130.0;

  /// Размер дальних планет (на заднем плане орбиты) в пикселях.
  static const double kBackgroundSize = 60.0;

  /// Размер планеты ровно напротив фокусной (в самой верхней точке орбиты).
  /// Должен быть меньше kBackgroundSize, чтобы она визуально «уходила» вдаль.
  /// Рекомендуемый диапазон: 30.0 – 55.0
  static const double kBackCenterSize = 42.0;

  /// Радиус прогресс-кольца относительно размера планеты.
  /// Диапазон от 0.01 до 1.0:
  ///   1.0 — кольцо по краю планеты,
  ///   0.5 — на середине,
  ///   0.01 — стянуто к центру.
  static const double kProgressRingRadius = 0.40;

  /// Контрастность градиента верхней плашки с названием планеты.
  /// Диапазон от 0.0 до 1.0:
  ///   0.0 — одноцветный фон (градиент не виден),
  ///   0.5 — заметный, но мягкий градиент,
  ///   1.0 — максимальный контраст между краями и центром.
  static const double kTopBarGradientStrength = 0.5;

  /// Угловой отступ (в радианах) от фокусной планеты до ближайшей боковой.
  /// Чем больше значение — тем дальше боковые планеты от центральной.
  /// При kReferenceOrbitSlots=9 один шаг был ≈ 0.698 рад (40°).
  /// Рекомендуемый диапазон: 0.5 – 1.0
  static const double kFocusGap = 0.72;

  /// Степень «сжатия» планет на задней стороне орбиты.
  /// 1.0 — равномерное распределение (нет сжатия).
  /// >1.0 — планеты на задней стороне плотнее, фокус «раздвигает» соседей.
  /// Рекомендуемый диапазон: 1.5 – 3.0
  static const double kBackCompress = 2.2;

  // ============================================================

  int _focusIndex = 0;
  late AnimationController _orbitController;
  /// Текущая анимированная позиция фокуса (дробный индекс планеты).
  /// 0.0 = первая планета в фокусе, 1.0 = вторая и т.д.
  /// Дробные значения — промежуточные состояния во время анимации.
  double _animatedFocusPosition = 0.0;
  final StorageService _storage = StorageService();
  bool _isLoading = true;

  // Debug: счётчик тапов для разблокировки закрытой планеты
  int _debugTapCount = 0;
  int _debugTapPlanetIndex = -1;
  // Debug: планеты, разблокированные через 4-тап
  final Set<int> _debugUnlockedPlanets = {};

  // Угол фокусной позиции (внизу орбиты, ближе к зрителю)
  static const double _focusTheta = math.pi / 2;

  /// Вычисляет угол на орбите для планеты с заданным смещением от фокуса.
  ///
  /// [slotOffset] — дробное смещение от фокуса (0.0 = фокус, ±1.0 = ближайшие соседи).
  /// [planetCount] — общее количество планет.
  ///
  /// Логика: вокруг фокуса (нижняя часть эллипса) планеты расставлены с большим
  /// промежутком [kFocusGap], а оставшаяся дуга (верхняя часть) равномерно делится
  /// между остальными планетами. Это создаёт эффект «плотной задней стороны орбиты».
  double _slotToTheta(double slotOffset, int planetCount) {
    // Фокусная планета всегда внизу
    if (slotOffset == 0.0) return _focusTheta;

    final double halfCount = planetCount / 2.0;
    // Нормализуем в [-halfCount, halfCount]
    double norm = slotOffset;
    while (norm > halfCount) { norm -= planetCount; }
    while (norm < -halfCount) { norm += planetCount; }

    final double sign = norm > 0 ? 1.0 : -1.0;
    final double absOffset = norm.abs();

    // Сколько «задних» слотов с каждой стороны (все кроме фокуса и одного ближайшего соседа)
    final double backSlots = halfCount - 1.0;

    if (absOffset <= 1.0) {
      // Ближайший сосед: линейная интерполяция от 0 до kFocusGap
      return _focusTheta - sign * kFocusGap * absOffset;
    } else {
      // Задние планеты: оставшаяся дуга = π - kFocusGap (с каждой стороны до верха)
      final double backArc = math.pi - kFocusGap;
      // t = 0 у первого «заднего» слота, 1 у самого дальнего
      final double t = (absOffset - 1.0) / backSlots;
      // Степенная функция для сжатия
      final double compressed = math.pow(t.clamp(0.0, 1.0), 1.0 / kBackCompress).toDouble();
      return _focusTheta - sign * (kFocusGap + backArc * compressed);
    }
  }

  //Сюда можно добавить планеты по примеру остальных
  final List<Planet> _planets = [
    Planet(
      id: 'planet_faktonium',
      name: 'Фактониум',
      description: 'Узнай как отличать мнения от фактов и не будь введенным в заблуждение',
      color: '#FBCF4F',
      totalTasks: 5,
      completedTasks: 0,
    ),
    Planet(
      id: 'planet_feykosium',
      name: 'Фейкосиум',
      description: 'Выведи фейки на чистую воду и не дай ложным сигналам сбить курс миссии',
      color: '#EBC2AF',
      totalTasks: 5,
      completedTasks: 0,
    ),
    Planet(
      id: 'planet_safegame',
      name: 'Сейфгейм',
      description: 'Опознай ловушки в играх и защити свою цифровую базу от вторжений',
      color: '#151212',
      totalTasks: 5,
      completedTasks: 0,
    ),
    Planet(
      id: 'planet_sverhnovostnaya',
      name: 'Сверхновостная',
      description: 'Отдели новости от шума и собери точную картину событий на планете',
      color: '#FAEADD',
      totalTasks: 5,
      completedTasks: 0,
    ),
    Planet(
      id: 'planet_reklamamars',
      name: 'РекламаМарс',
      description: 'Раскрой скрытые уловки рекламы и выясни, что здесь настоящее, а что — наживка',
      color: '#FBCF4F',
      totalTasks: 5,
      completedTasks: 0,
    ),
    Planet(
      id: 'planet_sekreтус',
      name: 'Секретус',
      description: 'Укрепи защиту и научись распознавать попытки выманить личные данные',
      color: '#D14872',
      totalTasks: 5,
      completedTasks: 0,
    ),
    Planet(
      id: 'planet_iionia',
      name: 'ИИония',
      description: 'Найди разницу между реальными историями и тем, что придумал искусственный интеллект',
      color: '#0FD9B1',
      totalTasks: 5,
      completedTasks: 0,
    ),
    Planet(
      id: 'planet_emotsionariy',
      name: 'Эмоционарий',
      description: 'Разоблачай манипуляции эмоциями и принимай решения с холодным космическим расчётом',
      color: '#7C94FF',
      totalTasks: 5,
      completedTasks: 0,
    ),
  ];

  // Здесь картинки планет по порядку
  List<String> get _planetImages => [
    'assets/images/planets/planet1.png',
    'assets/images/planets/planet2.png',
    'assets/images/planets/planet3.png',
    'assets/images/planets/planet1.png',
    'assets/images/planets/planet2.png',
    'assets/images/planets/planet3.png',
    'assets/images/planets/planet1.png',
    'assets/images/planets/planet2.png',
  ];

  @override
  void initState() {
    super.initState();
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final progress = await _storage.getAllTaskProgress();

    for (var planet in _planets) {
      int completedCount = 0;
      for (var task in planet.tasks) {
        final taskProgress = progress[task.id] as Map<String, dynamic>?;
        if (taskProgress != null) {
          task.isCompleted = taskProgress['isCompleted'] as bool? ?? false;
          task.stars = taskProgress['stars'] as int? ?? 0;
          if (task.isCompleted) completedCount++;
        }
      }
      planet.completedTasks = completedCount;
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveTaskProgress(String taskId, bool isCompleted, int stars) async {
    await _storage.saveTaskProgress(taskId, isCompleted, stars);
  }

  @override
  void dispose() {
    _orbitController.dispose();
    super.dispose();
  }

  void _animateToIndex(int newIndex) {
    if (newIndex == _focusIndex || _orbitController.isAnimating) return;

    final int planetCount = _planets.length;

    // Вычисляем разницу индексов с учётом кратчайшего пути
    int diff = newIndex - _focusIndex;
    if (diff > planetCount / 2) diff -= planetCount;
    if (diff < -planetCount / 2) diff += planetCount;

    final double startPosition = _animatedFocusPosition;
    final double targetPosition = _animatedFocusPosition + diff;

    _orbitController.reset();

    void listener() {
      setState(() {
        _animatedFocusPosition = startPosition + (targetPosition - startPosition) *
            Curves.easeInOut.transform(_orbitController.value);
      });
    }

    _orbitController.addListener(listener);

    _orbitController.forward().then((_) {
      _orbitController.removeListener(listener);
      setState(() {
        _focusIndex = newIndex;
        // Нормализуем позицию чтобы не росла бесконечно
        _animatedFocusPosition = _animatedFocusPosition % planetCount;
      });
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final velocity = details.velocity.pixelsPerSecond.dx;

    // Свайп влево (velocity < 0) — дуга крутится влево, следующая планета приезжает справа
    // Свайп вправо (velocity > 0) — дуга крутится вправо, предыдущая планета приезжает слева
    if (velocity < -200) {
      final nextIndex = (_focusIndex + 1) % _planets.length;
      _animateToIndex(nextIndex);
    } else if (velocity > 200) {
      final prevIndex = (_focusIndex - 1 + _planets.length) % _planets.length;
      _animateToIndex(prevIndex);
    }
  }

  // Цветовой фильтр для открытой планеты в зависимости от прогресса
  // progress=0.0 → слегка приглушённая, progress=1.0 → полный цвет
  static ColorFilter _progressColorFilter(double progress) {
    // saturation: 0.55 (приглушённая, но цветная при 0%) → 1.0 (полный цвет при 100%)
    // Минимум 0.55 чтобы открытые планеты всегда отличались от закрытых (серых)
    final double sat = 0.55 + 0.45 * progress;
    final double gray = 1.0 - sat;
    // Стандартные коэффициенты яркости (luminance weights)
    final double rW = 0.2126 * gray;
    final double gW = 0.7152 * gray;
    final double bW = 0.0722 * gray;
    return ColorFilter.matrix([
      rW + sat, gW,       bW,       0, 0,
      rW,       gW + sat, bW,       0, 0,
      rW,       gW,       bW + sat, 0, 0,
      0,        0,        0,        1, 0,
    ]);
  }

  // ============================================================
  // ЦЕПОЧКИ РАЗБЛОКИРОВКИ ПЛАНЕТ
  // Ключ = id планеты, значение = id планеты-пререквизита (null = открыта сразу).
  // Фактониум → Фейкосиум → Сейфгейм → Сверхновостная → РекламаМарс → Секретус → ИИония → Эмоционарий
  // ============================================================
  static const Map<String, String?> _unlockChains = {
    'planet_faktonium':       null,                       // открыта по умолчанию
    'planet_feykosium':       'planet_faktonium',         // откроется после прохождения Фактониум
    'planet_safegame':        'planet_feykosium',         // откроется после прохождения Фейкосиум
    'planet_sverhnovostnaya': 'planet_safegame',          // откроется после прохождения Сейфгейм
    'planet_reklamamars':     'planet_sverhnovostnaya',   // откроется после прохождения Сверхновостная
    'planet_sekreтус':        'planet_reklamamars',       // откроется после прохождения РекламаМарс
    'planet_iionia':          'planet_sekreтус',          // откроется после прохождения Секретус
    'planet_emotsionariy':    'planet_iionia',            // откроется после прохождения ИИония
  };

  bool _isPlanetUnlocked(int index) {
    // Debug: разблокировка через 4 тапа
    if (DebugConfig.enabled && _debugUnlockedPlanets.contains(index)) {
      return true;
    }

    final planetId = _planets[index].id;
    final prerequisiteId = _unlockChains[planetId];
    // Нет пререквизита — планета открыта по умолчанию
    if (prerequisiteId == null) return true;
    // Ищем планету-пререквизит и проверяем, пройдена ли она
    final prerequisite = _planets.firstWhere((p) => p.id == prerequisiteId);
    return prerequisite.isCompleted;
  }

  void _openPlanetTasks() {
    final planet = _planets[_focusIndex];
    AnalyticsService.planetOpened(planet.id, planet.name);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => PlanetTasksBottomSheet(
        planet: planet,
        planetImage: _planetImages[_focusIndex],
        onTaskCompleted: (String taskId, int stars) {
          _saveTaskProgress(taskId, true, stars);
          // Находим номер задания
          final task = planet.tasks.firstWhere((t) => t.id == taskId);
          AnalyticsService.taskCompleted(planet.id, taskId, task.number, stars);
          // Проверяем, завершена ли планета целиком
          final allDone = planet.tasks.every((t) => t.isCompleted);
          if (allDone) {
            final totalStars = planet.tasks.fold(0, (sum, t) => sum + t.stars);
            AnalyticsService.planetCompleted(planet.id, planet.name, totalStars);
          }
          setState(() {});
        },
      ),
    );
  }

  // ─── Debug: тап по закрытой планете ───
  void _debugHandlePlanetTap(int index) {
    if (!DebugConfig.enabled) return;
    if (_isPlanetUnlocked(index)) return;

    if (_debugTapPlanetIndex != index) {
      _debugTapPlanetIndex = index;
      _debugTapCount = 1;
    } else {
      _debugTapCount++;
    }

    if (_debugTapCount >= DebugConfig.tapsToUnlock) {
      _debugTapCount = 0;
      setState(() {
        _debugUnlockedPlanets.add(index);
      });
    }
  }

  // ─── Debug: просмотр нарративов ───
  void _debugShowNarrativeMenu() {
    final planet = _planets[_focusIndex];
    final narrative = parseNarrativeForPlanet(planet.id);

    if (narrative == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Нет нарратива для ${planet.name}')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF2D1B4E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'DEBUG: ${planet.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (narrative.startNarratives.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.play_arrow, color: Colors.cyan),
                  title: Text(
                    'Начало (${narrative.startNarratives.length} блоков)',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _debugShowNarrativeSequence(
                      narrative.startNarratives
                          .map((b) => _DebugNarrBlock(narrative: b))
                          .toList(),
                    );
                  },
                ),
              if (narrative.theoryBlocks.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.menu_book, color: Colors.green),
                  title: Text(
                    'Теория (${narrative.theoryBlocks.length} блоков)',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _debugShowNarrativeSequence(
                      narrative.theoryBlocks
                          .map((b) => _DebugNarrBlock(theory: b))
                          .toList(),
                    );
                  },
                ),
              if (narrative.endNarratives.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.flag, color: Colors.orange),
                  title: Text(
                    'Конец (${narrative.endNarratives.length} блоков)',
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _debugShowNarrativeSequence(
                      narrative.endNarratives
                          .map((b) => _DebugNarrBlock(narrative: b))
                          .toList(),
                    );
                  },
                ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _debugShowNarrativeSequence(List<_DebugNarrBlock> blocks) {
    int currentIndex = 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final block = blocks[currentIndex];
            return Stack(
              children: [
                NarrativeBlockWidget(
                  key: ValueKey('debug_narr_$currentIndex'),
                  narrativeBlock: block.narrative,
                  theoryBlock: block.theory,
                  buttonText: currentIndex < blocks.length - 1
                      ? 'ДАЛЕЕ'
                      : 'ЗАКРЫТЬ',
                  onNext: () {
                    if (currentIndex < blocks.length - 1) {
                      setModalState(() {
                        currentIndex++;
                      });
                    } else {
                      Navigator.pop(ctx);
                    }
                  },
                ),
                // Счётчик
                Positioned(
                  top: MediaQuery.of(ctx).padding.top + 8,
                  right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${currentIndex + 1} / ${blocks.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/backgrounds/background.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    final planet = _planets[_focusIndex];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/backgrounds/background.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: GestureDetector(
            onHorizontalDragEnd: _onHorizontalDragEnd,
            behavior: HitTestBehavior.opaque,
            child: Column(
              children: [
                const SizedBox(height: 16),

                // Верхняя плашка с названием
                _buildTopBar(planet),

                // Орбита с планетами - занимает основную часть экрана
                Expanded(
                  child: _buildOrbit(),
                ),

                // Кнопка НАЧАТЬ — деактивирована для закрытых планет
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Debug: кнопка просмотра нарративов
                      if (DebugConfig.enabled)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GestureDetector(
                            onTap: _debugShowNarrativeMenu,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.red.withValues(alpha: 0.5)),
                              ),
                              child: const Text(
                                'DEBUG: Нарративы',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      _isPlanetUnlocked(_focusIndex)
                          ? CustomButton(
                        text: 'НАЧАТЬ',
                        onPressed: _openPlanetTasks,
                        style: CustomButtonStyle.transparent,
                      )
                          : CustomButton(
                        text: 'ЗАКРЫТО',
                        onPressed: null,
                        style: CustomButtonStyle.solid,
                        isEnabled: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(Planet planet) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 25),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.lerp(const Color(0xFFD4B8F0), const Color(0xFF9B6DD7), kTopBarGradientStrength)!,
            const Color(0xFFE8D5F5), // светлый центр
            Color.lerp(const Color(0xFFD4B8F0), const Color(0xFFDBA4E6), kTopBarGradientStrength)!,
          ],
        ),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(
          color: const Color(0xFFFFD54F), // золотистая обводка
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ColorFiltered(
            colorFilter: const ColorFilter.mode(
              Color(0xFF3B2560),
              BlendMode.srcIn,
            ),
            child: Image.asset(
              'assets/images/ui/colored_star.png',
              width: 32,
              height: 32,
            ),
          ),
          Expanded(
            child: Text(
              planet.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF3B2560),
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Icon(
            Icons.shopping_cart,
            color: const Color(0xFF3B2560),
            size: 30,
          ),
        ],
      ),
    );
  }

  Widget _buildOrbit() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        // Радиусы эллипса
        final radiusX = width * 0.7;
        final radiusY = height * 0.230;

        // Центр орбиты: фокусная планета (внизу эллипса, y = centerY + radiusY)
        // должна быть ровно по центру экрана → centerY = height/2 - radiusY
        // При изменении radiusY эллипс растёт/сжимается только вверх
        final centerX = width / 2;
        final centerY = height / 2 - radiusY;

        // Параметры масштабирования
        const minScale = 0.25;
        const maxScale = 1.0;

        final int planetCount = _planets.length;

        List<_PlanetData> planetsData = [];

        for (int i = 0; i < planetCount; i++) {
          // Смещение планеты i от текущей анимированной фокусной позиции
          double slotOffset = i - _animatedFocusPosition;
          // Нормализуем в [-planetCount/2, planetCount/2]
          while (slotOffset > planetCount / 2.0) { slotOffset -= planetCount; }
          while (slotOffset < -planetCount / 2.0) { slotOffset += planetCount; }

          // Нелинейный маппинг: slotOffset → theta (угол на эллипсе)
          final double theta = _slotToTheta(slotOffset, planetCount);

          // Позиция на эллипсе
          final x = centerX + radiusX * math.cos(theta);
          final y = centerY + radiusY * math.sin(theta);

          // Глубина: sin(theta) даёт -1 сверху, +1 снизу
          final z = (math.sin(theta) + 1) / 2;

          // Масштаб зависит от глубины
          final scale = minScale + (maxScale - minScale) * z;

          // Все планеты полностью непрозрачные (затемнение вместо прозрачности)
          const opacity = 1.0;

          planetsData.add(_PlanetData(
            index: i,
            x: x,
            y: y,
            z: z,
            scale: scale,
            opacity: opacity,
            theta: theta,
            slotOffset: slotOffset,
          ));
        }

        // Сортируем по глубине (дальние рисуются первыми)
        planetsData.sort((a, b) => a.z.compareTo(b.z));

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Линия орбиты (эллипс)
            Positioned(
              left: centerX - radiusX,
              top: centerY - radiusY,
              child: Container(
                width: radiusX * 2,
                height: radiusY * 2,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFFaf96e4).withValues(alpha: 0.3),
                    width: 6,
                  ),
                  borderRadius: BorderRadius.all(
                    Radius.elliptical(radiusX, radiusY),
                  ),
                ),
              ),
            ),

            // Планеты
            ...planetsData.map((data) {
              // Абсолютное расстояние от фокуса в слотах (0 = фокус, 1 = сосед и т.д.)
              final double stepsFromFocus = data.slotOffset.abs();

              // Размер планеты: четыре зоны
              // 0 = kFocusedSize, 1 = kSideSize, 2..backStart = kBackgroundSize,
              // backStart..halfCount = kBackgroundSize → kBackCenterSize
              final double halfCount = planetCount / 2.0;
              // Зона сжатия к центру задней стороны: последние 2 слота с каждой стороны
              final double backFadeSlots = 2.0;
              final double backFadeStart = halfCount - backFadeSlots;

              double size;
              if (stepsFromFocus < 1.0) {
                final double t = stepsFromFocus;
                final double smooth = t * t * (3.0 - 2.0 * t);
                size = kFocusedSize + (kSideSize - kFocusedSize) * smooth;
              } else if (stepsFromFocus < 2.0) {
                final double t = stepsFromFocus - 1.0;
                final double smooth = t * t * (3.0 - 2.0 * t);
                size = kSideSize + (kBackgroundSize - kSideSize) * smooth;
              } else if (stepsFromFocus < backFadeStart) {
                size = kBackgroundSize;
              } else {
                // Плавное уменьшение от kBackgroundSize до kBackCenterSize
                final double t = ((stepsFromFocus - backFadeStart) / backFadeSlots).clamp(0.0, 1.0);
                final double smooth = t * t * (3.0 - 2.0 * t);
                size = kBackgroundSize + (kBackCenterSize - kBackgroundSize) * smooth;
              }

              // focusBlend для плавного появления UI (кольцо, проценты).
              // Нормализация: 0 = фокус, 1 = самая дальняя точка орбиты.
              final double maxSteps = planetCount / 2.0;
              final double distFromFocus = (stepsFromFocus / maxSteps).clamp(0.0, 1.0);
              final double focusBlend = math.pow(1.0 - distFromFocus, 3.0).toDouble();

              // Плавная прозрачность UI элементов на планете (кольцо + проценты)
              // Появляются только когда планета почти в фокусе
              final double uiOpacity = (focusBlend > 0.85)
                  ? ((focusBlend - 0.85) / 0.15).clamp(0.0, 1.0)
                  : 0.0;

              // Плавный коэффициент для размера картинки (вместо резкого 0.85 / 1.0)
              final double imageScale = 1.0 - 0.15 * focusBlend;

              // Планета открыта, если она первая или предыдущая полностью пройдена
              final bool isUnlocked = _isPlanetUnlocked(data.index);

              // Прогресс конкретной планеты (0.0 - 1.0)
              final planetProgress = _planets[data.index].progress;

              return Positioned(
                left: data.x - size / 2,
                top: data.y - size / 2,
                child: GestureDetector(
                  onTap: () {
                    if (data.index == _focusIndex) {
                      _debugHandlePlanetTap(data.index);
                    } else {
                      _animateToIndex(data.index);
                    }
                  },
                  child: SizedBox(
                    width: size,
                    height: size,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Картинка планеты (рисуется первой, чтобы кольцо было поверх)
                        ColorFiltered(
                          colorFilter: !isUnlocked
                          // Закрытая планета: приглушённый цвет (десатурация + затемнение)
                              ? const ColorFilter.matrix([
                            0.5, 0.10, 0.10, 0, -70,
                            0.15, 0.5, 0.10, 0, -70,
                            0.15, 0.15, 0.5, 0, -70,
                            0,    0,    0,   1,   0,
                          ])
                          // Открытая планета: яркость зависит от прогресса
                          // 0% пройдено → приглушённая (saturation=0.4)
                          // 100% пройдено → полный цвет (saturation=1.0)
                              : _progressColorFilter(planetProgress),
                          child: ClipOval(
                            child: Image.asset(
                              _planetImages[data.index],
                              width: size * imageScale,
                              height: size * imageScale,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),

                        // Прогресс-кольцо ПОВЕРХ планеты — плавное появление через uiOpacity
                        // Размер кольца регулируется параметром kProgressRingRadius (наверху файла)
                        if (uiOpacity > 0) ...[
                          Opacity(
                            opacity: uiOpacity,
                            child: SizedBox(
                              width: size * kProgressRingRadius,
                              height: size * kProgressRingRadius,
                              child: CircularProgressIndicator(
                                value: 1.0,
                                strokeWidth: 12,
                                backgroundColor: Colors.transparent,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.black.withValues(alpha: 0.35),
                                ),
                              ),
                            ),
                          ),
                          Opacity(
                            opacity: uiOpacity,
                            child: SizedBox(
                              width: size * kProgressRingRadius,
                              height: size * kProgressRingRadius,
                              child: CircularProgressIndicator(
                                value: planetProgress,
                                strokeWidth: 6,
                                backgroundColor: Colors.transparent,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF7B5EAE),
                                ),
                              ),
                            ),
                          ),
                        ],

                        // Процент — плавное появление через uiOpacity
                        if (uiOpacity > 0)
                          Opacity(
                            opacity: uiOpacity,
                            child: Text(
                              '${(planetProgress * 100).toInt()}%',
                              style: TextStyle(
                                color: const Color(0xFF2d1b4e),
                                fontSize: size * 0.1,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _PlanetData {
  final int index;
  final double x;
  final double y;
  final double z;
  final double scale;
  final double opacity;
  final double theta;
  final double slotOffset;

  _PlanetData({
    required this.index,
    required this.x,
    required this.y,
    required this.z,
    required this.scale,
    required this.opacity,
    required this.theta,
    required this.slotOffset,
  });
}

/// Вспомогательный класс для debug-просмотра нарративов.
class _DebugNarrBlock {
  final NarrativeBlock? narrative;
  final TheoryBlock? theory;
  const _DebugNarrBlock({this.narrative, this.theory});
}