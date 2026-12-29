import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/theme/app_theme.dart';
import 'package:invite_me/features/guest/domain/entities/guest_models.dart';
import 'package:invite_me/features/guest/presentation/widgets/studio_invitation_viewer.dart';
import 'package:invite_me/shared/ui/inviteme_brand_logo.dart';

Map<String, dynamic> _sampleInvitationJson({bool coverEnabled = true}) {
  return {
    'content': 'Thân gửi anh Hồ Hữu Long, rất mong được đón tiếp.',
    'brandingBadge': true,
    'recipientLabel': 'anh Hồ Hữu Long',
    'bindingContext': {
      'coupleNames': 'Minh Quân & Thu Hà',
      'receptionName': 'Tiệc nhà gái',
      'invitationTitle': 'Tiệc nhà gái',
      'startsAt': '2026-12-31T11:00:00+00:00',
      'venueName': 'Mộc Garden Wedding Hall 3',
      'venueAddress': '63 Mạc Đĩnh Chi, Quận 1, TP. Hồ Chí Minh',
      'rsvpDeadline': '2026-12-30T11:00:00+00:00',
      'honorific': 'Anh',
      'recipientName': 'Hồ Hữu Long',
      'recipientLabel': 'anh Hồ Hữu Long',
      'wordingContent': 'Thân gửi anh Hồ Hữu Long, rất mong được đón tiếp.',
    },
    'document': {
      'templateId': 'hoa-moc-xanh',
      'schemaVersion': 1,
      'nodes': {
        'ROOT': {
          'type': {'resolvedName': 'StudioFrame'},
          'nodes': [
            'node-text-1',
            'node-cal-1',
            'node-action-rsvp',
            'node-map-1',
            'node-wishes-1',
            'node-hidden',
          ],
          'props': {
            'width': 480,
            'height': 1400,
            'background': '#fffbf6',
            'cover': {
              'enabled': coverEnabled,
              'style': 'botanical',
              'opening': 'seal',
              'background': '#496737',
              'names': 'Minh Quân\n&\nThu Hà',
              'date': '31 / 12 / 2026',
            },
          },
        },
        'node-text-1': {
          'type': {'resolvedName': 'StudioText'},
          'props': {
            'x': 20,
            'y': 30,
            'width': 440,
            'height': 70,
            'text': 'THÔNG TIN LỄ CƯỚI',
            'color': '#456033',
            'fontSize': 24,
            'fontFamily': 'EB Garamond',
          },
        },
        'node-cal-1': {
          'type': {'resolvedName': 'StudioCalendar'},
          'props': {
            'x': 40,
            'y': 120,
            'width': 400,
            'height': 290,
            'title': 'KHAI TIỆC · 18:00',
            'eventDate': '2026-12-31',
            'accent': '#496737',
            'color': '#456033',
            'background': '#fffbf6',
          },
        },
        'node-action-rsvp': {
          'type': {'resolvedName': 'StudioAction'},
          'props': {
            'x': 90,
            'y': 440,
            'width': 300,
            'height': 72,
            'title': 'XÁC NHẬN THAM DỰ',
            'action': 'rsvp',
            'accent': '#496737',
            'color': '#456033',
            'background': '#fffbf6',
          },
        },
        'node-map-1': {
          'type': {'resolvedName': 'StudioMap'},
          'props': {
            'x': 40,
            'y': 540,
            'width': 400,
            'height': 260,
            'title': 'ĐỊA ĐIỂM TIỆC CƯỚI',
            'address': 'Fallback address',
            'accent': '#496737',
            'color': '#456033',
            'background': '#fffbf6',
          },
        },
        'node-wishes-1': {
          'type': {'resolvedName': 'StudioWishes'},
          'props': {
            'x': 40,
            'y': 820,
            'width': 400,
            'height': 240,
            'title': 'SỔ LƯU BÚT',
            'accent': '#496737',
            'color': '#456033',
            'background': '#fffbf6',
          },
        },
        'node-hidden': {
          'type': {'resolvedName': 'StudioText'},
          'hidden': true,
          'props': {
            'x': 0,
            'y': 0,
            'width': 100,
            'height': 40,
            'text': 'SHOULD NOT RENDER',
          },
        },
      },
    },
  };
}

void main() {
  group('StudioDocument & GuestInvitationDetail parsing', () {
    test('parses live bindingContext and StudioDocument nodes in ROOT order', () {
      final detail = GuestInvitationDetail.fromJson(
        'tok-123',
        _sampleInvitationJson(),
      );

      expect(detail.weddingTitle, 'Minh Quân & Thu Hà');
      expect(detail.receptionName, 'Tiệc nhà gái');
      expect(detail.addressedName, 'Anh Hồ Hữu Long');
      expect(detail.venueName, 'Mộc Garden Wedding Hall 3');
      expect(detail.venueAddress, contains('63 Mạc Đĩnh Chi'));
      expect(detail.greeting, contains('Hồ Hữu Long'));
      expect(detail.brandingBadge, isTrue);

      final doc = detail.document;
      expect(doc, isNotNull);
      expect(doc!.templateId, 'hoa-moc-xanh');
      expect(doc.width, 480);
      expect(doc.height, 1400);
      expect(doc.cover?.enabled, isTrue);
      expect(doc.cover?.background, '#496737');
      // Hidden node is excluded
      expect(doc.nodes.length, 5);
      expect(doc.nodes.any((n) => n.id == 'node-hidden'), isFalse);

      // Serialization preserves document for offline cache
      final roundTrip = GuestInvitationDetail.fromJson('tok-123', detail.toJson());
      expect(roundTrip.document?.nodes.length, 5);
    });

    test('avoids duplicate honorific when recipientName already includes it', () {
      final detail = GuestInvitationDetail.fromJson('tok', {
        'bindingContext': {
          'honorific': 'Anh',
          'recipientLabel': 'anh Hồ Hữu Long',
        },
      });
      expect(detail.addressedName, 'anh Hồ Hữu Long');
    });

    test('handles hex color and image URL edge cases gracefully', () {
      expect(parseStudioHexArgb('#fffbf6'), 0xFFFFFBF6);
      expect(parseStudioHexArgb('#abc'), 0xFFAABBCC);
      expect(parseStudioHexArgb('transparent'), isNull);
      expect(parseStudioHexArgb('not-a-color'), isNull);

      expect(
        resolveStudioImageUrl(
          '/images/template-studio/collection/magnolia.webp',
          'http://127.0.0.1:5555/',
        ),
        'http://127.0.0.1:5555/images/template-studio/collection/magnolia.webp',
      );
      expect(
        resolveStudioImageUrl('https://cdn.example.com/a.jpg', 'http://localhost'),
        'https://cdn.example.com/a.jpg',
      );
      expect(resolveStudioImageUrl('   ', 'http://localhost'), isNull);
    });

    test('returns null document when payload has no Studio nodes', () {
      final detail = GuestInvitationDetail.fromJson('tok', {
        'weddingTitle': 'Đám cưới không có Studio',
      });
      expect(detail.document, isNull);
    });
  });

  group('StudioInvitationViewer & InviteMeBrandLogo widgets', () {
    testWidgets('renders seal cover first, opens on tap, and triggers RSVP action',
        (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var rsvpTapped = false;
      final detail = GuestInvitationDetail.fromJson(
        'tok-123',
        _sampleInvitationJson(coverEnabled: true),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StudioInvitationViewer(
                detail: detail,
                webBaseUrl: '',
                onOpenRsvp: () => rsvpTapped = true,
              ),
            ),
          ),
        ),
      );

      // Cover is shown first; inner canvas text is not visible yet
      expect(find.text('Chạm để mở thiệp'), findsOneWidget);
      expect(find.text('THÔNG TIN LỄ CƯỚI'), findsNothing);

      // Tap the wax seal to open the invitation
      await tester.tap(find.byKey(const Key('studio-cover-open-button')));
      await tester.pumpAndSettle();

      // Inner Studio canvas nodes are now visible
      expect(find.text('THÔNG TIN LỄ CƯỚI'), findsOneWidget);
      expect(find.text('KHAI TIỆC · 18:00'), findsOneWidget);
      expect(find.text('31'), findsOneWidget);
      expect(find.text('Mộc Garden Wedding Hall 3'), findsOneWidget);
      expect(find.text('SHOULD NOT RENDER'), findsNothing);

      // Tapping StudioAction(rsvp) invokes callback
      final rsvpBtn = find.byKey(const Key('studio-action-rsvp'));
      await tester.ensureVisible(rsvpBtn);
      await tester.tap(rsvpBtn);
      await tester.pump();
      expect(rsvpTapped, isTrue);

      // Tapping "Xem lại bìa" returns to cover
      final replayBtn = find.text('Xem lại bìa');
      await tester.ensureVisible(replayBtn);
      await tester.tap(replayBtn);
      await tester.pumpAndSettle();
      expect(find.text('Chạm để mở thiệp'), findsOneWidget);
    });

    testWidgets('InviteMeBrandLogo renders both markOnly and full wordmark cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: Column(
              children: [
                InviteMeBrandLogo(size: BrandLogoSize.sm, markOnly: true),
                InviteMeBrandLogo(size: BrandLogoSize.lg),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('InviteMe'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
