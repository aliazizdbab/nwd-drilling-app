import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nwd_drilling_app/core/ai/well_auditor.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';

enum AiProviderMode {
  localOffline('local_offline', 'محلي ذكي (بدون نت)', 'Local Offline AI'),
  localOllama('local_ollama', 'محلي (Ollama / LM Studio)', 'Local Ollama / LLM'),
  cloudGemini('cloud_gemini', 'سحابي (Google Gemini)', 'Cloud Gemini API'),
  cloudOpenAi('cloud_openai', 'سحابي (OpenAI / متوافق)', 'Cloud OpenAI-Compatible');

  final String key;
  final String labelAr;
  final String labelEn;
  const AiProviderMode(this.key, this.labelAr, this.labelEn);

  static AiProviderMode fromKey(String? k) =>
      AiProviderMode.values.firstWhere((e) => e.key == k, orElse: () => AiProviderMode.localOffline);
}

class AiChatMessage {
  final String role; // user | assistant | system
  final String text;
  final DateTime timestamp;
  final String? executedActionSummary;

  const AiChatMessage({
    required this.role,
    required this.text,
    required this.timestamp,
    this.executedActionSummary,
  });
}

class AiConfig {
  final AiProviderMode mode;
  final String apiKey;
  final String endpointUrl;
  final String modelName;
  final bool allowAiAppControl;

  const AiConfig({
    this.mode = AiProviderMode.localOffline,
    this.apiKey = '',
    this.endpointUrl = 'http://127.0.0.1:11434/api/chat',
    this.modelName = 'gemini-2.5-flash',
    this.allowAiAppControl = true,
  });

  AiConfig copyWith({
    AiProviderMode? mode,
    String? apiKey,
    String? endpointUrl,
    String? modelName,
    bool? allowAiAppControl,
  }) =>
      AiConfig(
        mode: mode ?? this.mode,
        apiKey: apiKey ?? this.apiKey,
        endpointUrl: endpointUrl ?? this.endpointUrl,
        modelName: modelName ?? this.modelName,
        allowAiAppControl: allowAiAppControl ?? this.allowAiAppControl,
      );

  Map<String, dynamic> toJson() => {
        'mode': mode.key,
        'apiKey': apiKey,
        'endpointUrl': endpointUrl,
        'modelName': modelName,
        'allowAiAppControl': allowAiAppControl,
      };

  factory AiConfig.fromJson(Map<String, dynamic> j) => AiConfig(
        mode: AiProviderMode.fromKey(j['mode']?.toString()),
        apiKey: (j['apiKey'] ?? '').toString(),
        endpointUrl: (j['endpointUrl'] ?? 'http://127.0.0.1:11434/api/chat').toString(),
        modelName: (j['modelName'] ?? 'gemini-2.5-flash').toString(),
        allowAiAppControl: (j['allowAiAppControl'] as bool?) ?? true,
      );
}

/// Hybrid Local (Offline + Ollama) & Cloud (Gemini / OpenAI) Drilling AI Assistant.
class AiAssistantService {
  static const _kConfigKey = 'nwd_ai_config_v1';
  AiConfig config = const AiConfig();

  Future<void> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kConfigKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        config = AiConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
  }

  Future<void> saveConfig(AiConfig next) async {
    config = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kConfigKey, jsonEncode(next.toJson()));
  }

  String _buildSystemContext(AppState app) {
    final well = app.activeWell;
    final findings = WellAuditor.audit(well);
    final summary = {
      'rig': app.activeRig.name,
      'well': well.name,
      'field': well.fieldName,
      'role': app.currentUser.role.key,
      'operation': well.currentOperation,
      'bitDepthFt': well.currentBitDepthFt,
      'holeDepthFt': well.holeDepthFt,
      'targetDepthFt': well.targetDepthFt,
      'casingShoeFt': well.casingShoeFt,
      'tvdFt': well.tvdFt,
      'holeSizeIn': well.holeSizeIn,
      'dpOdIn': well.dpOdIn,
      'dpIdIn': well.dpIdIn,
      'mudWeightPpg': well.mudWeightPpg,
      'ecdPpg': double.parse(well.ecdPpg.toStringAsFixed(2)),
      'spm': well.spm,
      'flowRateGpm': double.parse(well.flowRateGpm.toStringAsFixed(1)),
      'annularVelocityFtMin': double.parse(well.annularVelocityFtMin.toStringAsFixed(1)),
      'optimalSpm': double.parse(well.flowAdvisor.spmOptimal.toStringAsFixed(0)),
      'estSppPsi': double.parse(well.sppBreakdown.totalSppPsi.toStringAsFixed(0)),
      'bhaLengthFt': well.bhaLengthFt,
      'bhaAirWeightKlb': double.parse(well.bhaAirWeightKlb.toStringAsFixed(1)),
      'buoyedStringKlb': double.parse(well.buoyedStringWeightKlb.toStringAsFixed(1)),
      'estHookLoadKlb': double.parse(well.estimatedHookLoadKlb.toStringAsFixed(1)),
      'auditFindings': findings.map((f) => f.toJson()).toList(),
    };
    return 'You are NWD Drilling AI, an expert Oil & Gas Well Drilling Engineer (IWCF/IADC/API/IFP) embedded inside the NWD Drilling Operations Suite app.\n'
        'Reply in the same language as the user (Arabic or English). Be concise, field-accurate, and safety-first.\n'
        'Live Well Context JSON:\n${jsonEncode(summary)}\n'
        'If the user explicitly asks to change a well parameter (such as mudWeightPpg, spm, currentOperation, targetWobKlb, holeDepthFt) AND app control is allowed, include a single fenced block at the very end:\n'
        '```action\n{"action":"set_well_params","params":{"mudWeightPpg":11.5}}\n```';
  }

  Future<AiChatMessage> sendMessage(String userPrompt, AppState app) async {
    switch (config.mode) {
      case AiProviderMode.localOffline:
        return _handleLocalOffline(userPrompt, app);
      case AiProviderMode.localOllama:
        return _callOllama(userPrompt, app);
      case AiProviderMode.cloudGemini:
        return _callGemini(userPrompt, app);
      case AiProviderMode.cloudOpenAi:
        return _callOpenAiCompatible(userPrompt, app);
    }
  }

  /// 100% Offline Domain-Aware Drilling AI + Direct Command Executor.
  Future<AiChatMessage> _handleLocalOffline(String prompt, AppState app) async {
    final lower = prompt.toLowerCase();
    final well = app.activeWell;
    final isAr = app.isArabic;

    // 1. Direct control commands (if allowed)
    if (config.allowAiAppControl && app.canEditActiveWell) {
      // Apply optimal SPM
      if (lower.contains('الأمثل') || lower.contains('امثل') || lower.contains('optimal spm') || lower.contains('optimal flow')) {
        final opt = well.flowAdvisor.spmOptimal.roundToDouble();
        await app.updateActiveWell(well.copyWith(spm: opt), auditAction: 'AI_SET_OPTIMAL_SPM');
        return AiChatMessage(
          role: 'assistant',
          timestamp: DateTime.now(),
          executedActionSummary: 'SPM → ${opt.toInt()}',
          text: isAr
              ? 'تم ضبط سرعة المضخة تلقائياً على السرعة المثلى **${opt.toInt()} SPM** (تدفق ${well.flowAdvisor.qOptimalGpm.toStringAsFixed(0)} GPM) لضمان تنظيف آمن للبئر.'
              : 'Adjusted pump speed to optimal **${opt.toInt()} SPM** (${well.flowAdvisor.qOptimalGpm.toStringAsFixed(0)} GPM).',
        );
      }

      // Set Mud Weight: e.g. "وزن الطين 11.5" or "set mw 11.5"
      final mwMatch = RegExp(r'(?:وزن الطين|طين|mw|mud weight)[^\d]{0,16}(\d+(?:\.\d+)?)', caseSensitive: false).firstMatch(prompt);
      if (mwMatch != null && (lower.contains('غير') || lower.contains('ارفع') || lower.contains('اضبط') || lower.contains('خفض') || lower.contains('set') || lower.contains('change'))) {
        final val = double.tryParse(mwMatch.group(1)!);
        if (val != null && val >= 8.3 && val <= 22.0 && app.canEditActiveWellSpecs) {
          await app.updateActiveWell(well.copyWith(mudWeightPpg: val), auditAction: 'AI_SET_MW');
          return AiChatMessage(
            role: 'assistant',
            timestamp: DateTime.now(),
            executedActionSummary: 'MW → $val ppg',
            text: isAr
                ? 'تم تحديث وزن الطين إلى **$val ppg** بنجاح (الضغط الهيدروستاتيكي الجديد: ${(0.052 * val * well.tvdFt).toStringAsFixed(0)} psi).'
                : 'Updated Mud Weight to **$val ppg** (New Hydrostatic: ${(0.052 * val * well.tvdFt).toStringAsFixed(0)} psi).',
          );
        }
      }

      // Set SPM: e.g. "اضبط spm 85"
      final spmMatch = RegExp(r'(?:spm|المضخة|المضخه)[^\d]{0,16}(\d+(?:\.\d+)?)', caseSensitive: false).firstMatch(prompt);
      if (spmMatch != null && (lower.contains('غير') || lower.contains('ارفع') || lower.contains('اضبط') || lower.contains('خفض') || lower.contains('set'))) {
        final val = double.tryParse(spmMatch.group(1)!);
        if (val != null && val >= 0 && val <= 160) {
          await app.updateActiveWell(well.copyWith(spm: val), auditAction: 'AI_SET_SPM');
          return AiChatMessage(
            role: 'assistant',
            timestamp: DateTime.now(),
            executedActionSummary: 'SPM → ${val.toInt()}',
            text: isAr
                ? 'تم ضبط سرعة المضخة إلى **${val.toInt()} SPM** بنجاح.'
                : 'Updated Pump Speed to **${val.toInt()} SPM**.',
          );
        }
      }
    }

    // 2. Audit / Error Detection request
    if (lower.contains('فحص') || lower.contains('اخطاء') || lower.contains('أخطاء') || lower.contains('تحليل') || lower.contains('audit') || lower.contains('error') || lower.contains('check')) {
      final findings = WellAuditor.audit(well);
      if (findings.isEmpty) {
        return AiChatMessage(
          role: 'assistant',
          timestamp: DateTime.now(),
          text: isAr
              ? '✅ فحصت جميع مدخلات البئر **${well.name}** عبر 16 قاعدة هندسية (الأقطار، الأعماق، الهيدروليكا، الـ BHA، والسيطرة على البئر): **لا توجد أخطاء إدخال أو انحرافات خطرة حالياً.**\n\n• MW / ECD: ${well.mudWeightPpg} / ${well.ecdPpg.toStringAsFixed(2)} ppg\n• AV: ${well.annularVelocityFtMin.toStringAsFixed(0)} ft/min | Est SPP: ${well.sppBreakdown.totalSppPsi.toStringAsFixed(0)} psi'
              : '✅ Audited well **${well.name}** across 16 engineering rules: **Zero input errors or safety anomalies detected.**',
        );
      }
      final buf = StringBuffer(isAr
          ? '⚠️ تم اكتشاف **${findings.length}** ملاحظة/خطأ إدخال في البئر **${well.name}**:\n\n'
          : '⚠️ Found **${findings.length}** engineering/input issues on **${well.name}**:\n\n');
      for (final f in findings) {
        final icon = f.severity == AuditSeverity.critical ? '🔴' : '🟡';
        buf.writeln('$icon **${f.title(isAr)}**');
        buf.writeln('   ${f.details(isAr)}');
        buf.writeln('   💡 ${f.suggestion(isAr)}\n');
      }
      return AiChatMessage(role: 'assistant', timestamp: DateTime.now(), text: buf.toString());
    }

    // 3. Domain Knowledge Q&A (Drilling Engineering + App Usage)
    if (lower.contains('kill') || lower.contains('قتل') || lower.contains('kick') || lower.contains('تدفق') || lower.contains('maasp')) {
      return AiChatMessage(
        role: 'assistant',
        timestamp: DateTime.now(),
        text: isAr
            ? '🛡️ **السيطرة على البئر (Kill Sheet — IWCF):**\n• وزن طين القتل: `KMW = OMW + SIDPP / (0.052 × TVD)`\n• ضغط التدوير الابتدائي: `ICP = SCR + SIDPP`\n• ضغط التدوير النهائي: `FCP = SCR × (KMW / OMW)`\n• أقصى ضغط سطحي مسموح (MAASP): `0.052 × (LOT − MW) × Shoe TVD`\n\nللبئر الحالي (${well.name}): TVD = ${well.tvdFt.toStringAsFixed(0)} ft، وSurface→Bit = ${well.surfaceToBitStrokes.toStringAsFixed(0)} stk. افتح تبويب **الحاسبات الهندسية ← ورقة القتل** واضغط "جلب من البئر".'
            : '🛡️ **Well Control (IWCF):** KMW = OMW + SIDPP / (0.052 × TVD), ICP = SCR + SIDPP, FCP = SCR × (KMW/OMW). Active well Surface→Bit = ${well.surfaceToBitStrokes.toStringAsFixed(0)} stk.',
      );
    }

    if (lower.contains('ecd') || lower.contains('هيدروليكا') || lower.contains('av') || lower.contains('سرعة') || lower.contains('spp')) {
      return AiChatMessage(
        role: 'assistant',
        timestamp: DateTime.now(),
        text: isAr
            ? '💧 **تحليل الهيدروليكا للبئر ${well.name}:**\n• التدفق الحالي: **${well.flowRateGpm.toStringAsFixed(1)} GPM** (${well.spm.toStringAsFixed(0)} SPM)\n• السرعة الحلقية AV: **${well.annularVelocityFtMin.toStringAsFixed(1)} ft/min** (الموصى به: ${well.flowAdvisor.qOptimalGpm.toStringAsFixed(0)} GPM / ${well.flowAdvisor.spmOptimal.toStringAsFixed(0)} SPM)\n• الكثافة المكافئة ECD: **${well.ecdPpg.toStringAsFixed(2)} ppg** (طين ساكن: ${well.mudWeightPpg} ppg)\n• ضغط الضخ المتوقع SPP: **${well.sppBreakdown.totalSppPsi.toStringAsFixed(0)} psi** (منها ${well.bitPressureDropPsi.toStringAsFixed(0)} psi على الدقاق).\n\nتلميح: اكتب لي **"اضبط سرعة المضخة على الأمثل"** لتنفيذه مباشرة!'
            : '💧 **Hydraulics for ${well.name}:** Flow ${well.flowRateGpm.toStringAsFixed(1)} GPM, AV ${well.annularVelocityFtMin.toStringAsFixed(1)} ft/min, ECD ${well.ecdPpg.toStringAsFixed(2)} ppg, Est SPP ${well.sppBreakdown.totalSppPsi.toStringAsFixed(0)} psi.',
      );
    }

    if (lower.contains('stuck') || lower.contains('استعصاء') || lower.contains('free point')) {
      return AiChatMessage(
        role: 'assistant',
        timestamp: DateTime.now(),
        text: isAr
            ? '⛓️ **تشخيص الاستعصاء ونقطة التحرر (Free Point):**\n• المعادلة: `L = (Stretch_in × 2500 × SteelArea_in²) / DiffPull_klb`\n• إذا كان التدوير حراً بلا حركة ← غالباً **استعصاء تفاضلي** (اضرب لأسفل + لطخة تحرير).\n• إذا كان التدوير مسدوداً ← **Pack-Off / انهيار** (لا ترفع الضغط بقوة، اضرب عكس آخر حركة).\n• افتح تبويب **الحاسبات الهندسية ← الاستعصاء** لحساب العمق وتحديد هل الالتصاق في الغلاف أم DP أم BHA.'
            : '⛓️ **Stuck Pipe:** Free Point L = (Stretch × 2500 × Area) / Pull. Open Engineering → Stuck Pipe for automatic zone classification.',
      );
    }

    if (lower.contains('mcp') || lower.contains('api') || lower.contains('cli') || lower.contains('وكيل') || lower.contains('ايجينت')) {
      return AiChatMessage(
        role: 'assistant',
        timestamp: DateTime.now(),
        text: isAr
            ? '🔌 **التحكم عبر وكيل خارجي (REST API / CLI / MCP):**\nفعّل **خادم التحكم المدمج** في الأعلى (المنفذ الافتراضي `8765`)، ثم انسخ مفتاح الأمان (`Bearer Token`).\n• **REST API:** `GET /api/v1/state`، `POST /api/v1/audit`، `POST /api/v1/control`، `POST /api/v1/calculate`\n• **MCP HTTP:** `POST /mcp` (أو استخدم جسر `mcp/nwd_mcp_server.mjs` لـ Antigravity وClaude وCursor)\n• **CLI:** `node cli/nwd_cli.mjs audit` أو `node cli/nwd_cli.mjs set --mw 11.2`'
            : '🔌 Enable the embedded Control Server above (port 8765), copy the Bearer Token, and connect via REST `/api/v1/*`, MCP `/mcp` (or `mcp/nwd_mcp_server.mjs`), or `cli/nwd_cli.mjs`.',
      );
    }

    // Default helpful live status + capabilities guide
    return AiChatMessage(
      role: 'assistant',
      timestamp: DateTime.now(),
      text: isAr
          ? '🤖 أنا **مساعد NWD الهندسي المحلي** (يعمل بدون إنترنت). أراقب حالياً البئر **${well.name}** على **${app.activeRig.name}** (العمق ${well.currentBitDepthFt.toStringAsFixed(0)} ft، الطين ${well.mudWeightPpg} ppg، ECD ${well.ecdPpg.toStringAsFixed(2)} ppg).\n\nيمكنك أن تطلب مني مثلاً:\n• **"افحص أخطاء الإدخال في البئر"**\n• **"اشرح الهيدروليكا والـ ECD الحالية"**\n• **"اضبط سرعة المضخة على الأمثل"** أو **"ارفع وزن الطين إلى 11.4"**\n• **"كيف أحسب ورقة القتل أو الاستعصاء؟"**\n• أو اربطني بـ **Gemini / OpenAI / Ollama** من الإعدادات أعلاه لمحادثات ذكاء اصطناعي مفتوحة بالكامل!'
          : '🤖 I am **NWD Local Drilling AI** (offline). Monitoring **${well.name}** (${well.currentBitDepthFt.toStringAsFixed(0)} ft, MW ${well.mudWeightPpg} ppg). Ask me to **"audit well errors"**, **"explain current hydraulics"**, **"set optimal spm"**, or switch to Gemini / OpenAI / Ollama above!',
    );
  }

  Future<AiChatMessage> _callGemini(String prompt, AppState app) async {
    if (config.apiKey.trim().isEmpty) {
      return AiChatMessage(
        role: 'assistant',
        timestamp: DateTime.now(),
        text: app.s.t('يرجى إدخال مفتاح Google Gemini API في إعدادات الذكاء الاصطناعي أولاً.', 'Please enter your Google Gemini API key first.'),
      );
    }
    final model = config.modelName.trim().isEmpty ? 'gemini-2.5-flash' : config.modelName.trim();
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${config.apiKey.trim()}');
    final resp = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'system_instruction': {
          'parts': [{'text': _buildSystemContext(app)}]
        },
        'contents': [
          {'role': 'user', 'parts': [{'text': prompt}]}
        ],
      }),
    ).timeout(const Duration(seconds: 35));

    if (resp.statusCode != 200) {
      throw StateError('Gemini API Error (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>? ?? const [];
    final text = candidates.isNotEmpty
        ? (((candidates.first as Map)['content']['parts'] as List).first['text'] ?? '').toString()
        : 'No response';
    final exec = await _maybeExecuteFencedAction(text, app);
    return AiChatMessage(role: 'assistant', text: text, timestamp: DateTime.now(), executedActionSummary: exec);
  }

  Future<AiChatMessage> _callOpenAiCompatible(String prompt, AppState app) async {
    if (config.apiKey.trim().isEmpty) {
      return AiChatMessage(
        role: 'assistant',
        timestamp: DateTime.now(),
        text: app.s.t('يرجى إدخال مفتاح API في إعدادات الذكاء الاصطناعي أولاً.', 'Please enter your API key first.'),
      );
    }
    final url = config.endpointUrl.trim().isEmpty ? 'https://api.openai.com/v1/chat/completions' : config.endpointUrl.trim();
    final model = config.modelName.trim().isEmpty ? 'gpt-4o-mini' : config.modelName.trim();
    final resp = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${config.apiKey.trim()}',
      },
      body: jsonEncode({
        'model': model,
        'messages': [
          {'role': 'system', 'content': _buildSystemContext(app)},
          {'role': 'user', 'content': prompt},
        ],
      }),
    ).timeout(const Duration(seconds: 35));

    if (resp.statusCode != 200) {
      throw StateError('LLM API Error (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final text = (((data['choices'] as List).first as Map)['message']['content'] ?? '').toString();
    final exec = await _maybeExecuteFencedAction(text, app);
    return AiChatMessage(role: 'assistant', text: text, timestamp: DateTime.now(), executedActionSummary: exec);
  }

  Future<AiChatMessage> _callOllama(String prompt, AppState app) async {
    final url = config.endpointUrl.trim().isEmpty ? 'http://127.0.0.1:11434/api/chat' : config.endpointUrl.trim();
    final model = config.modelName.trim().isEmpty ? 'llama3.2' : config.modelName.trim();
    final resp = await http.post(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'model': model,
        'stream': false,
        'messages': [
          {'role': 'system', 'content': _buildSystemContext(app)},
          {'role': 'user', 'content': prompt},
        ],
      }),
    ).timeout(const Duration(seconds: 60));

    if (resp.statusCode != 200) {
      throw StateError('Ollama Error (${resp.statusCode}): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final text = ((data['message'] as Map?)?['content'] ?? data['response'] ?? '').toString();
    final exec = await _maybeExecuteFencedAction(text, app);
    return AiChatMessage(role: 'assistant', text: text, timestamp: DateTime.now(), executedActionSummary: exec);
  }

  /// Executes structured ```action {...} ``` blocks emitted by Cloud/Local LLMs when user enabled AI app control.
  Future<String?> _maybeExecuteFencedAction(String text, AppState app) async {
    if (!config.allowAiAppControl || !app.canEditActiveWell) return null;
    final m = RegExp(r'```action\s*([\s\S]*?)```').firstMatch(text);
    if (m == null) return null;
    try {
      final cmd = jsonDecode(m.group(1)!.trim()) as Map<String, dynamic>;
      if (cmd['action'] == 'set_well_params' && cmd['params'] is Map) {
        final p = Map<String, dynamic>.from(cmd['params'] as Map);
        final w = app.activeWell;
        final updated = w.copyWith(
          mudWeightPpg: (p['mudWeightPpg'] as num?)?.toDouble(),
          spm: (p['spm'] as num?)?.toDouble(),
          currentOperation: p['currentOperation']?.toString(),
          targetWobKlb: (p['targetWobKlb'] as num?)?.toDouble(),
          holeDepthFt: (p['holeDepthFt'] as num?)?.toDouble(),
          tvdFt: (p['tvdFt'] as num?)?.toDouble(),
        );
        await app.updateActiveWell(updated, auditAction: 'AI_LLM_ACTION');
        return 'Executed: ${p.keys.join(", ")}';
      }
    } catch (_) {}
    return null;
  }
}
