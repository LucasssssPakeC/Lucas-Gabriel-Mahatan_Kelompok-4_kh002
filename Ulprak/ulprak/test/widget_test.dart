import 'package:flutter_test/flutter_test.dart';
import 'package:ulprak/lab_loan.dart';
import 'package:ulprak/main.dart';

void main() {
  test('LabLoan fromJson maps API fields and defaults', () {
    final loan = LabLoan.fromJson({
      'id': 7,
      'title': 'Router Mikrotik',
      'userId': 2,
    });

    expect(loan.id, 7);
    expect(loan.equipmentName, 'Router Mikrotik');
    expect(loan.borrowerName, 'Mahasiswa Lab 2');
    expect(loan.isReturned, false);
    expect(loan.latitude, 0.0);
    expect(loan.longitude, 0.0);
  });

  test('Borrowed and returned status calculations', () {
    const loans = [
      LabLoan(
        id: 1,
        equipmentName: 'Router',
        borrowerName: 'Budi',
        isReturned: false,
        latitude: 0,
        longitude: 0,
      ),
      LabLoan(
        id: 2,
        equipmentName: 'Projector',
        borrowerName: 'Ani',
        isReturned: true,
        latitude: 0,
        longitude: 0,
      ),
    ];

    expect(countBorrowed(loans), 1);
    expect(countReturned(loans), 1);
  });

  testWidgets('AppBar format and borrow action are present', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    expect(find.textContaining('#012'), findsOneWidget);
    expect(find.text('Masuk ke Sistem Peminjaman'), findsOneWidget);

    await tester.tap(find.text('Masuk ke Sistem Peminjaman'));
    await tester.pump();
    expect(find.byType(LoansPage), findsOneWidget);
    expect(find.text('Borrow Item'), findsOneWidget);
  });
}
