import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/ai/ai_assistant_service.dart';
import 'package:nwd_drilling_app/core/ai/well_auditor.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 14: AI Drilling Assistant (Local Offline + Ollama + Cloud Gemini/OpenAI),
/// 16-Rule Input Error Auditor, and External Agent REST API + MCP Control Server.
class AiAgentsScreen extends StatefulWidget {
  const AiAgentsScreen({super.key});

  @override
  State<AiAgentsScreen> createState() => _AiAgentsScreenState();
}

class _AiAgentsScreenState extends State<AiAgentsScreen> {
  int _sub = 0; // 0 = AI Chat, 1 = Input Auditor, 2 = API / CLI / MCP Server
  final _chatCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();
  final _endpointCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '8765');

  final List<AiChatMessage> _messages = [];
  bool _sending = false;
  String? _serverMsg;
  bool _configLoaded = false;

  @override
  void dispose() {
    _chatCtrl.dispose();
    _apiKeyCtrl.dispose();
    _endpointCtrl.dispose();
    _modelCtrl.dispose();
    _portCtrl.dispose();
    super.dispose();
  }

  void _syncConfigControllers(AiConfig cfg) {
    if (_configLoaded) return;
    _apiKeyCtrl.text = cfg.apiKey;
    _endpointCtrl.text = cfg.endpointUrl;
    _modelCtrl.text = cfg.modelName;
    _configLoaded = true;
  }

  Future<void> _sendPrompt(AppState app, [String? preset]) async {
    final text = (preset ?? _chatCtrl.text).trim();
    if (text.isEmpty || _sending) return;
    if (preset == null) _chatCtrl.clear();
    setState(() {
      _messages.add(AiChatMessage(role: 'user', text: text, timestamp: DateTime.now()));
      _sending = true;
    });
    try {
      final reply = await app.aiService.sendMessage(text, app);
      if (mounted) {
        setState(() {
          _messages.add(reply);
          _sending = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(AiChatMessage(
            role: 'assistant',
            text: '⚠️ ${e.toString()}',
            timestamp: DateTime.now(),
          ));
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    _syncConfigControllers(app.aiService.config);

    final tabs = [
      s.t('💬 دردشة المساعد الذكي', 'AI Chat'),
      s.t('🔍 فحص أخطاء الإدخال (16 قاعدة)', 'Input Auditor'),
      s.t('🔌 API / CLI / MCP للوكلاء الخارجيين', 'API / CLI / MCP'),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(tabs.length, (i) => ChoiceChip(
                label: Text(tabs[i]),
                selected: _sub == i,
                onSelected: (_) => setState(() => _sub = i),
              )),
        ),
        const SizedBox(height: 14),
        if (_sub == 0) _buildChatTab(app),
        if (_sub == 1) _buildAuditTab(app),
        if (_sub == 2) _buildAgentServerTab(app),
      ],
    );
  }

  Widget _buildChatTab(AppState app) {
    final s = app.s;
    final cfg = app.aiService.config;

    return Column(
      children: [
        SectionCard(
          title: s.t('إعداد محرك الذكاء الاصطناعي (محلي أو سحابي)', 'AI Engine Provider (Local or Cloud)'),
          icon: Icons.smart_toy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AiProviderMode.values.map((m) => ChoiceChip(
                      label: Text(app.isArabic ? m.labelAr : m.labelEn),
                      selected: cfg.mode == m,
                      onSelected: (_) async {
                        String defaultModel = cfg.modelName;
                        String defaultUrl = cfg.endpointUrl;
                        if (m == AiProviderMode.cloudGemini) defaultModel = 'gemini-2.5-flash';
                        if (m == AiProviderMode.cloudOpenAi) {
                          defaultModel = 'gpt-4o-mini';
                          defaultUrl = 'https://api.openai.com/v1/chat/completions';
                        }
                        if (m == AiProviderMode.localOllama) {
                          defaultModel = 'llama3.2';
                          defaultUrl = 'http://127.0.0.1:11434/api/chat';
                        }
                        _modelCtrl.text = defaultModel;
                        _endpointCtrl.text = defaultUrl;
                        await app.aiService.saveConfig(cfg.copyWith(mode: m, modelName: defaultModel, endpointUrl: defaultUrl));
                        setState(() {});
                      },
                    )).toList(),
              ),
              if (cfg.mode != AiProviderMode.localOffline) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (cfg.mode == AiProviderMode.cloudGemini || cfg.mode == AiProviderMode.cloudOpenAi)
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _apiKeyCtrl,
                          obscureText: true,
                          decoration: InputDecoration(labelText: s.t('مفتاح API (يحفظ محلياً فقط)', 'API Key (stored locally)'), isDense: true),
                        ),
                      ),
                    if (cfg.mode == AiProviderMode.localOllama || cfg.mode == AiProviderMode.cloudOpenAi)
                      SizedBox(
                        width: 260,
                        child: TextField(
                          controller: _endpointCtrl,
                          decoration: InputDecoration(labelText: s.t('رابط الخادم Endpoint', 'Endpoint URL'), isDense: true),
                        ),
                      ),
                    SizedBox(
                      width: 180,
                      child: TextField(
                        controller: _modelCtrl,
                        decoration: InputDecoration(labelText: s.t('اسم النموذج Model', 'Model Name'), isDense: true),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await app.aiService.saveConfig(cfg.copyWith(
                          apiKey: _apiKeyCtrl.text.trim(),
                          endpointUrl: _endpointCtrl.text.trim(),
                          modelName: _modelCtrl.text.trim(),
                        ));
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('تم حفظ إعدادات الذكاء الاصطناعي', 'AI settings saved'))));
                        }
                      },
                      icon: const Icon(Icons.save, size: 16),
                      label: Text(s.t('حفظ', 'Save')),
                    ),
                  ],
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(s.t('السماح للمساعد الذكي بتنفيذ تعديلات مباشرة على البئر (مسجّلة في Audit Log)', 'Allow AI Assistant to execute well parameter actions')),
                value: cfg.allowAiAppControl,
                onChanged: (v) async {
                  await app.aiService.saveConfig(cfg.copyWith(allowAiAppControl: v));
                  setState(() {});
                },
              ),
            ],
          ),
        ),

        // Chat Card
        SectionCard(
          title: s.t('محادثة مهندس الحفر الذكي (مرتبط حياً بالبئر ${app.activeWell.name})', 'Drilling AI Chat (Live Context: ${app.activeWell.name})'),
          icon: Icons.chat_bubble_outline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quick Prompts
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: Text(s.t('🔍 افحص أخطاء الإدخال الآن', 'Audit well errors')),
                    onPressed: () => _sendPrompt(app, s.t('افحص أخطاء الإدخال في البئر الحالي', 'Audit input errors on the current well')),
                  ),
                  ActionChip(
                    label: Text(s.t('💧 حلل الهيدروليكا والـ ECD', 'Analyze Hydraulics & ECD')),
                    onPressed: () => _sendPrompt(app, s.t('اشرح حالة الهيدروليكا والـ ECD الحالية', 'Analyze current hydraulics and ECD')),
                  ),
                  ActionChip(
                    label: Text(s.t('⚡ اضبط SPM على الأمثل', 'Apply optimal SPM')),
                    onPressed: () => _sendPrompt(app, s.t('اضبط سرعة المضخة على الأمثل', 'Set pump speed to optimal')),
                  ),
                  ActionChip(
                    label: Text(s.t('🛡️ شرح ورقة القتل Kill Sheet', 'Explain Kill Sheet')),
                    onPressed: () => _sendPrompt(app, s.t('كيف أحسب ورقة القتل Kill Sheet لهذا البئر؟', 'How do I calculate the Kill Sheet for this well?')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 310,
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: NwdColors.border)),
                child: _messages.isEmpty
                    ? Center(
                        child: Text(
                          s.t('اسألني عن هندسة الحفر أو أخطاء الإدخال أو اطلب مني تعديل معاملات البئر مباشرة!',
                              'Ask anything about drilling engineering, input errors, or ask me to adjust well parameters!'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: NwdColors.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _messages.length,
                        itemBuilder: (_, i) {
                          final m = _messages[i];
                          final isUser = m.role == 'user';
                          return Align(
                            alignment: isUser ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 5),
                              padding: const EdgeInsets.all(10),
                              constraints: const BoxConstraints(maxWidth: 560),
                              decoration: BoxDecoration(
                                color: isUser ? NwdColors.cyan.withValues(alpha: 0.18) : NwdColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: isUser ? NwdColors.cyan.withValues(alpha: 0.4) : NwdColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SelectableText(m.text, style: const TextStyle(height: 1.45)),
                                  if (m.executedActionSummary != null) ...[
                                    const SizedBox(height: 6),
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      avatar: const Icon(Icons.bolt, size: 14, color: NwdColors.emerald),
                                      label: Text(m.executedActionSummary!, style: const TextStyle(fontSize: 11, color: NwdColors.emerald)),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _chatCtrl,
                      decoration: InputDecoration(
                        hintText: s.t('اكتب سؤالك الهندسي أو أمرك هنا...', 'Type your drilling question or command...'),
                      ),
                      onSubmitted: (_) => _sendPrompt(app),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _sending ? null : () => _sendPrompt(app),
                    icon: _sending
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                    label: Text(s.t('إرسال', 'Send')),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAuditTab(AppState app) {
    final s = app.s;
    final well = app.activeWell;
    final findings = WellAuditor.audit(well);

    return SectionCard(
      title: '${s.t("فحص أخطاء الإدخال والتحليل الهندسي الآلي", "Automated Input Error & Anomaly Auditor")} (${findings.length})',
      icon: Icons.health_and_safety,
      child: findings.isEmpty
          ? Row(
              children: [
                const Icon(Icons.verified, color: NwdColors.emerald, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.t('ممتاز! جميع الـ 16 قاعدة هندسية سليمة ولا توجد أخطاء إدخال في البئر ${well.name}.',
                        'All 16 drilling engineering validation rules passed for ${well.name}.'),
                    style: const TextStyle(color: NwdColors.emerald, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            )
          : Column(
              children: findings.map((f) {
                final color = f.severity == AuditSeverity.critical
                    ? NwdColors.red
                    : (f.severity == AuditSeverity.warning ? NwdColors.amber : NwdColors.cyan);
                return Card(
                  color: NwdColors.bg,
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      f.severity == AuditSeverity.critical ? Icons.error : Icons.warning_amber,
                      color: color,
                    ),
                    title: Text('[${f.code}] ${f.title(app.isArabic)}', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                    subtitle: Text('${f.details(app.isArabic)}\n💡 ${f.suggestion(app.isArabic)}'),
                    trailing: (f.autoFixParams != null && app.canEditActiveWell)
                        ? ElevatedButton(
                            onPressed: () {
                              final p = f.autoFixParams!;
                              app.updateActiveWell(
                                well.copyWith(
                                  spm: (p['spm'] as num?)?.toDouble(),
                                  holeDepthFt: (p['holeDepthFt'] as num?)?.toDouble(),
                                  tvdFt: (p['tvdFt'] as num?)?.toDouble(),
                                  dpOdIn: (p['dpOdIn'] as num?)?.toDouble(),
                                  dpIdIn: (p['dpIdIn'] as num?)?.toDouble(),
                                  bitNozzles32: p['bitNozzles32'] is List
                                      ? (p['bitNozzles32'] as List).map((e) => (e as num).toDouble()).toList()
                                      : null,
                                ),
                                auditAction: 'AUTO_FIX_${f.code}',
                              );
                            },
                            child: Text(s.t('إصلاح تلقائي', 'Auto Fix')),
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildAgentServerTab(AppState app) {
    final s = app.s;
    final srv = app.agentServer;

    final mcpConfigSnippet = '''
{
  "mcpServers": {
    "nwd-drilling": {
      "command": "node",
      "args": ["c:/Users/Ali/Desktop/nwd_drilling_app/mcp/nwd_mcp_server.mjs"],
      "env": {
        "NWD_API_URL": "http://127.0.0.1:${srv.port}",
        "NWD_API_TOKEN": "${srv.apiToken}"
      }
    }
  }
}''';

    return Column(
      children: [
        SectionCard(
          title: s.t('خادم التحكم المدمج للوكلاء الخارجيين (REST API + MCP Server)', 'Embedded External Agent Control Server (REST API + MCP)'),
          icon: Icons.hub,
          trailing: Chip(
            avatar: Icon(Icons.circle, size: 12, color: srv.isRunning ? NwdColors.emerald : NwdColors.textSecondary),
            label: Text(srv.isRunning ? 'RUNNING :${srv.port}' : 'STOPPED'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _portCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.t('المنفذ Port', 'Port'), isDense: true),
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: srv.isRunning ? NwdColors.red : NwdColors.emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      try {
                        if (srv.isRunning) {
                          await srv.stop();
                          setState(() => _serverMsg = s.t('تم إيقاف الخادم.', 'Server stopped.'));
                        } else {
                          final p = int.tryParse(_portCtrl.text) ?? 8765;
                          await srv.start(app, listenPort: p);
                          setState(() => _serverMsg = 'REST API & MCP Server running at ${srv.baseUrl}');
                        }
                      } catch (e) {
                        setState(() => _serverMsg = e.toString());
                      }
                    },
                    icon: Icon(srv.isRunning ? Icons.stop : Icons.play_arrow),
                    label: Text(srv.isRunning ? s.t('إيقاف الخادم', 'Stop Server') : s.t('تشغيل API + MCP', 'Start API + MCP')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      srv.regenerateToken();
                      setState(() {});
                    },
                    icon: const Icon(Icons.key, size: 16),
                    label: Text(s.t('تجديد المفتاح', 'Rotate Token')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(s.t('السماح بالتحكم الكامل (تعديل البيانات) للوكلاء الخارجيين', 'Allow Full Write Control for External Agents')),
                value: srv.allowExternalControl,
                onChanged: (v) => setState(() => srv.allowExternalControl = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(s.t('فتح الاتصال على الشبكة المحلية LAN (0.0.0.0)', 'Allow LAN Connections (0.0.0.0)')),
                value: srv.bindAllInterfaces,
                onChanged: (v) => setState(() => srv.bindAllInterfaces = v),
              ),
              if (_serverMsg != null)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_serverMsg!, style: const TextStyle(color: NwdColors.cyan))),
              ListTile(
                tileColor: NwdColors.bg,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                title: const Text('Bearer API Token', style: TextStyle(fontSize: 12, color: NwdColors.textSecondary)),
                subtitle: SelectableText(srv.apiToken, style: const TextStyle(fontFamily: 'monospace', color: NwdColors.amber)),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () => Clipboard.setData(ClipboardData(text: srv.apiToken)),
                ),
              ),
              const SizedBox(height: 12),
              Text(s.t('إعداد الربط مع Antigravity / Claude Desktop / Cursor (MCP JSON):', 'MCP Client Config (Antigravity / Claude / Cursor):'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(10)),
                child: SelectableText(mcpConfigSnippet, style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: NwdColors.emerald)),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Clipboard.setData(ClipboardData(text: mcpConfigSnippet)),
                icon: const Icon(Icons.copy, size: 16),
                label: Text(s.t('نسخ إعداد MCP JSON', 'Copy MCP Config')),
              ),
              const SizedBox(height: 12),
              Text(s.t('أمثلة CLI / cURL السريعة:', 'Quick CLI / cURL Examples:'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 4),
              SelectableText(
                'node cli/nwd_cli.mjs audit\n'
                'node cli/nwd_cli.mjs state\n'
                'node cli/nwd_cli.mjs set --mw 11.4 --spm 82\n'
                'curl -H "Authorization: Bearer ${srv.apiToken}" http://127.0.0.1:${srv.port}/api/v1/state',
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: NwdColors.cyan),
              ),
            ],
          ),
        ),
        if (srv.recentRequests.isNotEmpty)
          SectionCard(
            title: s.t('آخر طلبات الوكلاء الخارجيين', 'Recent External Agent Requests'),
            icon: Icons.terminal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: srv.recentRequests.take(15).map((r) => Text(r, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))).toList(),
            ),
          ),
      ],
    );
  }
}
