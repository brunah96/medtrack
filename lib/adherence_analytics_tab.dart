import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'adherence_analytics_logic.dart';

class AdherenceAnalyticsTab extends StatefulWidget {
  const AdherenceAnalyticsTab({
    super.key,
    required this.patientId,
  });

  final String patientId;

  @override
  State<AdherenceAnalyticsTab> createState() => _AdherenceAnalyticsTabState();
}

class _AdherenceAnalyticsTabState extends State<AdherenceAnalyticsTab> {
  AdherenceTimeframe _timeframe = AdherenceTimeframe.weekly;
  Future<AdherenceStats>? _statsFuture;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _statsFuture = _loadStats(_timeframe);
    });
  }

  Future<AdherenceStats> _loadStats(AdherenceTimeframe timeframe) async {
    final now = DateTime.now();
    final bounds = adherencePeriodBounds(timeframe: timeframe, now: now);

    final prescriptionsSnap = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.patientId)
        .collection('prescriptions')
        .where('active', isEqualTo: true)
        .get();

    final prescriptions = <AdherencePrescription>[];
    for (final doc in prescriptionsSnap.docs) {
      final data = doc.data();
      final createdRaw = data['createdAt'];
      final endRaw = data['endDate'];
      prescriptions.add(
        AdherencePrescription(
          id: doc.id,
          days: List<String>.from(data['days'] ?? []),
          times: List<String>.from(data['times'] ?? []),
          createdAt: createdRaw is Timestamp ? createdRaw.toDate() : null,
          endDate: endRaw is Timestamp ? endRaw.toDate() : null,
        ),
      );
    }

    final intakeRecords = <AdherenceIntakeRecord>[];
    for (final rx in prescriptions) {
      final intakeSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.patientId)
          .collection('prescriptions')
          .doc(rx.id)
          .collection('intakeRecords')
          .get();

      for (final doc in intakeSnap.docs) {
        final data = doc.data();
        final confirmedRaw = data['confirmedAt'] ?? data['createdAt'];
        if (confirmedRaw is! Timestamp) continue;
        final confirmedAt = confirmedRaw.toDate();
        if (confirmedAt.isBefore(bounds.start) ||
            confirmedAt.isAfter(bounds.end)) {
          continue;
        }
        intakeRecords.add(
          AdherenceIntakeRecord(
            prescriptionId: rx.id,
            confirmedAt: confirmedAt,
            scheduledTime: data['scheduledTime'] as String?,
          ),
        );
      }
    }

    return computeAdherenceStats(
      prescriptions: prescriptions,
      intakeRecords: intakeRecords,
      timeframe: timeframe,
      now: now,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Análise de Adesão',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Percentagem de doses tomadas vs. perdidas com base no histórico de tomas.',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              SegmentedButton<AdherenceTimeframe>(
                segments: AdherenceTimeframe.values
                    .map(
                      (t) => ButtonSegment(
                        value: t,
                        label: Text(t.label),
                      ),
                    )
                    .toList(),
                selected: {_timeframe},
                onSelectionChanged: (selected) {
                  setState(() => _timeframe = selected.first);
                  _reload();
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<AdherenceStats>(
            future: _statsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Erro ao carregar dados: ${snapshot.error}'),
                  ),
                );
              }

              final stats = snapshot.data!;
              if (stats.expectedDoses == 0) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.insights_outlined,
                            size: 64, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text(
                          'Sem doses no período',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Não há doses agendadas já vencidas no intervalo ${_timeframe.label.toLowerCase()}.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  children: [
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 200,
                              width: 200,
                              child: CustomPaint(
                                painter: _AdherencePieChartPainter(
                                  takenPercent: stats.takenPercent,
                                  missedPercent: stats.missedPercent,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${stats.takenPercent.toStringAsFixed(0)}%',
                                        style: const TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2E7D32),
                                        ),
                                      ),
                                      const Text(
                                        'adesão',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            _LegendRow(
                              color: const Color(0xFF43A047),
                              label: 'Tomadas',
                              count: stats.takenDoses,
                              percent: stats.takenPercent,
                            ),
                            const SizedBox(height: 12),
                            _LegendRow(
                              color: const Color(0xFFE53935),
                              label: 'Perdidas',
                              count: stats.missedDoses,
                              percent: stats.missedPercent,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            _SummaryTile(
                              label: 'Esperadas',
                              value: '${stats.expectedDoses}',
                              color: const Color(0xFF1976D2),
                            ),
                            _SummaryTile(
                              label: 'Tomadas',
                              value: '${stats.takenDoses}',
                              color: const Color(0xFF43A047),
                            ),
                            _SummaryTile(
                              label: 'Perdidas',
                              value: '${stats.missedDoses}',
                              color: const Color(0xFFE53935),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.count,
    required this.percent,
  });

  final Color color;
  final String label;
  final int count;
  final double percent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          '$count (${percent.toStringAsFixed(0)}%)',
          style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _AdherencePieChartPainter extends CustomPainter {
  _AdherencePieChartPainter({
    required this.takenPercent,
    required this.missedPercent,
  });

  final double takenPercent;
  final double missedPercent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    const stroke = 28.0;
    final rect = Rect.fromCircle(center: center, radius: radius - stroke / 2);

    final takenSweep = 2 * math.pi * (takenPercent / 100);
    final missedSweep = 2 * math.pi * (missedPercent / 100);

    final bgPaint = Paint()
      ..color = const Color(0xFFECEFF1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 0, 2 * math.pi, false, bgPaint);

    if (takenPercent > 0) {
      final takenPaint = Paint()
        ..color = const Color(0xFF43A047)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -math.pi / 2, takenSweep, false, takenPaint);
    }

    if (missedPercent > 0) {
      final missedPaint = Paint()
        ..color = const Color(0xFFE53935)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2 + takenSweep,
        missedSweep,
        false,
        missedPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AdherencePieChartPainter oldDelegate) {
    return oldDelegate.takenPercent != takenPercent ||
        oldDelegate.missedPercent != missedPercent;
  }
}
