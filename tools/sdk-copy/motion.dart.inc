      if (id == 'motion-before-after') {
        final control = find.byType(SpanMotionBeforeAfter);
        final bounds = tester.getRect(control);
        await tester.tapAt(Offset(bounds.left + bounds.width * .8, bounds.center.dy));
        await tester.pump();
        expect(tester.widget<SpanMotionBeforeAfter>(control).position, closeTo(.8, .02));
      } else if (id == 'motion-number') {
        await tester.tap(find.text('Increase'));
        await tester.pump(const Duration(milliseconds: 550));
        expect(tester.widget<SpanMotionNumber>(find.byType(SpanMotionNumber)).value, 127);
      } else {
        final state = find.byKey(const ValueKey('motion-state'), skipOffstage: false);
        expect(find.text('Ready'), findsOneWidget);
        final action = find.byKey(const ValueKey('motion-action')).first;
        await tester.ensureVisible(action);
        await tester.tap(action);
        await tester.pump(const Duration(milliseconds: 550));
        expect(received, isNotNull);
        expect(received, isNot('Ready'));
        expect(tester.widget<Text>(state).data, received);
      }
