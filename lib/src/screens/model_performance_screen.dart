// Presents recorded offline evaluation results and dataset counts for the
// documented experiments; values here are report data, not live model metrics.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/app_card.dart';

class ModelPerformanceScreen extends StatelessWidget {
  const ModelPerformanceScreen({super.key});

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
                    'These are ResNet50 Keras test-split results before TFLite export. The exported model passed a smoke test, but has not been evaluated across the full test split. The test images were also inspected in earlier experiments, so treat this score as informative rather than fully independent. It is not a live scan statistic.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                ],
              ),
            ),
            const SectionTitle(
              title: 'MobileNetV2 augmentation comparison - validation',
            ),
            ..._experiments.map(
              (experiment) => _ExperimentTile(result: experiment),
            ),
            const SectionTitle(
              title: 'Architecture comparison - validation, Experiment B',
            ),
            ..._architectures.map(
              (experiment) => _ExperimentTile(result: experiment),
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
                        'Test accuracy and macro F1 summarize performance across the held-out evaluation images.',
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
                  label: 'Test accuracy',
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
