import 'package:flutter/material.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

class FloatingCalculatorDialog extends StatefulWidget {
  const FloatingCalculatorDialog({super.key});

  @override
  State<FloatingCalculatorDialog> createState() => _FloatingCalculatorDialogState();
}

class _FloatingCalculatorDialogState extends State<FloatingCalculatorDialog> {
  int _tab = 0; // 0 = Numeric Calc, 1 = Hi-Vis Pill & Sweep
  String _expr = '';
  String _result = '0';

  final _holeCtrl = TextEditingController(text: '8.5');
  final _dpOdCtrl = TextEditingController(text: '5.0');
  final _dpIdCtrl = TextEditingController(text: '4.276');
  final _pillVolCtrl = TextEditingController(text: '30');
  final _depthCtrl = TextEditingController(text: '8420');
  final _pumpOutCtrl = TextEditingController(text: '0.10');
  final _spmCtrl = TextEditingController(text: '75');

  @override
  void dispose() {
    for (final c in [_holeCtrl, _dpOdCtrl, _dpIdCtrl, _pillVolCtrl, _depthCtrl, _pumpOutCtrl, _spmCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  void _press(String key) {
    setState(() {
      if (key == 'C') {
        _expr = '';
        _result = '0';
      } else if (key == '⌫') {
        if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
      } else if (key == '±') {
        if (_expr.startsWith('-')) {
          _expr = _expr.substring(1);
        } else if (_expr.isNotEmpty) {
          _expr = '-$_expr';
        }
      } else if (key == '=') {
        _result = _evalExpr(_expr);
      } else {
        _expr += key;
      }
    });
  }

  /// Recursive descent parser supporting +, -, *, /, unary minus, and parentheses ().
  String _evalExpr(String raw) {
    try {
      final clean = raw.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-').replaceAll(' ', '');
      if (clean.isEmpty) return '0';
      final v = _ExprParser(clean).parseExpression();
      if (v.isNaN || v.isInfinite) return 'Error';
      return v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toStringAsFixed(4);
    } catch (_) {
      return 'Error';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: NwdColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 0, label: Text('حاسبة'), icon: Icon(Icons.calculate, size: 16)),
                          ButtonSegment(value: 1, label: Text('Hi-Vis Pill'), icon: Icon(Icons.science, size: 16)),
                        ],
                        selected: {_tab},
                        onSelectionChanged: (s) => setState(() => _tab = s.first),
                      ),
                    ),
                    IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                  ],
                ),
                const SizedBox(height: 12),
                if (_tab == 0) _buildNumericCalc() else _buildHiVisCalc(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNumericCalc() {
    const keys = [
      'C', '⌫', '(', ')',
      '7', '8', '9', '÷',
      '4', '5', '6', '×',
      '1', '2', '3', '−',
      '±', '0', '.', '+',
    ];
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: NwdColors.border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_expr.isEmpty ? '0' : _expr, style: const TextStyle(color: NwdColors.textSecondary, fontSize: 16)),
              const SizedBox(height: 4),
              Text(_result, style: const TextStyle(color: NwdColors.cyan, fontSize: 28, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.55,
          physics: const NeverScrollableScrollPhysics(),
          children: keys.map((k) {
            final isOp = '÷×−+()C⌫±'.contains(k);
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isOp ? NwdColors.surfaceElevated : NwdColors.bg,
                foregroundColor: NwdColors.textPrimary,
              ),
              onPressed: () => _press(k),
              child: Text(k, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: NwdColors.cyan, foregroundColor: NwdColors.bg),
            onPressed: () => _press('='),
            child: const Text('=', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildHiVisCalc() {
    final hole = double.tryParse(_holeCtrl.text) ?? 8.5;
    final dpOd = double.tryParse(_dpOdCtrl.text) ?? 5.0;
    final dpId = double.tryParse(_dpIdCtrl.text) ?? 4.276;
    final pillVol = double.tryParse(_pillVolCtrl.text) ?? 30;
    final depth = double.tryParse(_depthCtrl.text) ?? 8420;
    final pOut = double.tryParse(_pumpOutCtrl.text) ?? 0.1;
    final spm = double.tryParse(_spmCtrl.text) ?? 75;

    final dpCap = DrillingEquations.capacityBblPerFt(dpId);
    final annCap = DrillingEquations.annularCapacityBblPerFt(hole, dpOd);
    final pillLenAnn = annCap > 0 ? pillVol / annCap : 0.0;
    final strVol = depth * dpCap;
    final annVol = depth * annCap;
    final stkToBit = DrillingEquations.strokesForVolume(strVol, pOut);
    final stkToSurf = DrillingEquations.strokesForVolume(strVol + annVol, pOut);
    final minToSurf = DrillingEquations.minutesForStrokes(stkToSurf, spm);

    return Column(
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _numBox('Hole (in)', _holeCtrl),
            _numBox('DP OD (in)', _dpOdCtrl),
            _numBox('DP ID (in)', _dpIdCtrl),
            _numBox('Pill (bbl)', _pillVolCtrl),
            _numBox('Depth (ft)', _depthCtrl),
            _numBox('bbl/stk', _pumpOutCtrl),
            _numBox('SPM', _spmCtrl),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(10)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('طول اللطخة بالحلقي: ${pillLenAnn.toStringAsFixed(1)} ft', style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold)),
              Text('أشواط وصول اللطخة للدقاق: ${stkToBit.toStringAsFixed(0)} stk'),
              Text('أشواط خروج اللطخة للسطح: ${stkToSurf.toStringAsFixed(0)} stk'),
              Text('الزمن الكلي للسطح: ${minToSurf.toStringAsFixed(1)} min', style: const TextStyle(color: NwdColors.emerald)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _numBox(String label, TextEditingController ctrl) {
    return SizedBox(
      width: 115,
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}

class _ExprParser {
  final String s;
  int pos = 0;
  _ExprParser(this.s);

  double parseExpression() {
    double val = parseTerm();
    while (pos < s.length && (s[pos] == '+' || s[pos] == '-')) {
      final op = s[pos++];
      final right = parseTerm();
      val = op == '+' ? val + right : val - right;
    }
    return val;
  }

  double parseTerm() {
    double val = parseFactor();
    while (pos < s.length && (s[pos] == '*' || s[pos] == '/')) {
      final op = s[pos++];
      final right = parseFactor();
      val = op == '*' ? val * right : (right == 0 ? double.nan : val / right);
    }
    return val;
  }

  double parseFactor() {
    if (pos < s.length && s[pos] == '-') {
      pos++;
      return -parseFactor();
    }
    if (pos < s.length && s[pos] == '+') {
      pos++;
      return parseFactor();
    }
    if (pos < s.length && s[pos] == '(') {
      pos++;
      final v = parseExpression();
      if (pos < s.length && s[pos] == ')') pos++;
      return v;
    }
    final start = pos;
    while (pos < s.length && RegExp(r'[0-9.]').hasMatch(s[pos])) {
      pos++;
    }
    return double.parse(s.substring(start, pos));
  }
}
