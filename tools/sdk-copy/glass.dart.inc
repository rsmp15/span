      // Exercise each public callback with the pinned translucent fallback.
      final status = find.byKey(const ValueKey('glass-status'));
      expect(find.text('Translucent fallback'), findsOneWidget);
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull);
      }
      void readStatus(String expected) => expect(tester.widget<Text>(status).data, expected);

      switch (id) {
        case 'glass-button':
          await tap(find.text('Continue'));
          readStatus('Pressed');
        case 'glass-toolbar':
          await tap(find.text('Like'));
          readStatus('Liked');
        case 'glass-tab-bar':
          await tap(find.text('Explore').first);
          readStatus('Explore');
        case 'glass-navigation-bar':
          await tap(find.byIcon(Icons.more_horiz).first);
          readStatus('More');
        case 'glass-morphing-controls':
          await tap(find.byTooltip('Join glass controls'));
          readStatus('Joined');
          await tap(find.byTooltip('Separate glass controls'));
          readStatus('Separated');
        case 'glass-sheet':
          await tap(find.text('Open sheet'));
          expect(find.text('Choose appearance'), findsOneWidget);
          await tap(find.text('Dark').first);
          readStatus('Dark');
        case 'glass-search-bar':
          await tester.enterText(find.byType(EditableText).first, 'Mountains');
          await tester.pump(const Duration(milliseconds: 400));
          readStatus('Search: Mountains');
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pump();
        case 'glass-segmented-control':
          // The segmented control handles hits above its painted label.
          await tester.tapAt(tester.getCenter(find.text('Saved').first));
          await tester.pump(const Duration(milliseconds: 700));
          readStatus('Saved');
        case 'glass-slider':
          final slider = find.byType(SpanGlassSlider);
          final box = tester.getRect(slider);
          await tester.tapAt(Offset(box.right - 12, box.center.dy));
          await tester.pump(const Duration(milliseconds: 600));
          final value = tester.widget<SpanGlassSlider>(slider).value;
          expect(value, greaterThan(.35));
          readStatus('Volume ${(value * 100).round()}%');
        case 'glass-switch':
          await tap(find.byType(SpanGlassSwitch));
          readStatus('On');
          expect(tester.widget<SpanGlassSwitch>(find.byType(SpanGlassSwitch)).value, isTrue);
        case 'glass-menu':
          await tap(find.text('Actions'));
          await tap(find.text('Rename').first);
          readStatus('Rename');
        case 'glass-card':
          await tap(find.text('Save collection'));
          readStatus('Saved');
        default:
          fail('Missing Glass interaction: $id');
      }
