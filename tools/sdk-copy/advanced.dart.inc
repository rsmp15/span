      expect(find.byKey(const ValueKey('advanced-status')), findsOneWidget);
      if (id == 'number-stepper') {
        await tester.tap(find.byTooltip('Increase'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('Quantity 3'), findsOneWidget);
      }
