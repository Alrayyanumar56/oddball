import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../logic/region_format.dart';
import '../models/number_theme.dart';
import '../models/region.dart';
import 'big_button.dart';
import 'press_scale.dart';

/// Private number entry for guesses. Magnitude keys use the region's own words
/// (lakh, crore or K, M, B), so "2 crore" is two taps instead of eight zeros.
class NumberKeypad extends StatefulWidget {
  const NumberKeypad({
    super.key,
    required this.region,
    required this.unitKind,
    required this.onSubmit,
    this.submitLabel = 'Lock guess',
  });

  final Region region;
  final UnitKind unitKind;
  final ValueChanged<double> onSubmit;
  final String submitLabel;

  @override
  State<NumberKeypad> createState() => _NumberKeypadState();
}

class _NumberKeypadState extends State<NumberKeypad> {
  String _digits = '';
  double _multiplier = 1;
  bool _negative = false;
  String? _error;

  double get _value => (double.tryParse(_digits) ?? 0) * _multiplier * (_negative ? -1 : 1);

  void _tap(String key) {
    setState(() {
      _error = null;
      if (key == '⌫') {
        if (_multiplier != 1) {
          _multiplier = 1;
        } else if (_digits.isNotEmpty) {
          _digits = _digits.substring(0, _digits.length - 1);
        }
      } else if (key == '±') {
        _negative = !_negative;
      } else if (key == '.') {
        if (!_digits.contains('.')) _digits = _digits.isEmpty ? '0.' : '$_digits.';
      } else if (_digits.length < 12) {
        _digits = _digits == '0' ? key : '$_digits$key';
      }
    });
  }

  void _submit() {
    if (_digits.isEmpty) {
      setState(() => _error = 'Type a number first.');
      return;
    }
    widget.onSubmit(_value);
  }

  @override
  Widget build(BuildContext context) {
    final magnitudes = widget.unitKind == UnitKind.currency ? magnitudeKeys(widget.region) : const <Magnitude>[];
    final display = _digits.isEmpty ? (_negative ? '-' : '—') : formatValue(_value, widget.unitKind, widget.region);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(20)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(display, style: Theme.of(context).textTheme.displayMedium),
          ),
        ),
        SizedBox(
          height: 24,
          child: _error == null
              ? null
              : Center(child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600))),
        ),
        if (magnitudes.isNotEmpty) ...[
          Row(
            children: [
              for (final m in magnitudes)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _Key(
                      label: m.label,
                      highlighted: _multiplier == m.factor,
                      onTap: () => setState(() => _multiplier = _multiplier == m.factor ? 1 : m.factor),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['±', '.', '0', '⌫'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (final key in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _Key(label: key, onTap: () => _tap(key)),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 4),
        BigButton(label: widget.submitLabel, icon: Icons.lock_outline, onPressed: _submit),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, this.highlighted = false});

  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      semanticsLabel: label == '⌫' ? 'Delete' : label,
      child: AnimatedContainer(
        duration: Motion.of(context, Motion.quick),
        curve: Motion.easeOut,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: highlighted ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: highlighted ? AppColors.onPrimary : AppColors.text,
          ),
        ),
      ),
    );
  }
}
