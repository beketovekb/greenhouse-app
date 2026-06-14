class SensorData {
  final double outsideTemp;
  final double insideTemp;
  final double humidity;
  final bool roofOpen;
  final bool autoMode;
  final double openTemp;
  final double closeTemp;
  final int timestamp;

  const SensorData({
    this.outsideTemp = 0,
    this.insideTemp  = 0,
    this.humidity    = 0,
    this.roofOpen    = false,
    this.autoMode    = true,
    this.openTemp    = 25,
    this.closeTemp   = 20,
    this.timestamp   = 0,
  });

  factory SensorData.fromMap(Map<dynamic, dynamic> m) => SensorData(
    outsideTemp: _toDouble(m['outsideTemp']),
    insideTemp:  _toDouble(m['insideTemp']),
    humidity:    _toDouble(m['humidity']),
    roofOpen:    m['roofOpen'] == true,
    autoMode:    m['autoMode'] != false,
    openTemp:    _toDouble(m['openTemp'], 25),
    closeTemp:   _toDouble(m['closeTemp'], 20),
    timestamp:   (m['ts'] as int?) ?? 0,
  );

  static double _toDouble(dynamic v, [double def = 0]) {
    if (v == null) return def;
    return (v as num).toDouble();
  }
}

class DeviceStatus {
  final bool online;
  final String ip;
  final int rssi;
  final int lastSeen;

  const DeviceStatus({
    this.online  = false,
    this.ip      = '',
    this.rssi    = 0,
    this.lastSeen = 0,
  });

  factory DeviceStatus.fromMap(Map<dynamic, dynamic> m) => DeviceStatus(
    online:   m['online'] == true,
    ip:       m['ip'] as String? ?? '',
    rssi:     (m['rssi'] as int?) ?? 0,
    lastSeen: (m['ts'] as int?) ?? 0,
  );

  bool get isStale =>
    lastSeen > 0 && DateTime.now().millisecondsSinceEpoch - lastSeen > 120000;
}

class LogEntry {
  final String key;
  final String event;
  final String reason;
  final int timestamp;

  const LogEntry({
    required this.key,
    required this.event,
    required this.reason,
    required this.timestamp,
  });

  factory LogEntry.fromMap(String key, Map<dynamic, dynamic> m) => LogEntry(
    key:       key,
    event:     m['event'] as String? ?? '',
    reason:    m['reason'] as String? ?? '',
    timestamp: (m['ts'] as int?) ?? 0,
  );

  String get eventRu {
    switch (event) {
      case 'roof_opened':  return '🔓 Крыша открыта';
      case 'roof_closed':  return '🔒 Крыша закрыта';
      case 'auto_opened':  return '🌡 Авто: открыта';
      case 'auto_closed':  return '🌡 Авто: закрыта';
      case 'manual_opened': return '👆 Вручную: открыта';
      case 'manual_closed': return '👆 Вручную: закрыта';
      default:              return event;
    }
  }
}
