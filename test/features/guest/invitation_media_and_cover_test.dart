import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:invite_me/core/config/app_flavor.dart';
import 'package:invite_me/core/config/env_config.dart';
import 'package:invite_me/core/services/image_picker_service.dart';
import 'package:invite_me/core/theme/app_theme.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/guest/presentation/widgets/studio_invitation_viewer.dart';
import 'package:invite_me/features/weddings/domain/wedding_models.dart';
import 'package:invite_me/features/weddings/presentation/providers/wedding_providers.dart';
import 'package:invite_me/features/weddings/presentation/screens/wedding_list_screen.dart';
import 'package:invite_me/shared/ui/wedding_cover_frame.dart';

/// Valid 1x1 transparent PNG in base64 for deterministic offline widget tests.
const _kOnePixelPngBase64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aN1sAAAAASUVORK5CYII=';
const _kOnePixelPngDataUri = 'data:image/png;base64,$_kOnePixelPngBase64';

final class _FakeImagePickerService implements ImagePickerService {
  _FakeImagePickerService(this._nextResult);

  final ImagePickResult _nextResult;
  int pickCalls = 0;

  @override
  Future<bool> isSupported() async =>
      _nextResult.status != ImagePickStatus.unsupported;

  @override
  Future<ImagePickResult> pickImage() async {
    pickCalls++;
    return _nextResult;
  }
}

void main() {
  group('EnvConfig.apiOrigin', () {
    test('strips /api suffix and preserves scheme/host/port', () {
      const prodCfg = EnvConfig(
        flavor: AppFlavor.prod,
        apiBaseUrl:
            'http://inviteme-backend-env.eba-pe4pe2ww.ap-southeast-2.elasticbeanstalk.com/api',
        webBaseUrl: 'https://inviteme.vn',
        connectTimeout: Duration(seconds: 15),
        receiveTimeout: Duration(seconds: 15),
        enableNetworkLogs: false,
      );
      expect(
        prodCfg.apiOrigin,
        'http://inviteme-backend-env.eba-pe4pe2ww.ap-southeast-2.elasticbeanstalk.com',
      );

      const devCfg = EnvConfig(
        flavor: AppFlavor.dev,
        apiBaseUrl: 'http://localhost:5043/api/',
        webBaseUrl: 'http://127.0.0.1:5555',
        connectTimeout: Duration(seconds: 15),
        receiveTimeout: Duration(seconds: 15),
        enableNetworkLogs: true,
      );
      expect(devCfg.apiOrigin, 'http://localhost:5043');

      const emptyCfg = EnvConfig(
        flavor: AppFlavor.dev,
        apiBaseUrl: '   ',
        connectTimeout: Duration(seconds: 15),
        receiveTimeout: Duration(seconds: 15),
        enableNetworkLogs: false,
      );
      expect(emptyCfg.apiOrigin, '');
    });
  });

  group('resolveStudioImageUrl & resolveBundledStudioAssetPath', () {
    const webBase = 'https://inviteme.vn';
    const apiOrigin =
        'http://inviteme-backend-env.eba-pe4pe2ww.ap-southeast-2.elasticbeanstalk.com';

    test('routes /media/... paths to apiOrigin instead of webBaseUrl', () {
      expect(
        resolveStudioImageUrl(
          '/media/wedding-covers/abc123/photo.webp',
          webBase,
          apiOrigin: apiOrigin,
        ),
        '$apiOrigin/media/wedding-covers/abc123/photo.webp',
      );
      expect(
        resolveStudioImageUrl(
          '/media/template-assets/111/222.jpg',
          webBase,
          apiOrigin: apiOrigin,
        ),
        '$apiOrigin/media/template-assets/111/222.jpg',
      );
      expect(
        resolveStudioImageUrl(
          'media/wedding-covers/abc123/photo.png',
          webBase,
          apiOrigin: apiOrigin,
        ),
        '$apiOrigin/media/wedding-covers/abc123/photo.png',
      );
    });

    test('rewrites loopback /media/ URLs to apiOrigin for physical devices', () {
      expect(
        resolveStudioImageUrl(
          'http://localhost:5043/media/wedding-covers/abc123/photo.webp',
          webBase,
          apiOrigin: apiOrigin,
        ),
        '$apiOrigin/media/wedding-covers/abc123/photo.webp',
      );
      expect(
        resolveStudioImageUrl(
          'http://127.0.0.1:5043/api/template-studio/assets?id=123',
          webBase,
          apiOrigin: apiOrigin,
        ),
        '$apiOrigin/api/template-studio/assets?id=123',
      );
    });

    test('keeps external HTTPS and data URIs intact, rejects empty', () {
      expect(
        resolveStudioImageUrl(
          'https://cdn.example.com/wedding/hero.jpg',
          webBase,
          apiOrigin: apiOrigin,
        ),
        'https://cdn.example.com/wedding/hero.jpg',
      );
      expect(
        resolveStudioImageUrl(
          _kOnePixelPngDataUri,
          webBase,
          apiOrigin: apiOrigin,
        ),
        _kOnePixelPngDataUri,
      );
      expect(resolveStudioImageUrl('  ', webBase, apiOrigin: apiOrigin), isNull);
      expect(resolveStudioImageUrl(null, webBase, apiOrigin: apiOrigin), isNull);
    });

    test('maps built-in Studio raster and SVG paths to bundled Flutter assets', () {
      expect(
        resolveBundledStudioAssetPath(
          '/images/template-studio/story-red-velvet/photo.png',
        ),
        'assets/images/template-studio/story-red-velvet/photo.png',
      );
      expect(
        resolveBundledStudioAssetPath('/images/templates/invite-portrait.png'),
        'assets/images/templates/invite-portrait.png',
      );
      expect(
        resolveBundledStudioAssetPath(
          '/images/template-studio/minimalism-burgundy/botanical.svg',
        ),
        'assets/images/template-studio/minimalism-burgundy/botanical.svg.png',
      );
      expect(
        resolveBundledStudioAssetPath(
          'https://inviteme.vn/images/template-studio/collection/olive-arch.svg?v=1',
        ),
        'assets/images/template-studio/collection/olive-arch.svg.png',
      );
      expect(
        resolveBundledStudioAssetPath('/media/wedding-covers/abc/def.webp'),
        isNull,
      );
      expect(resolveBundledStudioAssetPath(_kOnePixelPngDataUri), isNull);
    });
  });

  group('WeddingSummary & GuestInvitationDetail coverImageUrl', () {
    test('WeddingSummary parses coverImageUrl and version cleanly', () {
      final summary = WeddingSummary.fromJson({
        'id': 'w-1',
        'title': 'Minh Anh & Quốc Bảo',
        'coverImageUrl': ' /media/wedding-covers/w1/hero.webp ',
        'version': 4,
        'isOwner': true,
      });
      expect(summary.coverImageUrl, '/media/wedding-covers/w1/hero.webp');
      expect(summary.version, 4);

      final blank = WeddingSummary.fromJson({
        'id': 'w-2',
        'title': 'Lễ cưới',
        'coverImageUrl': '   ',
      });
      expect(blank.coverImageUrl, isNull);
      expect(blank.version, 1);
    });

    test('GuestInvitationDetail derives effectiveCoverImageUrl with fallbacks', () {
      final withExplicit = GuestInvitationDetail.fromJson('tok-1', {
        'weddingTitle': 'Đám cưới A & B',
        'recipientName': 'Nguyễn Văn C',
        'coverImageUrl': '/media/wedding-covers/w1/cover.jpg',
      });
      expect(
        withExplicit.effectiveCoverImageUrl,
        '/media/wedding-covers/w1/cover.jpg',
      );

      final fromDocument = GuestInvitationDetail.fromJson('tok-2', {
        'weddingTitle': 'Đám cưới A & B',
        'recipientName': 'Nguyễn Văn C',
        'document': {
          'nodes': {
            'ROOT': {
              'props': {'width': 480, 'height': 900, 'background': '#ffffff'},
              'nodes': ['deco', 'photo'],
            },
            'deco': {
              'type': {'resolvedName': 'StudioImage'},
              'props': {
                'x': 0,
                'y': 0,
                'width': 100,
                'height': 100,
                'src': '/images/template-studio/minimalism-burgundy/botanical.svg',
              },
            },
            'photo': {
              'type': {'resolvedName': 'StudioImage'},
              'props': {
                'x': 20,
                'y': 120,
                'width': 440,
                'height': 320,
                'src': '/images/template-studio/story-red-velvet/photo.png',
              },
            },
          },
        },
      });
      // Skips SVG decoration and picks real raster photo
      expect(
        fromDocument.effectiveCoverImageUrl,
        '/images/template-studio/story-red-velvet/photo.png',
      );
    });

    test('SavedGuestInvitation round-trips coverImageUrl in JSON', () {
      final saved = SavedGuestInvitation(
        token: 'tok-9',
        title: 'Lễ Thành Hôn',
        recipientName: 'Anh Nam',
        coverImageUrl: '/media/wedding-covers/w9/hero.webp',
        savedAt: DateTime.utc(2026, 12, 30),
      );
      final restored = SavedGuestInvitation.fromJson(saved.toJson());
      expect(restored.coverImageUrl, '/media/wedding-covers/w9/hero.webp');
    });
  });

  group('StudioSmartImage & WeddingListScreen cover UI', () {
    testWidgets('StudioSmartImage renders data URI and shows fallback on empty',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                StudioSmartImage(
                  key: Key('valid-data-img'),
                  rawUrl: _kOnePixelPngDataUri,
                  webBaseUrl: 'https://inviteme.vn',
                  width: 60,
                  height: 60,
                ),
                StudioSmartImage(
                  key: Key('empty-img'),
                  rawUrl: '',
                  webBaseUrl: 'https://inviteme.vn',
                  errorWidget: Text('FALLBACK_OK'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('FALLBACK_OK'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'WeddingListScreen renders cover banner and cover management sheet without overflow on 360x640',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fakePicker = _FakeImagePickerService(
          const ImagePickResult.unsupported(),
        );
        const weddingWithCover = WeddingSummary(
          id: 'w-cover',
          title: 'Lễ cưới Minh & Lan',
          venueName: 'Mộc Garden Wedding Hall',
          coverImageUrl: _kOnePixelPngDataUri,
          version: 2,
          isOwner: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              envConfigProvider.overrideWithValue(
                const EnvConfig(
                  flavor: AppFlavor.prod,
                  apiBaseUrl: 'https://api.inviteme.vn/api',
                  webBaseUrl: 'https://inviteme.vn',
                  connectTimeout: Duration(seconds: 15),
                  receiveTimeout: Duration(seconds: 15),
                  enableNetworkLogs: false,
                ),
              ),
              weddingsListProvider.overrideWith(
                (ref) async => const [weddingWithCover],
              ),
              receptionsListProvider('w-cover').overrideWith(
                (ref) async => const <ReceptionSummary>[],
              ),
              imagePickerServiceProvider.overrideWithValue(fakePicker),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const WeddingListScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('owner-wedding-cover-banner')), findsOneWidget);
        expect(find.text('Khung ảnh'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('owner-wedding-manage-cover-btn')));
        await tester.pumpAndSettle();

        expect(find.text('Khung & ảnh bìa đám cưới'), findsOneWidget);
        expect(find.byKey(const Key('cover-sheet-live-preview')), findsOneWidget);
        expect(find.byKey(const Key('aspect-chip-wide16x9')), findsOneWidget);
        expect(find.byKey(const Key('frame-chip-arch')), findsOneWidget);
        expect(find.byKey(const Key('frame-chip-polaroid')), findsOneWidget);

        // Switching frame style & aspect ratio updates live preview cleanly
        await tester.tap(find.byKey(const Key('aspect-chip-wide16x9')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('frame-chip-polaroid')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final pickBtn = find.text('Chọn ảnh bìa mới từ thư viện');
        await tester.ensureVisible(pickBtn);
        await tester.pumpAndSettle();
        expect(pickBtn, findsOneWidget);
        expect(find.text('Gỡ ảnh bìa hiện tại'), findsOneWidget);

        await tester.tap(pickBtn);
        await tester.pumpAndSettle();
        expect(fakePicker.pickCalls, 1);
        expect(find.textContaining('ứng dụng điện thoại Android'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'WeddingListScreen renders editorial fallback banner when wedding has no coverImageUrl',
      (tester) async {
        const weddingNoCover = WeddingSummary(
          id: 'w-nocover',
          title: 'Đám cưới Test C & D',
          isOwner: true,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              weddingsListProvider.overrideWith(
                (ref) async => const [weddingNoCover],
              ),
              receptionsListProvider('w-nocover').overrideWith(
                (ref) async => const <ReceptionSummary>[],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const WeddingListScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('owner-wedding-cover-banner')), findsOneWidget);
        expect(find.text('Thêm ảnh bìa'), findsOneWidget);
        expect(find.text('KHUNG ẢNH BÌA 3:2'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('WeddingCoverFrameConfig & all 5 frame styles', () {
    test('round-trips config to JSON and falls back cleanly on unknown values', () {
      const cfg = WeddingCoverFrameConfig(
        aspect: CoverAspectPreset.portrait4x5,
        frameStyle: CoverFrameStyle.arch,
        focal: CoverFocalAlignment.bottom,
      );
      final restored = WeddingCoverFrameConfig.fromJson(cfg.toJson());
      expect(restored, cfg);

      final fallback = WeddingCoverFrameConfig.fromJson(const {
        'aspect': 'unknown_ratio',
        'frameStyle': 'unknown_frame',
        'focal': 'unknown_focal',
      });
      expect(fallback.aspect, CoverAspectPreset.classic3x2);
      expect(fallback.frameStyle, CoverFrameStyle.galleryMat);
      expect(fallback.focal, CoverFocalAlignment.top);
      expect(kCuratedWeddingCoverPresets.length, greaterThanOrEqualTo(6));
    });

    testWidgets(
      'renders all 5 CoverFrameStyles and 5 CoverAspectPresets without overflow on 360x640',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (var i = 0; i < CoverFrameStyle.values.length; i++) {
          final style = CoverFrameStyle.values[i];
          final aspect = CoverAspectPreset.values[i % CoverAspectPreset.values.length];
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: WeddingCoverFrameWidget(
                    weddingTitle: 'Minh Anh & Quốc Bảo',
                    coverImageUrl: _kOnePixelPngDataUri,
                    webBaseUrl: 'https://inviteme.vn',
                    captionSubtitle: '20/12/2026',
                    config: WeddingCoverFrameConfig(
                      aspect: aspect,
                      frameStyle: style,
                      focal: CoverFocalAlignment.top,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Frame style ${style.name} with aspect ${aspect.name} threw',
          );
        }
      },
    );
  });
}
