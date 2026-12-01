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
  late final Future<List<ScanResult>> _scans;

  @override
  void initState() {
    super.initState();
    _scans = _historyStore.load(userId: widget.user.id);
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
            Padding(
              padding: EdgeInsets.only(left: 14, bottom: 8),
              child: Text(
                'Validation comparisons and final test evaluation',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
            AppCard(
              color: AppColors.cardAlt,
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.blue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.memory_outlined, color: AppColors.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ResNet50 - Experiment B',
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Current TensorFlow Lite classifier on this device',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle(title: 'Final test evaluation'),
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _HeadlineMetric(
                          label: 'Test accuracy',
                          value: '91.48%',
                          color: AppColors.freshGreen,
                        ),
                      ),
                      Container(width: 1, height: 54, color: AppColors.border),
                      Expanded(
                        child: _HeadlineMetric(
                          label: 'Test macro F1',
                          value: '91.40%',
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'These are ResNet50 Keras test-split results. The exported TFLite model was then evaluated independently on the same 176 images and matched exactly: 91.48% accuracy, 91.40% macro F1. The test images were inspected during earlier experiments, so treat this score as informative rather than fully independent. It is not a live scan statistic.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SectionTitle(title: 'Augmentation comparison'),
            Text(
              'MobileNetV2 evaluation metrics from the documented A/B/C experiments.',
              style: TextStyle(color: AppColors.muted, height: 1.35),
            ),
            const SizedBox(height: 10),
            _MeasuredComparisonChart(
              title: 'Validation macro F1 by experiment',
              results: _experiments,
              metric: _ComparisonMetric.macroF1,
            ),
            const SizedBox(height: 10),
            ..._experiments.map(
              (experiment) => _ExperimentTile(result: experiment),
            ),
            const SectionTitle(title: 'Architecture comparison'),
            Text(
              'All architectures were evaluated on the validation split using Experiment B augmentation (horizontal flip). The single test-split pass was made by the selected model only.',
              style: TextStyle(color: AppColors.muted, height: 1.35),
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
            const SectionTitle(title: 'Dataset summary'),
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
                  Text(
                    'Clean source dataset split',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '1,237 train  |  353 validation  |  176 test',
                    style: TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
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
            const SectionTitle(title: 'What these numbers mean'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ExplanationRow(
                    icon: Icons.fact_check_outlined,
                    color: AppColors.freshGreen,
                    text:
                        'Test accuracy and macro F1 come from the single test-split pass of the selected model. The augmentation and architecture comparisons above are validation results, used to make those choices.',
                  ),
                  const SizedBox(height: 12),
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
                        'Results can vary with image quality and with photos unlike those in the dataset. BananaID supports only the listed classes.',
                  ),
                ],
              ),
            ),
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

class _HeadlineMetric extends StatelessWidget {
  const _HeadlineMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 23,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted, fontSize: 11),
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
