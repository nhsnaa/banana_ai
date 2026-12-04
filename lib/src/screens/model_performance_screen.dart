// Presents recorded offline evaluation results and dataset counts for the
// documented experiments; values here are report data, not live model metrics.
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/banana_variety.dart';
import '../services/scan_history_store.dart';
import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class ModelPerformanceScreen extends StatefulWidget {
  const ModelPerformanceScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<ModelPerformanceScreen> createState() => _ModelPerformanceScreenState();
}

class _ModelPerformanceScreenState extends State<ModelPerformanceScreen> {
  final ScanHistoryStore _historyStore = ScanHistoryStore();
  late final Future<List<ScanResult>> _scans = _loadScans();

  // A missing or unreadable database must not take the screen down: the screen
  // is evidence, and it can still show the model's measured numbers without the
  // user's own review counts.
  Future<List<ScanResult>> _loadScans() async {
    try {
      return await _historyStore.load(userId: widget.user.id);
    } catch (error) {
      debugPrint('Unable to load scan review data: $error');
      return const <ScanResult>[];
    }
  }

  static const _datasetCounts = [
    _ClassCount('Cavendish', 203, 58, 29),
    _ClassCount('Mas Pisang', 207, 59, 29),
    _ClassCount('Pisang Raja Udang', 206, 59, 29),
    _ClassCount('Pisang Shaba', 207, 59, 30),
    _ClassCount('Pisang Tanduk', 208, 59, 30),
    _ClassCount('Non-banana', 206, 59, 29),
  ];

  static const _classes = [
    'Cavendish',
    'Mas Pisang',
    'Pisang Raja Udang',
    'Pisang Shaba',
    'Pisang Tanduk',
    'Non-banana',
  ];

  static const _experiments = [
    _ExperimentResult(
      name: 'Experiment A',
      augmentation: 'No augmentation',
      accuracy: '89.80%',
      macroF1: '89.75%',
    ),
    _ExperimentResult(
      name: 'Experiment B',
      augmentation: 'Horizontal flip',
      accuracy: '89.80%',
      macroF1: '89.77%',
      isBest: true,
    ),
    _ExperimentResult(
      name: 'Experiment C',
      augmentation: 'Flip, rotation +/-15 deg, brightness +/-15%',
      accuracy: '89.80%',
      macroF1: '89.74%',
    ),
  ];

  static const _architectures = [
    _ExperimentResult(
      name: 'MobileNetV2',
      augmentation: 'Experiment B: horizontal flip',
      accuracy: '89.80%',
      macroF1: '89.77%',
    ),
    _ExperimentResult(
      name: 'MobileNetV3Small',
      augmentation: 'Experiment B: horizontal flip',
      accuracy: '84.99%',
      macroF1: '84.99%',
    ),
    _ExperimentResult(
      name: 'ResNet50',
      augmentation: 'Experiment B: horizontal flip',
      accuracy: '92.07%',
      macroF1: '92.06%',
      isBest: true,
    ),
  ];

  // Shipped .tflite measured on the 176-image test split.
  // Source: reports/eval_test_nearest.json — rows are the true class, columns the
  // prediction, in the same order as _classes.
  static const _confusion = <List<int>>[
    [26, 1, 1, 0, 1, 0],
    [2, 23, 2, 0, 2, 0],
    [0, 1, 26, 0, 1, 1],
    [0, 1, 0, 29, 0, 0],
    [1, 1, 0, 0, 28, 0],
    [0, 0, 0, 0, 0, 29],
  ];

  // (class, precision, recall, F1, support) — reports/per_class_test_nearest.csv
  static const _perClassTest = <(String, double, double, double, int)>[
    ('Cavendish', 89.7, 89.7, 89.7, 29),
    ('Pisang Mas', 85.2, 79.3, 82.1, 29),
    ('Pisang Raja Udang', 89.7, 89.7, 89.7, 29),
    ('Pisang Shaba', 100, 96.7, 98.3, 30),
    ('Pisang Tanduk', 87.5, 93.3, 90.3, 30),
    ('Non-banana', 96.7, 100, 98.3, 29),
  ];

  // (model, TFLite size MB, CPU median ms/image, test accuracy %)
  // Size and timing: notebook stage 12 benchmark. Accuracy: reports/
  // eval_test_nearest.json and eval_mobilenetv3small_test.json, same 176 images.
  static const _benchmark = <(String, double, double, double)>[
    ('ResNet50 (shipped)', 90.64, 106.09, 91.48),
    ('MobileNetV3Small', 3.87, 5.90, 85.80),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'AI Performance',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Icon(Icons.insights_outlined, color: AppColors.blue),
              ],
            ),
            _PerformanceHero(),
            const SizedBox(height: 18),
            _CollapsibleSection(
              icon: Icons.grid_on_rounded,
              color: AppColors.blue,
              title: 'Technical detail',
              subtitle: 'Confusion matrix, per-class F1, size and speed',
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'The test split was evaluated once, after the model was chosen on the validation split. 92.07% is validation accuracy and 91.48% is the test result: both are real, they answer different questions.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                      height: 1.45,
                    ),
                  ),
                ),
                _ConfusionMatrixCard(matrix: _confusion),
                const SizedBox(height: 10),
                _PerClassMetricsCard(rows: _perClassTest),
                const SizedBox(height: 10),
                _CostCard(rows: _benchmark),
              ],
            ),
            const SizedBox(height: 10),
            _CollapsibleSection(
              icon: Icons.tune,
              color: AppColors.mint,
              title: 'How the model was chosen',
              subtitle: 'Validation results across experiments and architectures',
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Three augmentation policies were compared on MobileNetV2; horizontal flip won by under 0.05pp. The winning policy was then applied to three backbones. ResNet50 led on validation, so only it made the single test pass.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                      height: 1.45,
                    ),
                  ),
                ),
                _MeasuredComparisonChart(
                  title: 'Validation macro F1 by experiment',
                  results: _experiments,
                  metric: _ComparisonMetric.macroF1,
                ),
                const SizedBox(height: 10),
                ..._experiments.map(
                  (experiment) => _ExperimentTile(result: experiment),
                ),
                const SizedBox(height: 10),
                _MeasuredComparisonChart(
                  title: 'Validation accuracy by architecture',
                  results: _architectures,
                  metric: _ComparisonMetric.accuracy,
                ),
                const SizedBox(height: 10),
                ..._architectures.map(
                  (experiment) => _ExperimentTile(result: experiment),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const SectionTitle(title: 'Your scan-review data'),
            FutureBuilder<List<ScanResult>>(
              future: _scans,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const AppCard(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return AppCard(
                    child: Text(
                      'Your saved scan feedback could not be loaded.',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  );
                }
                return _ScanReviewEvidence(scans: snapshot.data ?? const []);
              },
            ),
            const SizedBox(height: 10),
            _CollapsibleSection(
              icon: Icons.dataset_outlined,
              color: AppColors.purple,
              title: 'Dataset',
              subtitle: '1,237 train · 353 validation · 176 test',
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _DatasetFact(
                              value: '6',
                              label: 'output classes',
                              color: AppColors.blue,
                            ),
                          ),
                          Expanded(
                            child: _DatasetFact(
                              value: '5',
                              label: 'banana varieties',
                              color: AppColors.freshGreen,
                            ),
                          ),
                          Expanded(
                            child: _DatasetFact(
                              value: '1',
                              label: 'non-banana class',
                              color: AppColors.gold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _DatasetCountTable(rows: _datasetCounts),
                      const SizedBox(height: 16),
                      Text(
                        'Classes',
                        style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            _classes
                                .map((label) => _ClassLabel(label: label))
                                .toList(),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'This notebook starts from an unaugmented source export. Experiment A/B/C augmentation is applied only to training images; validation and test images stay unchanged.',
                        style: TextStyle(color: AppColors.muted, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _CollapsibleSection(
              icon: Icons.record_voice_over_outlined,
              color: AppColors.gold,
              title: 'What to tell a user',
              subtitle: 'Two sentences, and the Gemini caveat',
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ExplanationRow(
                        icon: Icons.photo_camera_outlined,
                        color: AppColors.blue,
                        text:
                            'The percentage on a scan is the model score for that image. It is not the model accuracy and does not guarantee a correct identification.',
                      ),
                      const SizedBox(height: 12),
                      _ExplanationRow(
                        icon: Icons.info_outline,
                        color: AppColors.gold,
                        text:
                            'Results vary with image quality and with photos unlike those in the dataset. BananaID supports only the listed classes.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AppCard(
                  color: AppColors.cardAlt,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.auto_awesome, color: AppColors.gold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Gemini provides a second opinion and image-based guidance. It has not been evaluated on the held-out test set, so its responses are not included in these accuracy or F1 results.',
                          style: TextStyle(color: AppColors.muted, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExperimentResult {
  const _ExperimentResult({
    required this.name,
    required this.augmentation,
    required this.accuracy,
    required this.macroF1,
    this.isBest = false,
  });

  final String name;
  final String augmentation;
  final String accuracy;
  final String macroF1;
  final bool isBest;
}

class _ClassCount {
  const _ClassCount(this.name, this.train, this.validation, this.test);

  final String name;
  final int train;
  final int validation;
  final int test;
}

class _DatasetCountTable extends StatelessWidget {
  const _DatasetCountTable({required this.rows});

  final List<_ClassCount> rows;

  @override
  Widget build(BuildContext context) {
    Widget countCell(String value, {bool alignRight = false}) => Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Text(
        value,
        style: TextStyle(color: AppColors.muted, fontSize: 11),
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(
                'Class',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Expanded(flex: 2, child: countCell('Train', alignRight: true)),
            Expanded(flex: 2, child: countCell('Valid', alignRight: true)),
            Expanded(flex: 2, child: countCell('Test', alignRight: true)),
          ],
        ),
        const SizedBox(height: 6),
        Divider(height: 1, color: AppColors.border),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    row.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.text, fontSize: 11),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: countCell('${row.train}', alignRight: true),
                ),
                Expanded(
                  flex: 2,
                  child: countCell('${row.validation}', alignRight: true),
                ),
                Expanded(
                  flex: 2,
                  child: countCell('${row.test}', alignRight: true),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _ExperimentTile extends StatelessWidget {
  const _ExperimentTile({required this.result});

  final _ExperimentResult result;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  result.name,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (result.isBest)
                Text(
                  'Highest macro F1',
                  style: TextStyle(
                    color: AppColors.freshGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            result.augmentation,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _CompactMetric(
                  label: 'Validation accuracy',
                  value: result.accuracy,
                  color: AppColors.blue,
                ),
              ),
              Expanded(
                child: _CompactMetric(
                  label: 'Macro F1',
                  value: result.macroF1,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _ComparisonMetric { accuracy, macroF1 }

class _MeasuredComparisonChart extends StatelessWidget {
  const _MeasuredComparisonChart({
    required this.title,
    required this.results,
    required this.metric,
  });

  final String title;
  final List<_ExperimentResult> results;
  final _ComparisonMetric metric;

  double _valueFor(_ExperimentResult result) {
    final raw =
        metric == _ComparisonMetric.accuracy ? result.accuracy : result.macroF1;
    return double.parse(raw.replaceAll('%', ''));
  }

  Color _colorFor(int index) => switch (index) {
    0 => AppColors.blue,
    1 => AppColors.freshGreen,
    _ => AppColors.gold,
  };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.cardAlt,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: AppColors.blue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                'Recorded',
                style: TextStyle(
                  color: AppColors.mint,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(results.length, (index) {
            final result = results[index];
            final value = _valueFor(result);
            final color = _colorFor(index);
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == results.length - 1 ? 0 : 13,
              ),
              child: _MetricBar(label: result.name, value: value, color: color),
            );
          }),
          const SizedBox(height: 12),
          Text(
            'Each bar reflects the recorded offline evaluation result, not a live scan outcome.',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = (value / 100).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '${value.toStringAsFixed(2)}%',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder:
                (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 8,
                  backgroundColor: AppColors.background.withValues(alpha: 0.7),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
          ),
        ),
      ],
    );
  }
}

class _PerformanceHero extends StatelessWidget {
  const _PerformanceHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF173A21), Color(0xFF0C1F13)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.blue.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.memory_outlined,
                  color: AppColors.blue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'ResNet50 · TensorFlow Lite on this device',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '90.6 MB',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '91.48',
                style: TextStyle(
                  color: AppColors.freshGreen,
                  fontSize: 46,
                  height: 0.95,
                  letterSpacing: -2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 2),
                child: Text(
                  '%',
                  style: TextStyle(
                    color: AppColors.freshGreen,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6, left: 8),
                  child: Text(
                    'on 176 test images',
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroPill(icon: Icons.photo_library_outlined, label: '176 images'),
              _HeroPill(
                icon: Icons.workspace_premium_outlined,
                label: 'Top-3 100%',
              ),
              _HeroPill(icon: Icons.speed_outlined, label: 'ECE 0.057'),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'About 9 of every 10 new photos are identified correctly. Anything under 70% is shown as "Review suggested" instead of an answer.',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.trending_down, color: AppColors.gold, size: 16),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Weakest class: Pisang Mas, F1 82.1%. Non-banana is never mistaken for a variety.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.mint),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CollapsibleSection extends StatelessWidget {
  const _CollapsibleSection({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        backgroundColor: AppColors.card,
        collapsedBackgroundColor: AppColors.card,
        collapsedShape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: AppColors.border),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: AppColors.gold.withValues(alpha: 0.45)),
        ),
        iconColor: color,
        collapsedIconColor: color,
        leading: Icon(icon, color: color, size: 20),
        title: Text(
          title,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
        children: children,
      ),
    );
  }
}

class _ConfusionMatrixCard extends StatelessWidget {
  const _ConfusionMatrixCard({required this.matrix});

  final List<List<int>> matrix;

  static const List<String> _short = [
    'Cav',
    'Mas',
    'Udang',
    'Shaba',
    'Tanduk',
    'Non',
  ];

  @override
  Widget build(BuildContext context) {
    final peak = matrix
        .expand((row) => row)
        .fold<int>(0, (best, value) => value > best ? value : best);

    return AppCard(
      color: AppColors.cardAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.grid_on_rounded, color: AppColors.blue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Where the errors are',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '176 images',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const SizedBox(width: 44),
              for (final label in _short)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row < matrix.length; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(
                      _short[row],
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  for (var col = 0; col < matrix[row].length; col++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: AspectRatio(
                          aspectRatio: 1.35,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _cellColor(
                                row,
                                col,
                                matrix[row][col],
                                peak,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Text(
                                '${matrix[row][col]}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color:
                                      row == col
                                          ? AppColors.background
                                          : AppColors.text,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          Text(
            'Rows are the true variety, columns the prediction. Green cells are correct, amber cells are mistakes. Pisang Mas is the weakest class; non-banana is never confused.',
            style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }

  static Color _cellColor(int row, int col, int value, int peak) {
    if (value == 0) return AppColors.background.withValues(alpha: 0.65);
    if (row == col) return AppColors.freshGreen;
    final strength = (0.3 + 0.45 * (value / peak)).clamp(0.3, 0.75);
    return AppColors.gold.withValues(alpha: strength);
  }
}

class _PerClassMetricsCard extends StatelessWidget {
  const _PerClassMetricsCard({required this.rows});

  final List<(String, double, double, double, int)> rows;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.cardAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.pie_chart_outline, color: AppColors.gold, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Precision, recall and F1',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          row.$1,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        'n=${row.$5}',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'P ${row.$2.toStringAsFixed(1)}% · R ${row.$3.toStringAsFixed(1)}%',
                    style: TextStyle(color: AppColors.muted, fontSize: 10.5),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (row.$4 / 100).clamp(0.0, 1.0),
                      minHeight: 7,
                      backgroundColor: AppColors.background.withValues(
                        alpha: 0.7,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        row.$4 >= 95
                            ? AppColors.freshGreen
                            : row.$4 >= 88
                            ? AppColors.blue
                            : AppColors.gold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Text(
            'F1 bars: green at 95% and above, blue from 88%, amber below. Pisang Mas at 82.1% is where a future dataset should grow.',
            style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _CostCard extends StatelessWidget {
  const _CostCard({required this.rows});

  // (name, size MB, CPU ms, test accuracy %)
  final List<(String, double, double, double)> rows;

  @override
  Widget build(BuildContext context) {
    final maxSize = rows
        .map((row) => row.$2)
        .fold<double>(1, (best, value) => value > best ? value : best);

    final shipped = rows.firstWhere(
      (row) => row.$1.startsWith('ResNet'),
      orElse: () => rows.first,
    );
    final small = rows.firstWhere(
      (row) => row.$1.contains('MobileNet'),
      orElse: () => rows.last,
    );
    final sizeRatio = (shipped.$2 / small.$2).round();
    final accuracyGap = (shipped.$4 - small.$4).abs();

    return AppCard(
      color: AppColors.cardAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.straighten, color: AppColors.purple, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Measured trade-off',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'About $sizeRatio× smaller',
                  style: TextStyle(
                    color: AppColors.freshGreen,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextSpan(
                  text: ' costs ',
                  style: TextStyle(color: AppColors.muted),
                ),
                TextSpan(
                  text: '${accuracyGap.toStringAsFixed(1)} points',
                  style: TextStyle(
                    color: AppColors.gold,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextSpan(
                  text: ' of accuracy.',
                  style: TextStyle(color: AppColors.muted),
                ),
              ],
            ),
            style: const TextStyle(fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 14),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          row.$1,
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${row.$4.toStringAsFixed(2)}%',
                        style: TextStyle(
                          color: row.$1.startsWith('ResNet')
                              ? AppColors.freshGreen
                              : AppColors.gold,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${row.$2.toStringAsFixed(2)} MB · ${row.$3.toStringAsFixed(1)} ms per image',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (row.$2 / maxSize).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: AppColors.background.withValues(
                        alpha: 0.7,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        row.$1.startsWith('ResNet')
                            ? AppColors.gold
                            : AppColors.freshGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Text(
            'Both models scored on the same 176 test images. Times come from the notebook CPU benchmark, not the phone.',
            style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _ScanReviewEvidence extends StatelessWidget {
  const _ScanReviewEvidence({required this.scans});

  final List<ScanResult> scans;

  @override
  Widget build(BuildContext context) {
    final reviewed =
        scans
            .where(
              (scan) => scan.feedbackStatus != ScanFeedbackStatus.unanswered,
            )
            .toList();
    final correct =
        reviewed
            .where((scan) => scan.feedbackStatus == ScanFeedbackStatus.correct)
            .length;
    final incorrect =
        reviewed
            .where(
              (scan) => scan.feedbackStatus == ScanFeedbackStatus.incorrect,
            )
            .length;
    final unsure =
        reviewed
            .where((scan) => scan.feedbackStatus == ScanFeedbackStatus.unsure)
            .length;
    final maxCount = [
      correct,
      incorrect,
      unsure,
      1,
    ].reduce((a, b) => a > b ? a : b);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.freshGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.fact_check_outlined,
                  color: AppColors.freshGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Your reviewed scans',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${reviewed.length} responses',
                style: TextStyle(
                  color: AppColors.mint,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            reviewed.isEmpty
                ? 'No scan responses yet. Review a saved scan to record whether its result looks correct.'
                : 'These are your responses on this device. They are evidence for later review, not measured model accuracy.',
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
          if (reviewed.isNotEmpty) ...[
            const SizedBox(height: 16),
            _FeedbackEvidenceBar(
              label: 'Marked correct',
              count: correct,
              maxCount: maxCount,
              color: AppColors.freshGreen,
            ),
            const SizedBox(height: 11),
            _FeedbackEvidenceBar(
              label: 'Marked incorrect',
              count: incorrect,
              maxCount: maxCount,
              color: AppColors.danger,
            ),
            const SizedBox(height: 11),
            _FeedbackEvidenceBar(
              label: 'Not sure',
              count: unsure,
              maxCount: maxCount,
              color: AppColors.gold,
            ),
          ],
        ],
      ),
    );
  }
}

class _FeedbackEvidenceBar extends StatelessWidget {
  const _FeedbackEvidenceBar({
    required this.label,
    required this.count,
    required this.maxCount,
    required this.color,
  });

  final String label;
  final int count;
  final int maxCount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final progress = count / maxCount;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: AppColors.text, fontSize: 12),
              ),
            ),
            Text(
              '$count',
              style: TextStyle(color: color, fontWeight: FontWeight.w900),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 7,
            backgroundColor: AppColors.cardAlt,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _CompactMetric extends StatelessWidget {
  const _CompactMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 30,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              ),
              Text(
                value,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DatasetFact extends StatelessWidget {
  const _DatasetFact({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 21,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.25),
        ),
      ],
    );
  }
}

class _ClassLabel extends StatelessWidget {
  const _ClassLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.cardAlt,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.text,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ExplanationRow extends StatelessWidget {
  const _ExplanationRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: AppColors.muted, height: 1.4),
          ),
        ),
      ],
    );
  }
}
