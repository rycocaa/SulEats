import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suleatsapp/widgets/budget_input.dart';

void main() {
  testWidgets('Custom and preset budgets both feed Find meals', (tester) async {
    var budget = 100;
    int? submittedBudget;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => BudgetInputCard(
              selectedBudget: budget,
              onBudgetChanged: (amount) => setState(() => budget = amount),
              onFindMeals: () => submittedBudget = budget,
            ),
          ),
        ),
      ),
    );

    final amountField = find.byType(TextField);
    final findMealsButton = find.widgetWithText(ElevatedButton, 'Find meals');

    await tester.enterText(amountField, '137');
    await tester.pump();
    await tester.tap(findMealsButton);
    expect(submittedBudget, 137);

    await tester.enterText(amountField, '75.50');
    await tester.pump();
    expect(tester.widget<TextField>(amountField).controller!.text, '137');

    await tester.enterText(amountField, '');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(findMealsButton).onPressed, isNull);

    await tester.tap(find.text('₱75'));
    await tester.pump();
    expect(tester.widget<TextField>(amountField).controller!.text, '75');
    await tester.tap(findMealsButton);
    expect(submittedBudget, 75);
  });
}
