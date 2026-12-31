import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/core/utils/currency_formatter.dart';
import 'package:spendwise/core/utils/date_formatter.dart';
import 'package:spendwise/shared/models/health_status.dart';

void main() {
  group('CurrencyFormatter (exact integer paise)', () {
    test('formats Indian grouping and spec values accurately', () {
      expect(CurrencyFormatter.formatPaise(500000), '₹5,000');
      expect(CurrencyFormatter.formatPaise(285000), '₹2,850');
      expect(CurrencyFormatter.formatPaise(215000), '₹2,150');
      expect(CurrencyFormatter.formatPaise(123456750), '₹12,34,567.50');
      expect(CurrencyFormatter.formatPaise(-25000), '-₹250');
      expect(CurrencyFormatter.formatPaise(500000, includeDecimals: true), '₹5,000.00');
    });

    test('parses INR input strings without floating-point drift', () {
      expect(CurrencyFormatter.parseRupeesToPaise('₹5,000'), 500000);
      expect(CurrencyFormatter.parseRupeesToPaise('2850.50'), 285050);
      expect(CurrencyFormatter.parseRupeesToPaise('0.1'), 10);
      expect(CurrencyFormatter.parseRupeesToPaise('10.123'), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('-10'), isNull);
      expect(CurrencyFormatter.parseRupeesToPaise('-10', allowNegative: true), -1000);
    });
  });

  group('DateFormatter (DD/MM/YYYY)', () {
    test('formats and strictly parses DD/MM/YYYY dates', () {
      final date = DateTime(2026, 12, 31);
      expect(DateFormatter.formatDdMmYyyy(date), '31/12/2026');
      expect(DateFormatter.parseDdMmYyyy('31/12/2026'), date);
      expect(DateFormatter.parseDdMmYyyy('31/02/2026'), isNull);
      expect(
        DateFormatter.formatWeekRange(DateTime(2026, 12, 28), DateTime(2027, 1, 3)),
        '28/12/2026 - 03/01/2027',
      );
    });
  });

  group('Stage 1 FoundationBootstrapScreen', () {
    testWidgets('renders live healthy backend status from provider override', (tester) async {
      const sampleHealth = HealthStatus(
        status: 'ok',
        service: 'SpendWise API',
        version: '0.1.0',
        environment: 'test',
        currency: 'INR',
        timezone: 'Asia/Kolkata',
        dateFormat: 'DD/MM/YYYY',
        serverDateIst: '31/12/2026',
        serverDatetimeIst: '31/12/2026 12:35:00 IST',
        dbConnected: true,
        dbDialect: 'sqlite',
        foreignKeysEnabled: true,
        migrationRevision: '0001_initial_schema',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendHealthProvider.overrideWith((ref) async => sampleHealth),
          ],
          child: const SpendWiseApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('SpendWise'), findsOneWidget);
      expect(find.text('Connected to SQLite'), findsOneWidget);
      expect(find.text('31/12/2026'), findsOneWidget);
      expect(find.text('0001_initial_schema'), findsOneWidget);
    });
  });
}
