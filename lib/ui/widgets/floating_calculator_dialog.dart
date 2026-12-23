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

  // Hi-Vis Pill inputs
  final _holeCtrl = TextEditingController(text: '8.5');
  final _dpOdCtrl = TextEditingController(text: '5.0');
  final _dpIdCtrl = TextEditingController(text: '4.276');
  final _pillVolCtrl = TextEditingController(text: '30');
  final _depthCtrl = TextEditingController(text: '8420');
  final _pumpOutCtrl = TextEditingController(text: '0.10');
  final _spmCtrl = TextEditingController(text: '75');

  @override
  void dispose() {
    _holeCtrl.dispose();
    _dpOdCtrl.dispose();
    _dpIdCtrl.dispose();
    _pillVolCtrl.dispose();
    _depthCtrl.dispose();
    _pumpOutCtrl.dispose();
    _spmCtrl.dispose();
    super.dispose();
  }

  void _press(String key) {
    setState(() {
      if (key == 'C') {
        _expr = '';
        _result = '0';
      } else if (key == '⌫') {
        if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
      } else if (key == '=') {
        _result = _evalSimple(_expr);
      } else {
        _expr += key;
      }
    });
  }

  String _evalSimple(String raw) {
    try {
      final clean = raw.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-');
      final tokens = RegExp(r'(\d+\.?\d*|[+\-*/])').allMatches(clean).map((m) => m.group(0)!).toList();
      if (tokens.isEmpty) return '0';
      // Pass 1: * and /
      final pass1 = <String>[];
      int i = 0;
      while (i < tokens.length) {
        if ((tokens[i] == '*' || tokens[i] == '/') && pass1.isNotEmpty && i + 1 < tokens.length) {
          final a = double.parse(pass1.removeLast());
          final b = double.parse(tokens[i + 1]);
          final r = tokens[i] == '*' ? a * b : (b == 0 ? double.nan : a / b);
          pass1.add(r.toString());
          i += 2;
        } else {
          pass1.add(tokens[i]);
          i++;
        }
      }
      // Pass 2: + and -
      double acc = double.parse(pass1.first);
      for (int j = 1; j + 1 < pass1.length; j += 2) {
        final b = double.parse(pass1[j + 1]);
        if (pass1[j] == '+') acc += b;
        if (pass1[j] == '-') acc -= b;
      }
      return acc.isNaN ? 'Error' : acc.toStringAsFixed(acc.truncateToDouble() == acc ? 0 : 4);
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
    const keys = ['7', '8', '9', '÷', '4', '5', '6', '×', '1', '2', '3', '−', 'C', '0', '.', '+', '⌫', '='];
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: NwdColors.bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: NwdColors.border),
          ),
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
          childAspectRatio: 1.5,
          physics: const NeverScrollableScrollPhysics(),
          children: keys.map((k) {
            final isOp = '÷×−+='.contains(k);
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: k == '=' ? NwdColors.cyan : (isOp ? NwdColors.surfaceElevated : NwdColors.bg),
                foregroundColor: k == '=' ? NwdColors.bg : NwdColors.textPrimary,
              ),
              onPressed: () => _press(k),
              child: Text(k, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            );
          }).toList(),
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
