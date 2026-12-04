import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthly_cards/shared/widgets/mc_widgets.dart';

void main() {
  testWidgets('McCustomerCard displays monogram, phone, and active badge', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: McCustomerCard(
            name: 'Ali Mohammed',
            phone: '9876543210',
            isActive: true,
          ),
        ),
      ),
    );

    expect(find.text('AM'), findsOneWidget);
    expect(find.text('Ali Mohammed'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('McPrimaryButton triggers callback and disables when loading', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: McPrimaryButton(
            label: 'Login',
            onPressed: () => tapped++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Login'));
    expect(tapped, 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: McPrimaryButton(
            label: 'Login',
            isLoading: true,
            onPressed: () => tapped++,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(McPrimaryButton));
    expect(tapped, 1);
  });

  testWidgets('McSegmentedTabs switches active tab index', (tester) async {
    var active = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return McSegmentedTabs(
                tabs: const ['Daily', 'Monthly', 'Custom'],
                selectedIndex: active,
                onChanged: (idx) => setState(() => active = idx),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    expect(active, 1);
  });

  testWidgets('McFabSummaryBar renders totals and handles add tap', (tester) async {
    var added = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: McFabSummaryBar(
            totalLabel: 'Total',
            totalValue: '2',
            balanceLabel: 'Balance',
            balanceValue: '150',
            onAddPressed: () => added = true,
          ),
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget);
    expect(find.text('150'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(added, isTrue);
  });

  testWidgets('McDropdownField ignores missing or duplicate values safely', (tester) async {
    String? selected = 'stale';
    List<String> options = ['a', 'a', 'b'];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Column(
                children: [
                  McDropdownField<String>(
                    hintText: 'Pick',
                    value: selected,
                    items: options
                        .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                        .toList(),
                    onChanged: (v) => setState(() => selected = v),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      options = ['c'];
                    }),
                    child: const Text('Swap'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Pick'), findsOneWidget);

    await tester.tap(find.byType(McDropdownField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('b').last);
    await tester.pumpAndSettle();
    expect(selected, 'b');

    await tester.tap(find.text('Swap'));
    await tester.pumpAndSettle();
    expect(find.byType(McDropdownField<String>), findsOneWidget);
  });
}
