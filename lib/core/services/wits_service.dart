import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

enum WitsMode { off, simulator, websocket }

class WitsPacket {
  final double? bitDepthFt; // 0108
  final double? holeDepthFt; // 0110
  final double? hookLoadKlb; // 0114
  final double? wobKlb; // 0116
  final double? rpm; // 0120
  final double? sppPsi; // 0121
  final double? spm; // 0123
  final double? pitVolBbl; // 0130
  final String rawFrame;
  final DateTime timestamp;

  const WitsPacket({
    this.bitDepthFt,
    this.holeDepthFt,
    this.hookLoadKlb,
    this.wobKlb,
    this.rpm,
    this.sppPsi,
    this.spm,
    this.pitVolBbl,
    required this.rawFrame,
    required this.timestamp,
  });
}

/// Real WITS Level-0 (Record 01: 0108..0130) & WITSML JSON WebSocket Reader + Built-in Live Simulator.
class WitsService {
  WitsMode mode = WitsMode.off;
  WebSocket? _socket;
  Timer? _simTimer;
  WitsPacket? lastPacket;
  String? lastError;

  final _rng = Random();

  /// Parses either a JSON WITSML packet or standard WITS Level-0 lines (`01088425.2`, `0110...`).
  static WitsPacket parseFrame(String rawFrame) {
    final trimmed = rawFrame.trim();
    double? bitDep, holeDep, hl, wob, rpm, spp, spm, pit;

    if (trimmed.startsWith('{')) {
      try {
        final j = jsonDecode(trimmed) as Map<String, dynamic>;
        bitDep = (j['bitDepth'] ?? j['0108'] as num?)?.toDouble();
        holeDep = (j['holeDepth'] ?? j['0110'] as num?)?.toDouble();
        hl = (j['hookLoad'] ?? j['0114'] as num?)?.toDouble();
        wob = (j['wob'] ?? j['0116'] as num?)?.toDouble();
        rpm = (j['rpm'] ?? j['0120'] as num?)?.toDouble();
        spp = (j['spp'] ?? j['0121'] as num?)?.toDouble();
        spm = (j['spm'] ?? j['0123'] as num?)?.toDouble();
        pit = (j['pitVol'] ?? j['0130'] as num?)?.toDouble();
      } catch (_) {}
    } else {
      for (final line in trimmed.split(RegExp(r'\r?\n'))) {
        final l = line.trim();
        if (l.length < 5) continue;
        final code = l.substring(0, 4);
        final val = double.tryParse(l.substring(4).trim());
        if (val == null) continue;
        switch (code) {
          case '0108':
            bitDep = val;
            break;
          case '0110':
            holeDep = val;
            break;
          case '0114':
            hl = val;
            break;
          case '0116':
            wob = val;
            break;
          case '0120':
            rpm = val;
            break;
          case '0121':
            spp = val;
            break;
          case '0123':
            spm = val;
            break;
          case '0130':
            pit = val;
            break;
        }
      }
    }

    return WitsPacket(
      bitDepthFt: bitDep,
      holeDepthFt: holeDep,
      hookLoadKlb: hl,
      wobKlb: wob,
      rpm: rpm,
      sppPsi: spp,
      spm: spm,
      pitVolBbl: pit,
      rawFrame: trimmed,
      timestamp: DateTime.now(),
    );
  }

  Future<void> connectWebSocket(
    String url, {
    required void Function(WitsPacket packet) onPacket,
    required void Function(String err) onError,
  }) async {
    await stop();
    try {
      _socket = await WebSocket.connect(url).timeout(const Duration(seconds: 6));
      mode = WitsMode.websocket;
      lastError = null;
      _socket!.listen(
        (data) {
          final pkt = parseFrame(data.toString());
          lastPacket = pkt;
          onPacket(pkt);
        },
        onError: (e) {
          lastError = e.toString();
          onError(lastError!);
        },
        onDone: () {
          mode = WitsMode.off;
        },
      );
    } catch (e) {
      mode = WitsMode.off;
      lastError = e.toString();
      onError(lastError!);
    }
  }

  void startSimulator({
    required double startDepthFt,
    required double baseSpm,
    required double baseWob,
    required double basePitBbl,
    required void Function(WitsPacket packet) onPacket,
  }) {
    stop();
    mode = WitsMode.simulator;
    double depth = startDepthFt;
    _simTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      depth += 0.25 + (_rng.nextDouble() * 0.25);
      final spm = (baseSpm + (_rng.nextDouble() * 2 - 1)).clamp(30.0, 140.0);
      final wob = (baseWob + (_rng.nextDouble() * 3 - 1.5)).clamp(5.0, 45.0);
      final rpm = 58.0 + (_rng.nextDouble() * 4 - 2);
      final spp = 2150.0 + (_rng.nextDouble() * 60 - 30);
      final hl = 195.0 + (_rng.nextDouble() * 4 - 2);
      final pit = basePitBbl + (_rng.nextDouble() * 0.6 - 0.3);
      final frame = '&&\n'
          '0108${depth.toStringAsFixed(2)}\n'
          '0110${depth.toStringAsFixed(2)}\n'
          '0114${hl.toStringAsFixed(1)}\n'
          '0116${wob.toStringAsFixed(1)}\n'
          '0120${rpm.toStringAsFixed(0)}\n'
          '0121${spp.toStringAsFixed(0)}\n'
          '0123${spm.toStringAsFixed(0)}\n'
          '0130${pit.toStringAsFixed(1)}\n!!';
      final pkt = parseFrame(frame);
      lastPacket = pkt;
      onPacket(pkt);
    });
  }

  Future<void> stop() async {
    _simTimer?.cancel();
    _simTimer = null;
    await _socket?.close();
    _socket = null;
    mode = WitsMode.off;
  }
}
