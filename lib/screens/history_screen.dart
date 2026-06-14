import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../models/greenhouse_state.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      backgroundColor: const Color(0xFFF1F8E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        title: const Text('История', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: const TabBar(
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            Tab(text: 'Температура'),
            Tab(text: 'События'),
          ],
        ),
      ),
      body: TabBarView(children: [
        _TempChart(),
        _EventLog(),
      ]),
    ),
  );
}

class _TempChart extends StatelessWidget {
  final _ref = FirebaseDatabase.instance.ref('greenhouse/sensors');

  _TempChart();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _ref.limitToLast(1).onValue,
    builder: (ctx, snap) {
      // For a real chart we'd query history. Here we show last reading + sparkline placeholder.
      // Full history would require storing time-series in Firebase separately.
      return StreamBuilder(
        stream: FirebaseDatabase.instance
            .ref('greenhouse/sensors')
            .onValue,
        builder: (ctx2, snap2) {
          if (!snap2.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
          final raw = snap2.data!.snapshot.value;
          if (raw == null) return const Center(child: Text('Нет данных'));
          final d = SensorData.fromMap(raw as Map);

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const SizedBox(height: 8),
                const Text('Текущие показания', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                const SizedBox(height: 20),
                _BigValue('На улице', '${d.outsideTemp.toStringAsFixed(1)}°C', Colors.orange),
                const SizedBox(height: 12),
                _BigValue('В теплице', '${d.insideTemp.toStringAsFixed(1)}°C', const Color(0xFF2E7D32)),
                const SizedBox(height: 12),
                _BigValue('Влажность', '${d.humidity.toStringAsFixed(0)}%', Colors.blue),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber, size: 20),
                      SizedBox(width: 8),
                      Expanded(child: Text(
                        'Для графика истории добавьте запись каждые 30 мин в '
                        '/greenhouse/history/{date}/{time}. ESP прошивка уже пишет в /greenhouse/logs.',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      )),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _BigValue extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _BigValue(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: color.withOpacity(0.12),
        child: Icon(Icons.sensors, color: color)),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
    ),
  );
}

class _EventLog extends StatelessWidget {
  final _ref = FirebaseDatabase.instance.ref('greenhouse/logs');

  _EventLog();

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _ref.orderByChild('ts').limitToLast(50).onValue,
    builder: (ctx, snap) {
      if (snap.connectionState == ConnectionState.waiting) {
        return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
      }
      final raw = snap.data?.snapshot.value;
      if (raw == null) return const Center(child: Text('Нет событий'));

      final map = raw as Map;
      final logs = map.entries
        .map((e) => LogEntry.fromMap(e.key, e.value as Map))
        .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: logs.length,
        itemBuilder: (_, i) {
          final log = logs[i];
          final time = log.timestamp > 0
            ? DateFormat('dd.MM HH:mm').format(DateTime.fromMillisecondsSinceEpoch(log.timestamp))
            : '—';
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: log.event.contains('open')
                  ? Colors.green.shade100 : Colors.red.shade100,
                child: Text(log.event.contains('open') ? '🔓' : '🔒',
                  style: const TextStyle(fontSize: 18)),
              ),
              title: Text(log.eventRu, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(log.reason, style: const TextStyle(fontSize: 12)),
              trailing: Text(time, style: const TextStyle(color: Colors.black45, fontSize: 12)),
            ),
          );
        },
      );
    },
  );
}
