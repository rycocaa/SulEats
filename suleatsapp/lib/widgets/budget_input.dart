import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BudgetInputCard extends StatelessWidget {
  final int selectedBudget;
  final ValueChanged<int> onBudgetChanged;
  final VoidCallback onFindMeals;

  const BudgetInputCard({
    super.key,
    required this.selectedBudget,
    required this.onBudgetChanged,
    required this.onFindMeals,
  });

  static const List<int> _presets = [75, 100, 125, 150];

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
            color: AppTheme.primaryOrange.withOpacity(0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "What's your budget today?",
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '₱ $selectedBudget',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: _presets.map((amount) {
              final isSelected = amount == selectedBudget;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: amount == _presets.last ? 0 : 8,
                  ),
                  child: GestureDetector(
                    onTap: () => onBudgetChanged(amount),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Colors.white
                              : Colors.white.withOpacity(0.38),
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
              onPressed: onFindMeals,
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