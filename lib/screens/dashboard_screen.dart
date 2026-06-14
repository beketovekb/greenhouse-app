import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../models/greenhouse_state.dart';
import 'history_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _db = FirebaseDatabase.instance.ref('greenhouse');
  SensorData _sensors    = const SensorData();
  DeviceStatus _status   = const DeviceStatus();
  bool _sending          = false;

  // Локальные значения для слайдеров
  double _openTempLocal  = 25;
  double _closeTempLocal = 20;
  bool   _autoModeLocal  = true;

  @override
  void initState() {
    super.initState();
    _openTempLocal  = _sensors.openTemp;
    _closeTempLocal = _sensors.closeTemp;
  }

  Stream<SensorData> get _sensorStream => _db
    .child('sensors')
    .onValue
    .map((e) {
      final raw = e.snapshot.value;
      if (raw == null) return const SensorData();
      return SensorData.fromMap(raw as Map);
    });

  Stream<DeviceStatus> get _statusStream => _db
    .child('status')
    .onValue
    .map((e) {
      final raw = e.snapshot.value;
      if (raw == null) return const DeviceStatus();
      return DeviceStatus.fromMap(raw as Map);
    });

  Future<void> _sendCommand(String cmd) async {
    setState(() => _sending = true);
    try {
      await _db.child('control/command').set(cmd);
    } finally {
      setState(() => _sending = false);
    }
  }

  Future<void> _saveSettings() async {
    if (_openTempLocal <= _closeTempLocal) {
      _showSnack('⚠️ Температура открытия должна быть больше закрытия');
      return;
    }
    await _db.child('control').update({
      'openTemp':  _openTempLocal,
      'closeTemp': _closeTempLocal,
      'autoMode':  _autoModeLocal,
    });
    _showSnack('✅ Настройки сохранены');
  }

  void _showSnack(String msg) => ScaffoldMessenger.of(context)
    .showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF1F8E9),
    appBar: AppBar(
      backgroundColor: const Color(0xFF2E7D32),
      title: const Text('🌿 Теплица', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      actions: [
        StreamBuilder<DeviceStatus>(
          stream: _statusStream,
          builder: (_, snap) {
            final s = snap.data ?? const DeviceStatus();
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: s.online && !s.isStale ? Colors.lightGreenAccent : Colors.redAccent,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  s.online && !s.isStale ? 'Онлайн' : 'Оффлайн',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ]),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.history, color: Colors.white),
          onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const HistoryScreen())),
        ),
      ],
    ),
    body: StreamBuilder<SensorData>(
      stream: _sensorStream,
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
        }
        final data = snap.data ?? const SensorData();
        // Sync local sliders on first data
        if (_sensors.openTemp == 25 && data.openTemp != 25) {
          WidgetsBinding.instance.addPostFrameCallback((_) => setState(() {
            _openTempLocal  = data.openTemp;
            _closeTempLocal = data.closeTemp;
            _autoModeLocal  = data.autoMode;
          }));
        }
        _sensors = data;
        return _buildBody(data);
      },
    ),
  );

  Widget _buildBody(SensorData d) => SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        _buildSensorRow(d),
        const SizedBox(height: 16),
        _buildRoofCard(d),
        const SizedBox(height: 16),
        _buildSettingsCard(),
        const SizedBox(height: 8),
        _buildLastUpdate(d),
      ],
    ),
  );

  Widget _buildSensorRow(SensorData d) => Row(
    children: [
      Expanded(child: _SensorCard(
        label: 'На улице',
        value: '${d.outsideTemp.toStringAsFixed(1)}°C',
        icon: Icons.thermostat_outlined,
        color: _tempColor(d.outsideTemp),
      )),
      const SizedBox(width: 12),
      Expanded(child: _SensorCard(
        label: 'В теплице',
        value: '${d.insideTemp.toStringAsFixed(1)}°C',
        icon: Icons.home_outlined,
        color: _tempColor(d.insideTemp),
      )),
      const SizedBox(width: 12),
      Expanded(child: _SensorCard(
        label: 'Влажность',
        value: '${d.humidity.toStringAsFixed(0)}%',
        icon: Icons.water_drop_outlined,
        color: const Color(0xFF1565C0),
      )),
    ],
  );

  Color _tempColor(double t) {
    if (t < 0) return Colors.blue;
    if (t < 15) return Colors.lightBlue;
    if (t < 25) return const Color(0xFF2E7D32);
    if (t < 35) return Colors.orange;
    return Colors.red;
  }

  Widget _buildRoofCard(SensorData d) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Крыша', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: d.roofOpen ? Colors.green.shade100 : Colors.red.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  d.roofOpen ? '✅ Открыта' : '🔒 Закрыта',
                  style: TextStyle(
                    color: d.roofOpen ? Colors.green.shade800 : Colors.red.shade800,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _sending ? null : () => _sendCommand(d.roofOpen ? 'close' : 'open'),
              icon: _sending
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Icon(d.roofOpen ? Icons.close : Icons.open_in_new),
              label: Text(
                d.roofOpen ? 'Закрыть крышу' : 'Открыть крышу',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: d.roofOpen ? const Color(0xFFD32F2F) : const Color(0xFF2E7D32),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildSettingsCard() => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('⚙️ Настройки', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),

          // Авто режим
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Автоматический режим'),
            subtitle: Text(_autoModeLocal ? 'ESP сам управляет крышей' : 'Только ручное управление',
                style: const TextStyle(fontSize: 12)),
            value: _autoModeLocal,
            activeColor: const Color(0xFF2E7D32),
            onChanged: (v) => setState(() => _autoModeLocal = v),
          ),
          const Divider(),

          // Открывать при
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Открывать при:', style: TextStyle(fontSize: 14)),
            Text('${_openTempLocal.toStringAsFixed(0)}°C',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF2E7D32))),
          ]),
          Slider(
            value: _openTempLocal,
            min: -10, max: 50, divisions: 60,
            activeColor: const Color(0xFF2E7D32),
            label: '${_openTempLocal.toStringAsFixed(0)}°C',
            onChanged: (v) => setState(() => _openTempLocal = v),
          ),

          // Закрывать при
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Закрывать при:', style: TextStyle(fontSize: 14)),
            Text('${_closeTempLocal.toStringAsFixed(0)}°C',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.blueGrey)),
          ]),
          Slider(
            value: _closeTempLocal,
            min: -10, max: 50, divisions: 60,
            activeColor: Colors.blueGrey,
            label: '${_closeTempLocal.toStringAsFixed(0)}°C',
            onChanged: (v) => setState(() => _closeTempLocal = v),
          ),

          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: _saveSettings,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF388E3C),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Сохранить настройки', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildLastUpdate(SensorData d) => d.timestamp > 0
    ? Text(
      'Обновлено: ${DateFormat('dd.MM HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(d.timestamp))}',
      style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
    )
    : const SizedBox.shrink();
}

class _SensorCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _SensorCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    elevation: 1,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.black45), textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
