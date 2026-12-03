import 'dart:collection';

class CastLogEntry {
  const CastLogEntry(this.time, this.level, this.message);
  final DateTime time;
  final String level, message;
  @override
  String toString() => '${time.toIso8601String()} [$level] $message';
}

class CastLog {
  CastLog({this.capacity = 300});
  final int capacity;
  final Queue<CastLogEntry> _entries = Queue();
  List<CastLogEntry> get entries => List.unmodifiable(_entries);
  void add(String level, String message) {
    final safe = message.replaceAll(
        RegExp(r'(https?://[^\s?]+)\?[^\s]+'), r'$1?[redacted]');
    _entries.add(CastLogEntry(DateTime.now(), level, safe));
    while (_entries.length > capacity) {
      _entries.removeFirst();
    }
  }

  String report(
          {String device = 'unknown',
          String protocol = 'unknown',
          List<String> steps = const []}) =>
      [
        'ZEB Cast diagnostics',
        'Device: $device',
        'Protocol: $protocol',
        'Steps: ${steps.join(' > ')}',
        'Log:',
        ..._entries.map((e) => e.toString())
      ].join('\n');
}
