import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

class BudgetInputCard extends StatefulWidget {
  final int selectedBudget;
  final ValueChanged<int> onBudgetChanged;
  final VoidCallback onFindMeals;
  final String heading;

  const BudgetInputCard({
    super.key,
    required this.selectedBudget,
    required this.onBudgetChanged,
    required this.onFindMeals,
    this.heading = "What's your budget today?",
  });

  @override
  State<BudgetInputCard> createState() => _BudgetInputCardState();
}

class _BudgetInputCardState extends State<BudgetInputCard> {
  static const List<int> _presets = [75, 100, 125, 150];
  static final _wholePesos = RegExp(r'^[0-9]+$');
  static const _amountStyle = TextStyle(
    color: Colors.white,
    fontSize: 38,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );

  late final _controller = TextEditingController(
    text: widget.selectedBudget.toString(),
  );
  late int? _enteredBudget = widget.selectedBudget;

  @override
  void didUpdateWidget(covariant BudgetInputCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedBudget != widget.selectedBudget &&
        _enteredBudget != widget.selectedBudget) {
      _enteredBudget = widget.selectedBudget;
      _controller.text = widget.selectedBudget.toString();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updateBudget(int? amount) {
    setState(() => _enteredBudget = amount);
    if (amount != null) {
      widget.onBudgetChanged(amount);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryOrange,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryOrange.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.heading,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              TextInputFormatter.withFunction((oldValue, newValue) {
                final text = newValue.text;
                if (text.isEmpty ||
                    (_wholePesos.hasMatch(text) &&
                        int.tryParse(text) != null)) {
                  return newValue;
                }
                return oldValue;
              }),
            ],
            onChanged: (text) => _updateBudget(int.tryParse(text)),
            style: _amountStyle,
            cursorColor: Colors.white,
            decoration: InputDecoration(
              prefixText: '₱ ',
              prefixStyle: _amountStyle,
              hintText: 'Enter amount',
              hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 20,
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white54),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: _presets.map((amount) {
              final isSelected = amount == _enteredBudget;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: amount == _presets.last ? 0 : 8,
                  ),
                  child: GestureDetector(
                    onTap: () {
                      FocusScope.of(context).unfocus();
                      _controller.text = amount.toString();
                      _updateBudget(amount);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.38),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '₱$amount',
                        style: TextStyle(
                          color: isSelected
                              ? AppTheme.primaryOrange
                              : Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: AppTheme.buttonHeight,
            child: ElevatedButton(
              onPressed: _enteredBudget == null
                  ? null
                  : () {
                      FocusScope.of(context).unfocus();
                      widget.onFindMeals();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppTheme.textPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Find meals',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: AppTheme.primaryOrange,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
