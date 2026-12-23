import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:nwd_drilling_app/core/ai/well_auditor.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';

/// Embedded Local HTTP REST API + Native MCP (Model Context Protocol JSON-RPC 2.0) Server.
/// Enables external AI agents (Antigravity, Claude Desktop, Cursor, CLI, scripts) to:
/// - Inspect full well/rig telemetry (`/api/v1/state`, `nwd_get_well_state`)
/// - Detect input & engineering anomalies (`/api/v1/audit`, `nwd_audit_input_errors`)
/// - Execute drilling calculations (`/api/v1/calculate`, `nwd_run_calculation`)
/// - Control well parameters, tally, BHA, journal & depth (`/api/v1/control`, `nwd_control_well`)
class AgentControlServer {
  HttpServer? _server;
  bool get isRunning => _server != null;
  int port = 8765;
  bool bindAllInterfaces = false;
  bool allowExternalControl = true;
  String apiToken = _generateToken();
  final List<String> recentRequests = [];

  static String _generateToken() {
    final rng = Random.secure();
    return List.generate(24, (_) => rng.nextInt(16).toRadixString(16)).join();
  }

  void regenerateToken() {
    apiToken = _generateToken();
  }

  String get baseUrl => 'http://${bindAllInterfaces ? "0.0.0.0" : "127.0.0.1"}:$port';

  Future<void> start(AppState app, {int? listenPort, bool? lanAccess}) async {
    await stop();
    if (listenPort != null) port = listenPort;
    if (lanAccess != null) bindAllInterfaces = lanAccess;
    final addr = bindAllInterfaces ? InternetAddress.anyIPv4 : InternetAddress.loopbackIPv4;
    _server = await HttpServer.bind(addr, port);
    _server!.listen((req) => _handleRequest(req, app));
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  void _logReq(String entry) {
    recentRequests.insert(0, '${DateTime.now().toIso8601String().substring(11, 19)} $entry');
    if (recentRequests.length > 40) recentRequests.removeLast();
  }

  Future<void> _handleRequest(HttpRequest req, AppState app) async {
    req.response.headers
      ..set('Content-Type', 'application/json; charset=utf-8')
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Headers', 'Authorization, Content-Type')
      ..set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');

    if (req.method == 'OPTIONS') {
      req.response.statusCode = 204;
      await req.response.close();
      return;
    }

    final path = req.uri.path;
    _logReq('${req.method} $path');

    // Public health check (no sensitive data)
    if (req.method == 'GET' && path == '/api/v1/health') {
      _sendJson(req, 200, {
        'ok': true,
        'app': 'NWD Drilling Operations Suite',
        'version': '2.1.0',
        'mcpEndpoint': '/mcp',
        'controlEnabled': allowExternalControl,
      });
      return;
    }

    // Verify Bearer Token for all other endpoints
    final authHeader = req.headers.value('authorization') ?? '';
    final tokenQuery = req.uri.queryParameters['token'] ?? '';
    final validAuth = authHeader == 'Bearer $apiToken' || tokenQuery == apiToken;
    if (!validAuth) {
      _sendJson(req, 401, {'error': 'Unauthorized: provide Authorization: Bearer <token>'});
      return;
    }

    try {
      if (req.method == 'GET' && path == '/api/v1/state') {
        _sendJson(req, 200, _buildStatePayload(app));
        return;
      }
      if (req.method == 'GET' && path == '/api/v1/rigs') {
        _sendJson(req, 200, _buildRigsPayload(app));
        return;
      }
      if (req.method == 'POST' && path == '/api/v1/audit') {
        final findings = WellAuditor.audit(app.activeWell);
        _sendJson(req, 200, {
          'well': app.activeWell.name,
          'issueCount': findings.length,
          'findings': findings.map((f) => f.toJson()).toList(),
        });
        return;
      }
      if (req.method == 'POST' && path == '/api/v1/calculate') {
        final body = await _readJsonBody(req);
        _sendJson(req, 200, _runCalculation(body));
        return;
      }
      if (req.method == 'POST' && path == '/api/v1/control') {
        final body = await _readJsonBody(req);
        final res = await _executeControlAction(app, body);
        _sendJson(req, res['ok'] == true ? 200 : 403, res);
        return;
      }
      if (req.method == 'POST' && path == '/mcp') {
        final body = await _readJsonBody(req);
        final rpcResp = await _handleMcpRpc(app, body);
        _sendJson(req, 200, rpcResp);
        return;
      }

      _sendJson(req, 404, {'error': 'Unknown endpoint: $path'});
    } catch (e) {
      _sendJson(req, 400, {'error': e.toString()});
    }
  }

  Map<String, dynamic> _buildStatePayload(AppState app) {
    final w = app.activeWell;
    return {
      'user': {'email': app.currentUser.email, 'role': app.currentUser.role.key},
      'rig': app.activeRig.toJson(),
      'well': w.toJson(),
      'computed': {
        'bhaLengthFt': w.bhaLengthFt,
        'bhaAirWeightKlb': w.bhaAirWeightKlb,
        'buoyancyFactor': w.buoyancyFactor,
        'buoyedStringWeightKlb': w.buoyedStringWeightKlb,
        'estimatedHookLoadKlb': w.estimatedHookLoadKlb,
        'pumpOutputBblPerStk': w.pumpOutputBblPerStk,
        'flowRateGpm': w.flowRateGpm,
        'annularVelocityFtMin': w.annularVelocityFtMin,
        'tfaSqIn': w.tfaSqIn,
        'bitPressureDropPsi': w.bitPressureDropPsi,
        'totalSppPsi': w.sppBreakdown.totalSppPsi,
        'ecdPpg': w.ecdPpg,
        'hydrostaticPressurePsi': w.hydrostaticPressurePsi,
        'surfaceToBitStrokes': w.surfaceToBitStrokes,
        'bottomsUpStrokes': w.bottomsUpStrokes,
        'totalCircStrokes': w.totalCircStrokes,
        'optimalSpm': w.flowAdvisor.spmOptimal,
      },
    };
  }

  Map<String, dynamic> _buildRigsPayload(AppState app) => {
        'activeRigId': app.activeRig.id,
        'activeWellId': app.activeWell.id,
        'rigs': app.visibleRigs.map((r) => r.toJson()).toList(),
        'wells': app.allVisibleWells
            .map((w) => {
                  'id': w.id,
                  'rigId': w.rigId,
                  'name': w.name,
                  'fieldName': w.fieldName,
                  'operation': w.currentOperation,
                  'bitDepthFt': w.currentBitDepthFt,
                  'mudWeightPpg': w.mudWeightPpg,
                  'isApprovedLocked': w.isApprovedLocked,
                })
            .toList(),
      };

  Map<String, dynamic> _runCalculation(Map<String, dynamic> body) {
    final type = (body['type'] ?? '').toString();
    final p = body['params'] is Map ? Map<String, dynamic>.from(body['params'] as Map) : body;
    double d(String k, double fb) => (p[k] as num?)?.toDouble() ?? fb;

    switch (type) {
      case 'kill_sheet':
        final r = DrillingEquations.calculateKillSheet(
          omwPpg: d('omwPpg', 10.8),
          lotEmwPpg: d('lotEmwPpg', 14.5),
          tvdFt: d('tvdFt', 8350),
          shoeTvdFt: d('shoeTvdFt', 5200),
          sidppPsi: d('sidppPsi', 450),
          sicpPsi: d('sicpPsi', 620),
          pitGainBbl: d('pitGainBbl', 18),
          scrPressurePsi: d('scrPressurePsi', 580),
          surfaceToBitStrokes: d('surfaceToBitStrokes', 1450),
        );
        return {
          'killMudWeightPpg': r.killMudWeightPpg,
          'icpPsi': r.icpPsi,
          'fcpPsi': r.fcpPsi,
          'maaspInitialPsi': r.maaspInitialPsi,
          'maaspFinalPsi': r.maaspFinalPsi,
          'formationPressurePsi': r.formationPressurePsi,
          'influxType': r.influxType,
          'influxGradientPsiPerFt': r.influxGradientPsiPerFt,
        };
      case 'free_point':
        return {
          'freePointDepthFt': DrillingEquations.freePointDepthFt(
            stretchIn: d('stretchIn', 12),
            differentialPullKlb: d('differentialPullKlb', 50),
            pipeOdIn: d('pipeOdIn', 5.0),
            pipeIdIn: d('pipeIdIn', 4.276),
          ),
        };
      case 'slug':
        final s = DrillingEquations.calculateSlug(
          mudWeightPpg: d('mudWeightPpg', 10.8),
          slugWeightPpg: d('slugWeightPpg', 13.5),
          dryPipeLengthFt: d('dryPipeLengthFt', 186),
          pipeCapacityBblPerFt: d('pipeCapacityBblPerFt', 0.01776),
        );
        return {'slugLengthFt': s.slugLengthFt, 'slugVolumeBbl': s.slugVolumeBbl, 'pitGainBbl': s.pitGainBbl};
      case 'mud_weight_up':
        return {
          'sacksPer100Bbl': DrillingEquations.weightingSacksPer100Bbl(
            initialMwPpg: d('initialMwPpg', 10.8),
            targetMwPpg: d('targetMwPpg', 12.0),
            agentSg: d('agentSg', 4.2),
            sackWeightLb: d('sackWeightLb', 100),
          ),
        };
      case 'dilution':
        return {
          'baseFluidBbl': DrillingEquations.dilutionVolumeBbl(
            initialVolBbl: d('initialVolBbl', 500),
            initialMwPpg: d('initialMwPpg', 12.0),
            targetMwPpg: d('targetMwPpg', 11.0),
            baseFluidMwPpg: d('baseFluidMwPpg', 8.33),
          ),
        };
      default:
        throw ArgumentError('Unsupported calculation type "$type". Use: kill_sheet, free_point, slug, mud_weight_up, dilution.');
    }
  }

  Future<Map<String, dynamic>> _executeControlAction(AppState app, Map<String, dynamic> body) async {
    if (!allowExternalControl) {
      return {'ok': false, 'error': 'External agent control is disabled by user in NWD AI settings.'};
    }
    if (!app.canEditActiveWell) {
      return {'ok': false, 'error': 'Active well is Approved & Locked for current user role.'};
    }

    final action = (body['action'] ?? '').toString();
    final p = body['params'] is Map ? Map<String, dynamic>.from(body['params'] as Map) : body;
    final w = app.activeWell;

    switch (action) {
      case 'set_well_params':
        final updated = w.copyWith(
          currentOperation: p['currentOperation']?.toString(),
          mudWeightPpg: (p['mudWeightPpg'] as num?)?.toDouble(),
          spm: (p['spm'] as num?)?.toDouble(),
          pvCp: (p['pvCp'] as num?)?.toDouble(),
          ypLbf100: (p['ypLbf100'] as num?)?.toDouble(),
          holeDepthFt: (p['holeDepthFt'] as num?)?.toDouble(),
          currentBitDepthFt: (p['currentBitDepthFt'] as num?)?.toDouble(),
          tvdFt: (p['tvdFt'] as num?)?.toDouble(),
          casingShoeFt: (p['casingShoeFt'] as num?)?.toDouble(),
          holeSizeIn: (p['holeSizeIn'] as num?)?.toDouble(),
          dpOdIn: (p['dpOdIn'] as num?)?.toDouble(),
          dpIdIn: (p['dpIdIn'] as num?)?.toDouble(),
          washoutPct: (p['washoutPct'] as num?)?.toDouble(),
          targetWobKlb: (p['targetWobKlb'] as num?)?.toDouble(),
          bitNozzles32: p['bitNozzles32'] is List
              ? (p['bitNozzles32'] as List).map((e) => (e as num).toDouble()).toList()
              : null,
        );
        await app.updateActiveWell(updated, auditAction: 'AGENT_SET_WELL_PARAMS');
        return {'ok': true, 'well': updated.name, 'updatedKeys': p.keys.toList()};

      case 'apply_optimal_spm':
        final opt = w.flowAdvisor.spmOptimal.roundToDouble();
        await app.updateActiveWell(w.copyWith(spm: opt), auditAction: 'AGENT_APPLY_OPTIMAL_SPM');
        return {'ok': true, 'spm': opt, 'gpm': w.flowAdvisor.qOptimalGpm};

      case 'move_depth':
        final deltaFt = (p['deltaFt'] as num?)?.toDouble() ?? 0.0;
        final deltaStands = (p['deltaStands'] as num?)?.toInt() ?? 0;
        await app.drillerMoveDepth(deltaFt, deltaStands, 'AGENT_MOVE');
        return {'ok': true, 'bitDepthFt': app.activeWell.currentBitDepthFt};

      case 'add_tally_joint':
        final len = (p['lengthFt'] as num?)?.toDouble() ?? 31.2;
        final list = List<TallyJoint>.from(w.tally)
          ..add(TallyJoint(
            id: 'ag_${DateTime.now().millisecondsSinceEpoch}',
            standNo: (w.tally.length ~/ 3) + 1,
            jointNo: w.tally.length + 1,
            pipeName: (p['pipeName'] ?? '5" DP 19.50#').toString(),
            odIn: (p['odIn'] as num?)?.toDouble() ?? w.dpOdIn,
            idIn: (p['idIn'] as num?)?.toDouble() ?? w.dpIdIn,
            weightLbFt: (p['weightLbFt'] as num?)?.toDouble() ?? w.dpWeightLbFt,
            lengthFt: len,
            notes: (p['notes'] ?? 'Added by AI Agent').toString(),
          ));
        await app.updateActiveWell(w.copyWith(tally: list), auditAction: 'AGENT_ADD_TALLY');
        return {'ok': true, 'totalJoints': list.length};

      case 'add_bha_component':
        final list = List<BhaComponent>.from(w.bha)
          ..add(BhaComponent(
            id: 'agb_${DateTime.now().millisecondsSinceEpoch}',
            name: (p['name'] ?? 'Custom Tool').toString(),
            category: (p['category'] ?? 'DC').toString(),
            qty: (p['qty'] as num?)?.toInt() ?? 1,
            odIn: (p['odIn'] as num?)?.toDouble() ?? 6.5,
            idIn: (p['idIn'] as num?)?.toDouble() ?? 2.813,
            weightLbFt: (p['weightLbFt'] as num?)?.toDouble() ?? 91.6,
            lengthFt: (p['lengthFt'] as num?)?.toDouble() ?? 30.5,
          ));
        await app.updateActiveWell(w.copyWith(bha: list), auditAction: 'AGENT_ADD_BHA');
        return {'ok': true, 'bhaCount': list.length};

      case 'add_journal_entry':
        final list = List<JournalEntry>.from(w.journal)
          ..insert(
            0,
            JournalEntry(
              id: 'agj_${DateTime.now().millisecondsSinceEpoch}',
              timestamp: DateTime.now(),
              shift: (p['shift'] ?? 'Day').toString(),
              authorName: 'External AI Agent',
              authorRole: app.currentUser.role.key,
              category: (p['category'] ?? 'Handover').toString(),
              depthFt: w.currentBitDepthFt,
              summary: (p['summary'] ?? '').toString(),
            ),
          );
        await app.updateActiveWell(w.copyWith(journal: list), auditAction: 'AGENT_ADD_JOURNAL');
        return {'ok': true, 'journalCount': list.length};

      case 'select_rig_well':
        if (p['rigId'] != null) app.selectRig(p['rigId'].toString());
        if (p['wellId'] != null) app.selectWell(p['wellId'].toString());
        return {'ok': true, 'activeRig': app.activeRig.name, 'activeWell': app.activeWell.name};

      default:
        return {'ok': false, 'error': 'Unknown control action: $action'};
    }
  }

  /// Native Model Context Protocol (MCP JSON-RPC 2.0) Handler at POST /mcp.
  Future<Map<String, dynamic>> _handleMcpRpc(AppState app, Map<String, dynamic> rpc) async {
    final id = rpc['id'];
    final method = (rpc['method'] ?? '').toString();
    final params = rpc['params'] is Map ? Map<String, dynamic>.from(rpc['params'] as Map) : const <String, dynamic>{};

    if (method == 'initialize') {
      return {
        'jsonrpc': '2.0',
        'id': id,
        'result': {
          'protocolVersion': '2024-11-05',
          'capabilities': {'tools': {}},
          'serverInfo': {'name': 'nwd-drilling-suite', 'version': '2.1.0'},
        },
      };
    }

    if (method == 'tools/list') {
      return {
        'jsonrpc': '2.0',
        'id': id,
        'result': {
          'tools': [
            {
              'name': 'nwd_get_well_state',
              'description': 'Returns full live telemetry, well specs, hydraulics, SPP, ECD, BHA, tally, and survey of the active well.',
              'inputSchema': {'type': 'object', 'properties': {}},
            },
            {
              'name': 'nwd_list_rigs_wells',
              'description': 'Lists all rigs and wells visible to the active user.',
              'inputSchema': {'type': 'object', 'properties': {}},
            },
            {
              'name': 'nwd_audit_input_errors',
              'description': 'Runs the 16-rule Drilling Engineering Input Validator & Anomaly Scanner on the active well.',
              'inputSchema': {'type': 'object', 'properties': {}},
            },
            {
              'name': 'nwd_run_calculation',
              'description': 'Runs a verified API/IADC calculation (kill_sheet, free_point, slug, mud_weight_up, dilution).',
              'inputSchema': {
                'type': 'object',
                'properties': {
                  'type': {'type': 'string'},
                  'params': {'type': 'object'},
                },
                'required': ['type'],
              },
            },
            {
              'name': 'nwd_control_well',
              'description': 'Controls the active well (set_well_params, apply_optimal_spm, move_depth, add_tally_joint, add_bha_component, add_journal_entry, select_rig_well).',
              'inputSchema': {
                'type': 'object',
                'properties': {
                  'action': {'type': 'string'},
                  'params': {'type': 'object'},
                },
                'required': ['action'],
              },
            },
          ],
        },
      };
    }

    if (method == 'tools/call') {
      final toolName = (params['name'] ?? '').toString();
      final args = params['arguments'] is Map
          ? Map<String, dynamic>.from(params['arguments'] as Map)
          : <String, dynamic>{};

      dynamic toolResult;
      switch (toolName) {
        case 'nwd_get_well_state':
          toolResult = _buildStatePayload(app);
          break;
        case 'nwd_list_rigs_wells':
          toolResult = _buildRigsPayload(app);
          break;
        case 'nwd_audit_input_errors':
          toolResult = {
            'well': app.activeWell.name,
            'findings': WellAuditor.audit(app.activeWell).map((f) => f.toJson()).toList(),
          };
          break;
        case 'nwd_run_calculation':
          toolResult = _runCalculation(args);
          break;
        case 'nwd_control_well':
          toolResult = await _executeControlAction(app, args);
          break;
        default:
          return {
            'jsonrpc': '2.0',
            'id': id,
            'error': {'code': -32601, 'message': 'Unknown tool: $toolName'},
          };
      }

      return {
        'jsonrpc': '2.0',
        'id': id,
        'result': {
          'content': [
            {'type': 'text', 'text': const JsonEncoder.withIndent('  ').convert(toolResult)}
          ],
        },
      };
    }

    return {'jsonrpc': '2.0', 'id': id, 'result': {}};
  }

  Future<Map<String, dynamic>> _readJsonBody(HttpRequest req) async {
    final raw = await utf8.decoder.bind(req).join();
    if (raw.trim().isEmpty) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  void _sendJson(HttpRequest req, int status, Map<String, dynamic> payload) {
    req.response.statusCode = status;
    req.response.write(jsonEncode(payload));
    req.response.close();
  }
}
