import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfbook/data/page_sound_service.dart';
import 'package:pdfbook/ui/reader/interactive_book_page_view.dart';

void main() {
  group('BookPageTurnPhysics', () {
    test('commits forward turn strictly past 50% threshold when released gently', () {
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: true,
          progress: 0.45,
          velocityX: 0,
        ),
        isFalse,
      );
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: true,
          progress: 0.50,
          velocityX: 0,
        ),
        isFalse,
      );
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: true,
          progress: 0.51,
          velocityX: 0,
        ),
        isTrue,
      );
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: true,
          progress: 0.75,
          velocityX: 0,
        ),
        isTrue,
      );
    });

    test('commits backward turn strictly past 50% threshold when released gently', () {
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: false,
          progress: 0.40,
          velocityX: 0,
        ),
        isFalse,
      );
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: false,
          progress: 0.60,
          velocityX: 0,
        ),
        isTrue,
      );
    });

    test('respects flick and reverse-flick velocity overrides', () {
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: true,
          progress: 0.20,
          velocityX: -700,
        ),
        isTrue,
      );
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: true,
          progress: 0.65,
          velocityX: 600,
        ),
        isFalse,
      );
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: false,
          progress: 0.20,
          velocityX: 700,
        ),
        isTrue,
      );
      expect(
        BookPageTurnPhysics.shouldCommitTurn(
          forward: false,
          progress: 0.65,
          velocityX: -600,
        ),
        isFalse,
      );
    });

    test('computeDragProgress maps finger travel symmetrically', () {
      final forwardHalf = BookPageTurnPhysics.computeDragProgress(
        forward: true,
        dragStartX: 360,
        currentX: 180,
        width: 400,
      );
      expect(forwardHalf, closeTo(0.5, 0.001));

      final backHalf = BookPageTurnPhysics.computeDragProgress(
        forward: false,
        dragStartX: 40,
        currentX: 220,
        width: 400,
      );
      expect(backHalf, closeTo(0.5, 0.001));
    });
  });

  group('PageSoundService', () {
    test('invokes debug hook and ignores missing platform channel cleanly', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final played = <PageSoundKind>[];
      PageSoundService.debugOnPlay = played.add;
      addTearDown(() => PageSoundService.debugOnPlay = null);

      await PageSoundService.play(PageSoundKind.forward);
      await PageSoundService.play(PageSoundKind.back);
      await PageSoundService.play(PageSoundKind.cancel);

      expect(played, [
        PageSoundKind.forward,
        PageSoundKind.back,
        PageSoundKind.cancel,
      ]);
    });
  });

  group('InteractiveBookPageView widget', () {
    setUp(() {
      InteractiveBookPageView.debugDisableShader = true;
    });

    tearDown(() {
      InteractiveBookPageView.debugDisableShader = false;
    });

    Future<void> dragSlowly(
      WidgetTester tester, {
      required Offset start,
      required Offset totalDelta,
      int steps = 16,
    }) async {
      final gesture = await tester.startGesture(start);
      final stepDelta = totalDelta / steps.toDouble();
      for (var i = 0; i < steps; i++) {
        await gesture.moveBy(stepDelta);
        await tester.pump(const Duration(milliseconds: 24));
      }
      await tester.pump(const Duration(milliseconds: 120));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('snaps back below 50% and turns page past 50% with sound callbacks', (tester) async {
      final controller = InteractiveBookPageController(initialPage: 0);
      final changes = <int>[];
      final soundEvents = <String>[];

      tester.view.physicalSize = const Size(400, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InteractiveBookPageView(
              controller: controller,
              itemCount: 3,
              onPageChanged: changes.add,
              onTurnCommitted: (forward) => soundEvents.add(forward ? 'forward' : 'back'),
              onTurnCancelled: () => soundEvents.add('cancel'),
              itemBuilder: (_, index) => Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) {},
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onDoubleTap: () {},
                  child: ColoredBox(
                    color: Colors.white,
                    child: Center(child: Text('Sayfa ${index + 1}')),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sayfa 1'), findsOneWidget);

      // Sağdan sola %35 sürükle: geri kapanmalı ve cancel sesi tetiklenmeli.
      await dragSlowly(
        tester,
        start: const Offset(360, 350),
        totalDelta: const Offset(-126, 0),
      );
      expect(controller.page, 0);
      expect(changes, isEmpty);
      expect(soundEvents, ['cancel']);
      expect(find.text('Sayfa 1'), findsOneWidget);

      // Sağdan sola %70 sürükle: sonraki sayfaya geçmeli ve forward sesi tetiklenmeli.
      await dragSlowly(
        tester,
        start: const Offset(360, 350),
        totalDelta: const Offset(-252, 0),
      );
      expect(controller.page, 1);
      expect(changes, [1]);
      expect(soundEvents, ['cancel', 'forward']);
      expect(find.text('Sayfa 2'), findsOneWidget);

      // Soldan sağa %70 sürükle: önceki sayfaya dönmeli ve back sesi tetiklenmeli.
      await dragSlowly(
        tester,
        start: const Offset(40, 350),
        totalDelta: const Offset(252, 0),
      );
      expect(controller.page, 0);
      expect(changes, [1, 0]);
      expect(soundEvents, ['cancel', 'forward', 'back']);
      expect(find.text('Sayfa 1'), findsOneWidget);

      controller.dispose();
    });
  });
}
