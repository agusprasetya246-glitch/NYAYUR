import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/loading_view.dart';
import 'package:nyayur/features/account/models/profile.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/farmer_products/providers/pickup_location_provider.dart';
import 'package:nyayur/features/farmer_products/screens/pickup_location_screen.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/test_app.dart';
import '../../account/fakes/fake_auth_repository.dart';
import '../../account/fakes/fake_profile_repository.dart';
import '../fakes/fake_location_service.dart';
import '../fakes/fake_pickup_location_repository.dart';

void main() {
  late FakeAuthRepository authRepo;
  late FakeProfileRepository profileRepo;
  late AuthProvider auth;
  late FakePickupLocationRepository locationRepo;
  late FakeLocationService locationService;
  late PickupLocationProvider provider;

  setUp(() async {
    authRepo = FakeAuthRepository(
      currentUserId: newFarmerProfile.id,
      currentUserEmail: 'petani@contoh.id',
    );
    profileRepo = FakeProfileRepository(newFarmerProfile);
    auth = AuthProvider(authRepo, profileRepo);
    await auth.refreshProfile();

    locationRepo = FakePickupLocationRepository();
    locationService = FakeLocationService(status: LocationStatus.denied);
    provider = PickupLocationProvider(locationRepo, locationService);
  });

  Widget buildSubject() => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: provider),
    ],
    child: testApp(const PickupLocationScreen()),
  );

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.pump();
    await tester.pump();
  }

  testWidgets('memuat menampilkan LoadingView hingga selesai', (tester) async {
    locationRepo.fetchGate = Completer();
    await tester.pumpWidget(buildSubject());
    await tester.pump();
    expect(find.byType(LoadingView), findsOneWidget);

    locationRepo.fetchGate!.complete();
    await tester.pump();
    expect(find.byType(LoadingView), findsNothing);
    expect(find.text('Simpan'), findsOneWidget);
  });

  testWidgets('gagal muat menampilkan ErrorView dan Coba lagi memuat ulang', (
    tester,
  ) async {
    locationRepo.fetchError = const SocketException('offline');
    await pumpScreen(tester);
    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);

    locationRepo.fetchError = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Simpan'), findsOneWidget);
    expect(locationRepo.fetchCount, 2);
  });

  testWidgets('validasi menolak pin kosong, patokan < 5, dan jam < 3', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Patokan atau alamat'),
      'abc',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jam operasional'),
      'ab',
    );
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Pasang pin lokasi pengambilan di peta'), findsOneWidget);
    expect(find.text('Patokan 5–200 karakter'), findsOneWidget);
    expect(find.text('Jam operasional 3–100 karakter'), findsOneWidget);
    expect(locationRepo.saveCount, 0);
  });

  testWidgets('ketuk peta dan geser pin memindahkan koordinat pin', (
      tester,
    ) async {
      await pumpScreen(tester);
      expect(provider.pin, isNull);

      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      map.options.onTap?.call(
        const TapPosition(Offset.zero, Offset.zero),
        const LatLng(-8.45, 115.62),
      );
      await tester.pump();
      final tappedPin = provider.pin;
      expect(tappedPin, const LatLng(-8.45, 115.62));

      final pinGesture = tester.widget<GestureDetector>(
        find.ancestor(
          of: find.byIcon(Icons.location_on),
          matching: find.byType(GestureDetector),
        ),
      );
      pinGesture.onPanDown?.call(DragDownDetails());
      pinGesture.onPanUpdate?.call(
        DragUpdateDetails(
          globalPosition: const Offset(50, 0),
          delta: const Offset(50, 0),
        ),
      );
      pinGesture.onPanEnd?.call(DragEndDetails());
      await tester.pump();
      expect(provider.pin, isNot(tappedPin));
    });

    testWidgets('tombol Lokasi saya memindahkan pin ke posisi GPS', (
      tester,
    ) async {
      await pumpScreen(tester);

      locationService.status = LocationStatus.granted;
      locationService.position = const LatLng(-8.112, 115.088);

      await tester.ensureVisible(find.text('Lokasi saya'));
      await tester.tap(find.text('Lokasi saya'));
      await tester.pump();

      expect(provider.pin, const LatLng(-8.112, 115.088));
    });

    testWidgets('draf isian bertahan saat pindah tab (unmount dan mount ulang)', (
      tester,
    ) async {
      await pumpScreen(tester);

      await tester.tap(find.byType(FlutterMap));
      await tester.pump(const Duration(milliseconds: 350));
      final chosenPin = provider.pin;

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Patokan atau alamat'),
        'Depan balai desa',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Jam operasional'),
        '07.00–17.00',
      );
      await tester.pump();

      // Simulasi pindah ke tab lain lalu kembali lagi ke S08.
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpScreen(tester);

      expect(provider.pin, chosenPin);
      expect(
        tester
            .widget<TextFormField>(
              find.widgetWithText(TextFormField, 'Patokan atau alamat'),
            )
            .controller
            ?.text,
        'Depan balai desa',
      );
      expect(
        tester
            .widget<TextFormField>(
              find.widgetWithText(TextFormField, 'Jam operasional'),
            )
            .controller
            ?.text,
        '07.00–17.00',
      );
    });

  testWidgets('simpan berhasil memanggil AuthProvider.refreshProfile()', (
    tester,
  ) async {
    await pumpScreen(tester);
    final initialProfileFetches = profileRepo.fetchCount;

    await tester.tap(find.byType(FlutterMap));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Patokan atau alamat'),
      'Depan balai desa',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jam operasional'),
      '07.00–17.00',
    );

    profileRepo.profile = Profile(
      id: newFarmerProfile.id,
      role: newFarmerProfile.role,
      fullName: newFarmerProfile.fullName,
      phone: newFarmerProfile.phone,
      pickupLandmark: 'Depan balai desa',
    );

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump();

    expect(locationRepo.saveCount, 1);
    expect(profileRepo.fetchCount, initialProfileFetches + 1);
    expect(auth.hasPickupLocation, isTrue);
    expect(find.text('Lokasi pengambilan disimpan'), findsOneWidget);
  });

  testWidgets('gagal simpan menampilkan pesan error dan draf tidak hilang', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.byType(FlutterMap));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Patokan atau alamat'),
      'Depan balai desa',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jam operasional'),
      '07.00–17.00',
    );
    locationRepo.saveError = const SocketException('offline');

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
    expect(provider.landmark, 'Depan balai desa');
    expect(provider.openingHours, '07.00–17.00');
  });

  testWidgets('PopScope menampilkan Buang perubahan hanya saat ada perubahan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider.value(value: provider),
        ],
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PickupLocationScreen(),
                  ),
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );

    // Buka tanpa perubahan, lalu kembali -> langsung keluar tanpa dialog.
    await tester.tap(find.text('Buka'));
    await tester.pump();
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(ConfirmDialog), findsNothing);
    expect(find.text('Buka'), findsOneWidget);

    // Buka lagi, ubah patokan, lalu kembali -> muncul ConfirmDialog.
    await tester.tap(find.text('Buka'));
    await tester.pump();
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Patokan atau alamat'),
      'Perubahan baru',
    );
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Buang perubahan?'), findsOneWidget);
  });

  testWidgets('tata letak aman di potret, lanskap, dan lanskap + keyboard', (
    tester,
  ) async {
    await pumpInEverySize(tester, buildSubject());
    expect(tester.takeException(), isNull);
  });
}
