import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/error/app_failure.dart';
import 'package:invite_me/core/router/deep_link_parser.dart';
import 'package:invite_me/core/services/qr_image_saver_service.dart';
import 'package:invite_me/core/storage/local_storage_service.dart';
import 'package:invite_me/features/guest/data/guest_repository.dart';
import 'package:invite_me/features/ops/data/ops_repository.dart';
import 'package:invite_me/features/ops/domain/ops_models.dart';
import 'package:invite_me/features/ops/presentation/widgets/checkin_hub/fast_gate_result_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _ScriptedAdapter implements HttpClientAdapter {
  _ScriptedAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Offline Snapshot Cache (OpsRepository & GuestRepository)', () {
    test(
        'OpsRepository caches seating plan online and serves offline fallback on NetworkFailure',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      var failWithNetwork = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = _ScriptedAdapter((options) async {
          if (failWithNetwork) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'No internet',
            );
          }
          return ResponseBody.fromString(
            '''
            {
              "version": 7,
              "tables": [
                {"id": "t1", "name": "Bàn G01", "capacity": 10, "side": "BRIDE", "isReserve": false, "isOpen": true}
              ],
              "guests": [
                {"id": "guest-101", "recipientName": "Gia đình Anh Minh", "phone": "0909123456"}
              ],
              "places": [
                {"id": "p1", "guestId": "guest-101", "person": {"fullName": "Anh Minh", "attendanceStatus": "ATTENDING"}, "isCheckedIn": false}
              ],
              "assignments": [
                {"tableId": "t1", "placeId": "p1", "seatNumber": 1}
              ]
            }
            ''',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });

      final repo = OpsRepository(dio, storage);

      final onlinePlan = await repo.getSeatingPlan(
        weddingId: 'w-1',
        receptionId: 'r-1',
      );
      expect(onlinePlan.isOfflineFallback, isFalse);
      expect(onlinePlan.tables.length, 1);
      expect(onlinePlan.places.length, 1);

      failWithNetwork = true;
      final offlinePlan = await repo.getSeatingPlan(
        weddingId: 'w-1',
        receptionId: 'r-1',
      );
      expect(offlinePlan.isOfflineFallback, isTrue);
      expect(offlinePlan.cachedAt, isNotNull);
      expect(offlinePlan.tables.first.name, 'Bàn G01');
      expect(offlinePlan.places.first.personName, 'Anh Minh');

      // Offline lookup by URL / ID / phone / name works on cached snapshot.
      final byUrl = offlinePlan.lookupOfflineByCode(
        'https://inviteme.vn/invite/guest-101',
      );
      expect(byUrl?.guestId, 'guest-101');
      expect(byUrl?.places.first.tableName, 'Bàn G01');
      expect(offlinePlan.lookupOfflineByCode('0909123456')?.guestId, 'guest-101');
      expect(offlinePlan.lookupOfflineByCode('unknown-code'), isNull);
    });

    test('OpsRepository does NOT serve stale cache on 403 Forbidden', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      var return403 = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = _ScriptedAdapter((options) async {
          if (return403) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.badResponse,
              response: Response<Object?>(
                requestOptions: options,
                statusCode: 403,
                data: {'message': 'Không có quyền truy cập'},
              ),
            );
          }
          return ResponseBody.fromString(
            '{"version": 1, "tables": [], "guests": [], "places": [], "assignments": []}',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });

      final repo = OpsRepository(dio, storage);
      await repo.getSeatingPlan(weddingId: 'w-1', receptionId: 'r-1');

      return403 = true;
      await expectLater(
        repo.getSeatingPlan(weddingId: 'w-1', receptionId: 'r-1'),
        throwsA(isA<AppFailure>()),
      );
    });

    test('GuestRepository caches guest seating map offline', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final storage = LocalStorageService(prefs);

      var failNetwork = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = _ScriptedAdapter((options) async {
          if (failNetwork) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionTimeout,
            );
          }
          return ResponseBody.fromString(
            '''
            {
              "published": true,
              "receptions": [
                {
                  "receptionId": "rec-1",
                  "receptionName": "Tiệc tối",
                  "published": true,
                  "seats": [
                    {"placeId": "p1", "personName": "Chị Lan", "tableId": "t1", "tableName": "Bàn G02", "seatNumber": 3, "status": "SEATED"}
                  ],
                  "tables": [
                    {"id": "t1", "name": "Bàn G02", "capacity": 10, "side": "BRIDE", "occupiedCount": 5}
                  ]
                }
              ]
            }
            ''',
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });

      final repo = GuestRepository(dio: dio, localStorage: storage);
      final onlineMap = await repo.getSeatingMap('tok-guest-1');
      expect(onlineMap.receptions.first.seats.first.tableName, 'Bàn G02');

      failNetwork = true;
      final offlineMap = await repo.getSeatingMap('tok-guest-1');
      expect(offlineMap.receptions.first.seats.first.tableName, 'Bàn G02');
      expect(offlineMap.receptions.first.seats.first.seatNumber, 3);
    });
  });

  group('Deep Link Parser (resolveDeepLinkPath)', () {
    test('maps HTTPS invitation and announcement links including query tab', () {
      expect(
        resolveDeepLinkPath(Uri.parse('https://inviteme.vn/invite/tok-123')),
        '/guest/invite/tok-123',
      );
      expect(
        resolveDeepLinkPath(
          Uri.parse('https://www.inviteme.vn/i/tok-456?tab=2'),
        ),
        '/guest/invite/tok-456?tab=2',
      );
      expect(
        resolveDeepLinkPath(Uri.parse('https://inviteme.vn/bao-hy/minh-lan')),
        '/guest/announcement/minh-lan',
      );
      expect(
        resolveDeepLinkPath(
          Uri.parse('https://inviteme.vn/announcements/cuoi-tuan'),
        ),
        '/guest/announcement/cuoi-tuan',
      );
    });

    test('maps custom inviteme:// scheme links', () {
      expect(
        resolveDeepLinkPath(Uri.parse('inviteme://invite/tok-789?tab=3')),
        '/guest/invite/tok-789?tab=3',
      );
      expect(
        resolveDeepLinkPath(Uri.parse('inviteme://bao-hy/an-binh')),
        '/guest/announcement/an-binh',
      );
      expect(
        resolveDeepLinkPath(Uri.parse('inviteme://guest')),
        '/guest',
      );
    });

    test('returns null for internal app routes to prevent redirect loops', () {
      expect(
        resolveDeepLinkPath(Uri.parse('/guest/invite/tok-123')),
        isNull,
      );
      expect(
        resolveDeepLinkPath(Uri.parse('/login')),
        isNull,
      );
      expect(
        resolveDeepLinkPath(Uri.parse('/weddings/w-1/ops')),
        isNull,
      );
    });
  });

  group('QR Image Saver & Google Maps Helpers', () {
    const channel = MethodChannel('test.inviteme.app/media_saver');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('saves PNG bytes via MethodChannel and rejects empty bytes', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'savePngToGallery');
        final args = call.arguments as Map<Object?, Object?>;
        expect(args['fileName'], 'InviteMe_VeQR_Test.png');
        return 'Pictures/InviteMe/InviteMe_VeQR_Test.png';
      });

      const saver = MethodChannelQrImageSaverService(
        channel: channel,
        supportedOverride: true,
      );

      final emptyRes = await saver.savePngToGallery(
        bytes: Uint8List(0),
        fileName: 'InviteMe_VeQR_Test.png',
      );
      expect(emptyRes.status, QrImageSaveStatus.failed);

      final okRes = await saver.savePngToGallery(
        bytes: Uint8List.fromList([137, 80, 78, 71]),
        fileName: 'InviteMe_VeQR_Test.png',
      );
      expect(okRes.status, QrImageSaveStatus.saved);
      expect(okRes.savedPath, contains('InviteMe_VeQR_Test.png'));
    });

    test('buildQrTicketFileName normalizes Vietnamese names cleanly', () {
      expect(
        buildQrTicketFileName('Anh Nguyễn Văn Ánh!'),
        'InviteMe_VeQR_anh_nguyen_van_anh.png',
      );
      expect(buildQrTicketFileName('   '), 'InviteMe_VeQR.png');
      expect(buildQrTicketFileName(null), 'InviteMe_VeQR.png');
    });

    test('buildGoogleMapsDirectionsUri handles explicit URL and venue fallback',
        () {
      expect(
        buildGoogleMapsDirectionsUri(
          mapUrl: 'https://maps.app.goo.gl/abc123',
        ).toString(),
        'https://maps.app.goo.gl/abc123',
      );

      final fallback = buildGoogleMapsDirectionsUri(
        venueName: 'Mộc Garden',
        venueAddress: '123 Lê Lợi, Q1',
      );
      expect(fallback?.host, 'www.google.com');
      expect(fallback?.path, '/maps/dir/');
      expect(
        fallback?.queryParameters['destination'],
        'Mộc Garden, 123 Lê Lợi, Q1',
      );

      expect(buildGoogleMapsDirectionsUri(), isNull);
    });
  });

  group('Fast Gate Result Sheet Widget Tests', () {
    testWidgets('shows ready banner and returns checkInAllAndContinue action',
        (tester) async {
      FastGateAction? selected;
      const lookup = OpsSeatLookupResult(
        guestId: 'g-1',
        recipientName: 'Gia đình Chị Hương',
        places: [
          OpsLookupPlace(
            placeId: 'p-1',
            position: 1,
            personName: 'Chị Hương',
            tableName: 'Bàn G03',
            seatNumber: 2,
            rsvpStatus: 'ATTENDING',
            checkedIn: false,
            eligible: true,
          ),
          OpsLookupPlace(
            placeId: 'p-2',
            position: 2,
            personName: 'Anh Nam',
            tableName: 'Bàn G03',
            seatNumber: 3,
            rsvpStatus: 'ATTENDING',
            checkedIn: false,
            eligible: true,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selected = await showFastGateResultSheet(
                    context: context,
                    lookup: lookup,
                    continuousMode: true,
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      expect(find.text('Sẵn sàng đón khách'), findsOneWidget);
      expect(find.text('Bàn G03'), findsOneWidget);

      await tester.tap(find.text('Check-in 2 khách & Quét tiếp'));
      await tester.pumpAndSettle();

      expect(selected, FastGateAction.checkInAllAndContinue);
    });

    testWidgets('shows warning banner when group is already checked in',
        (tester) async {
      FastGateAction? selected;
      const lookup = OpsSeatLookupResult(
        guestId: 'g-2',
        recipientName: 'Anh Tuấn',
        places: [
          OpsLookupPlace(
            placeId: 'p-9',
            position: 1,
            personName: 'Anh Tuấn',
            tableName: 'Bàn T01',
            seatNumber: 1,
            rsvpStatus: 'ATTENDING',
            checkedIn: true,
            eligible: true,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selected = await showFastGateResultSheet(
                    context: context,
                    lookup: lookup,
                    continuousMode: true,
                  );
                },
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();

      expect(find.text('Nhóm này đã check-in đủ trước đó'), findsOneWidget);

      await tester.tap(find.text('Quét khách kế tiếp'));
      await tester.pumpAndSettle();

      expect(selected, FastGateAction.scanNext);
    });
  });
}
