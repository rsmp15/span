      final status = find.byKey(const ValueKey('advanced-status'));
      expect(status, findsOneWidget);
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      void readStatus(String expected) => expect(tester.widget<Text>(status).data, expected);

      await tester.pumpAndSettle();
      switch (id) {
        case 'autocomplete':
          await tester.enterText(find.byType(TextField), 'Sea');
          await tester.pumpAndSettle();
          await tap(find.text('Seattle'));
          readStatus('Selected Seattle');
        case 'combo-box':
          await tester.enterText(find.byType(TextField).first, 'Custom');
          await tester.pumpAndSettle();
          await tap(find.byTooltip('Use typed value'));
          readStatus('Saved Custom');
        case 'morph-tabs':
          await tap(find.text('Month'));
          readStatus('Month');
        case 'number-stepper':
          await tap(find.byTooltip('Increase'));
          readStatus('Quantity 3');
          await tap(find.byTooltip('Decrease'));
          readStatus('Quantity 2');
        case 'progress-bar':
        case 'progress-circle':
          await tap(find.text('Advance progress'));
          readStatus('Progress 55%');
        case 'date-picker':
          await tap(find.byType(SpanDatePicker));
          await tap(find.text('13').last);
          await tap(find.text('OK'));
          expect(tester.widget<SpanDatePicker>(find.byType(SpanDatePicker)).value.day, 13);
        case 'flip-card':
          await tap(find.text('Tap to flip'));
          readStatus('Back');
          expect(find.text('Member since 2026'), findsOneWidget);
        case 'timeline':
          await tap(find.text('Delivered').first);
          readStatus('Delivered');
        case 'model-selector':
          await tap(find.byType(DropdownButton<String>));
          await tap(find.text('Deep').last);
          readStatus('Selected deep');
        case 'motion-parallax-carousel':
          final pages = find.byKey(const ValueKey('parallax-pages'));
          await tester.drag(pages, Offset(-tester.getSize(pages).width * .72, 0));
          await tester.pumpAndSettle();
          readStatus('Card 2');
        case 'motion-stack-carousel':
          await tester.drag(find.byKey(const ValueKey('stack-drag')), const Offset(-110, 0));
          await tester.pumpAndSettle();
          readStatus('Card 2');
        case 'motion-swipe-actions':
          await tester.drag(find.byKey(const ValueKey('swipe-actions-row')), const Offset(-130, 0));
          await tester.pumpAndSettle();
          await tap(find.text('Pin'));
          readStatus('Pinned');
        case 'motion-draggable-card':
          final width = tester.getSize(find.byType(SpanDraggableCard)).width;
          await tester.drag(find.byKey(const ValueKey('free-draggable-card')), Offset(width * .75, 0));
          await tester.pumpAndSettle();
          readStatus('Right dock');
        case 'chat-attachment':
          // The normal picker was mounted above. Exercise the caller-supplied
          // metadata interface without starting an external document provider.
          await tester.pumpWidget(app.consumer((_) => copy_chat_attachment.Example(
            pickAttachments: () async => const [SpanAttachment(id: 'test', name: 'notes.txt')],
          ), copyKey: UniqueKey()));
          await tester.pumpAndSettle();
          await tap(find.text('Add attachment'));
          expect(find.text('notes.txt'), findsOneWidget);
          readStatus('1 attached');
          tester.widget<InputChip>(find.byType(InputChip)).onDeleted!();
          await tester.pumpAndSettle();
          expect(find.text('notes.txt'), findsNothing);
          readStatus('0 attached');
        default:
          fail('Missing Advanced interaction: $id');
      }
