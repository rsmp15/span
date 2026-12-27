      expect(find.byKey(const ValueKey('glass-status')), findsOneWidget);
      if (id == 'glass-button') {
        await tester.tap(find.text('Continue'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Pressed'), findsOneWidget);
      }
