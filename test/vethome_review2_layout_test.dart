import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/auth/auth_session.dart';
import 'package:flutter_vethome/auth/authentication.dart';
import 'package:flutter_vethome/pages/gabriela/gabriela_area_page.dart';
import 'package:flutter_vethome/routes/app_routes.dart';
import 'package:flutter_vethome/theme/vet_colors.dart';
import 'package:flutter_vethome/widgets/chat_bubble.dart';
import 'package:flutter_vethome/widgets/selected_date_badge.dart';
import 'package:flutter_vethome/widgets/vet/vet_status_area.dart';

void main() {
  for (final role in UserRole.values) {
    testWidgets('Configurações de ${role.name} respeita os insets', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 2
        ..physicalSize = const Size(824, 1830)
        ..padding = const FakeViewPadding(top: 68, bottom: 42);
      addTearDown(tester.view.reset);

      final session = AuthSession(const DemoAuthentication())
        ..start(AuthenticatedUser(id: 'teste', role: role));
      final routes = AppRoutes(session);
      final route = role == UserRole.veterinaria
          ? '/gabriela/configuracoes'
          : '/config';
      await tester.pumpWidget(
        AuthScope(
          session: session,
          child: MaterialApp(
            initialRoute: route,
            onGenerateRoute: routes.generate,
            onGenerateInitialRoutes: routes.initialRoutes,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final status = find.descendant(
        of: find.byType(VetStatusArea),
        matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      );
      expect(
        tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(status.first)
            .value
            .statusBarColor,
        Colors.transparent,
      );
      final header = find.ancestor(
        of: find.text('Configurações').first,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color == VetColors.rose,
        ),
      );
      expect(tester.getRect(header.first).left, 0);
      expect(tester.getSize(header.first).width, 412);
      expect(tester.getTopLeft(header.first).dy, greaterThanOrEqualTo(34));
      expect(tester.takeException(), isNull);
    });
  }

  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(390, 844),
    Size(390, 500),
    Size(412, 915),
    Size(800, 900),
    Size(1280, 800),
    Size(1543, 900),
  ]) {
    testWidgets('Agenda veterinária cabe em ${size.width} × ${size.height}', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size
        ..padding = const FakeViewPadding(top: 28, bottom: 20)
        ..viewPadding = const FakeViewPadding(top: 28, bottom: 20);
      addTearDown(tester.view.reset);

      for (final scale in [1.0, 1.5, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: const VetStatusArea(child: GabrielaAreaPage(initialIndex: 2)),
          ),
        );
        await tester.pumpAndSettle();
        final calendar = find.byKey(
          const ValueKey('gabriela-calendar-surface'),
        );
        final nav = find.byKey(const ValueKey('gabriela-bottom-nav-surface'));
        final width = size.width < 600 ? size.width : 480.0;
        expect(tester.getSize(calendar).width, greaterThan(width * .9));
        expect(
          tester.getBottomRight(nav).dy,
          lessThanOrEqualTo(size.height - 20),
        );
        final surface =
            tester.widget<Container>(nav).decoration! as BoxDecoration;
        expect(surface.color, VetColors.roseOverlay50);
        expect(find.byType(SelectedDateBadge), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('Balão cresce com o texto e limita palavras longas', (
    tester,
  ) async {
    final longText = List.filled(80, 'a').join();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 220,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const ChatBubble(text: 'Oi', outgoing: true),
                  ChatBubble(text: 'Olá\n$longText', outgoing: true),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final bubbles = find.byType(ChatBubble);
    final first = tester.getSize(bubbles.first);
    final last = tester.getSize(bubbles.last);
    expect(first.width, lessThan(last.width));
    expect(first.height, lessThan(last.height));
    expect(last.width, lessThanOrEqualTo(220));
    expect(tester.widget<Text>(find.text('Oi')).style!.color, Colors.white);
    expect(tester.takeException(), isNull);
  });
}
