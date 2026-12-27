      if (id == 'button') {
        await tester.tap(find.text('Small Button'));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('Pressed: 1'), findsOneWidget);
      } else if (id == 'skeleton') {
        await tester.tap(find.text('Loading'));
        await tester.pump(const Duration(milliseconds: 550));
        expect(find.text('Loaded Content'), findsOneWidget);
      }
