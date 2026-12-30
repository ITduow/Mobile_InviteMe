import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/error/app_failure.dart';
import '../../../../core/services/qr_image_saver_service.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/ui/app_ui_components.dart';
import '../../../../shared/ui/app_ui_tokens.dart';
import '../../../../shared/ui/wedding_cover_frame.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../domain/entities/guest_models.dart';
import '../providers/guest_providers.dart';
import '../widgets/guest_floor_map_canvas.dart';
import '../widgets/studio_invitation_viewer.dart';

class GuestInvitationShellScreen extends ConsumerStatefulWidget {
  const GuestInvitationShellScreen({
    super.key,
    required this.token,
    this.initialTab = 0,
  });

  final String token;
  final int initialTab;

  @override
  ConsumerState<GuestInvitationShellScreen> createState() =>
      _GuestInvitationShellScreenState();
}

class _GuestInvitationShellScreenState
    extends ConsumerState<GuestInvitationShellScreen> {
  late int _tabIndex;
  _InvitationViewMode _overviewMode = _InvitationViewMode.studio;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 4);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final invitationAsync = ref.watch(guestInvitationProvider(widget.token));
    final detail = invitationAsync.valueOrNull;
    final hasStudioDesign = detail?.document?.hasRenderableContent == true;

    return Scaffold(
      backgroundColor: ui.bg,
      body: Column(
        children: [
          UiStickyHeader(
            kicker: detail?.receptionName ?? 'Thiệp mời đám cưới',
            title: detail?.weddingTitle ?? 'Thiệp mời đám cưới',
            editorialTitle: true,
            leading: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.of(context).maybePop(),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: 24,
                  color: ui.textSecondary,
                ),
              ),
            ),
            trailing: _tabIndex == 0 && hasStudioDesign
                ? InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => setState(() {
                      _overviewMode =
                          _overviewMode == _InvitationViewMode.studio
                              ? _InvitationViewMode.summary
                              : _InvitationViewMode.studio;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: ui.roseTintBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: ui.roseTintBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _overviewMode == _InvitationViewMode.studio
                                ? Icons.event_note_outlined
                                : Icons.auto_awesome_outlined,
                            size: 14,
                            color: ui.roseAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _overviewMode == _InvitationViewMode.studio
                                ? 'Tóm tắt'
                                : 'Xem thiệp',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: ui.roseAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : null,
          ),
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: [
                _InvitationOverviewTab(
                  token: widget.token,
                  mode: _overviewMode,
                  onSwitchTab: (idx) => setState(() => _tabIndex = idx),
                ),
                _GuestRsvpTab(token: widget.token),
                _GuestQrTicketTab(
                  token: widget.token,
                  detail: detail,
                  onOpenMap: () => setState(() => _tabIndex = 3),
                ),
                _GuestSeatingMapTab(token: widget.token),
                _GuestGiftAndWishesTab(token: widget.token, detail: detail),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: UiMinimalNavBar(
        selectedIndex: _tabIndex,
        accentActive: true,
        onSelected: (idx) => setState(() => _tabIndex = idx),
        items: const [
          (
            icon: Icons.mail_outline_rounded,
            activeIcon: Icons.mail_rounded,
            label: 'Thiệp',
            badge: 0,
          ),
          (
            icon: Icons.how_to_reg_outlined,
            activeIcon: Icons.how_to_reg_rounded,
            label: 'RSVP',
            badge: 0,
          ),
          (
            icon: Icons.qr_code_2_rounded,
            activeIcon: Icons.qr_code_2_rounded,
            label: 'Vé QR',
            badge: 0,
          ),
          (
            icon: Icons.table_restaurant_outlined,
            activeIcon: Icons.table_restaurant_rounded,
            label: 'Sơ đồ',
            badge: 0,
          ),
          (
            icon: Icons.card_giftcard_outlined,
            activeIcon: Icons.card_giftcard_rounded,
            label: 'Mừng & Chúc',
            badge: 0,
          ),
        ],
      ),
    );
  }
}

enum _InvitationViewMode { studio, summary }

class _InvitationOverviewTab extends ConsumerWidget {
  const _InvitationOverviewTab({
    required this.token,
    required this.mode,
    required this.onSwitchTab,
  });

  final String token;
  final _InvitationViewMode mode;
  final ValueChanged<int> onSwitchTab;

  Future<void> _openMaps(GuestInvitationDetail detail) async {
    final uri = buildGoogleMapsDirectionsUri(
      mapUrl: detail.mapUrl,
      venueName: detail.venueName,
      venueAddress: detail.venueAddress,
    );
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _addToGoogleCalendar(GuestInvitationDetail detail) async {
    final uri = buildGoogleCalendarEventUri(
      weddingTitle: detail.weddingTitle,
      addressedName: detail.addressedName,
      receptionName: detail.receptionName,
      startsAtIso: detail.startsAt,
      venueName: detail.venueName,
      venueAddress: detail.venueAddress,
    );
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String? _countdownLabel(DateTime? eventTime) {
    if (eventTime == null) return null;
    final diff = eventTime.difference(DateTime.now());
    if (diff.isNegative) {
      if (diff.inHours.abs() < 12) return 'Buổi tiệc đang diễn ra hôm nay!';
      return 'Buổi tiệc đã diễn ra';
    }
    if (diff.inDays == 0) {
      final hours = diff.inHours;
      if (hours <= 0) return 'Sắp khai tiệc trong ít phút nữa!';
      return 'Hôm nay là ngày cưới · Còn $hours giờ nữa';
    }
    final remHours = diff.inHours % 24;
    return 'Còn ${diff.inDays} ngày $remHours giờ nữa đến buổi tiệc';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final detailAsync = ref.watch(guestInvitationProvider(token));
    final thankYouLetter =
        ref.watch(guestThankYouLetterProvider(token)).valueOrNull;
    final webBaseUrl = ref.watch(studioWebBaseUrlProvider);
    final apiOrigin = ref.watch(studioApiOriginProvider);

    return AsyncValueWidget<GuestInvitationDetail>(
      value: detailAsync,
      onRetry: () => ref.invalidate(guestInvitationProvider(token)),
      data: (detail) {
        final hasStudioDesign = detail.document?.hasRenderableContent == true;
        final showStudio =
            hasStudioDesign && mode == _InvitationViewMode.studio;

        final parsedStart = detail.startsAt != null
            ? DateTime.tryParse(detail.startsAt!)?.toLocal()
            : null;
        final countdown = _countdownLabel(parsedStart);
        final formattedStart = parsedStart != null
            ? DateFormat('HH:mm · dd/MM/yyyy').format(parsedStart)
            : detail.startsAt;
        final hasMap = detail.mapUrl != null ||
            detail.venueAddress != null ||
            detail.venueName != null;

        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            if (thankYouLetter != null) ...[
              UiSectionCard(
                backgroundColor: ui.roseTintBg,
                borderColor: ui.roseTintBorder,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.mark_email_read_rounded,
                          size: 16,
                          color: ui.roseAccent,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'THIỆP CẢM ƠN TỪ CÔ DÂU & CHÚ RỂ',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: ui.roseAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      thankYouLetter.content,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: ui.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (showStudio) ...[
              StudioInvitationViewer(
                detail: detail,
                webBaseUrl: webBaseUrl,
                apiOrigin: apiOrigin,
                onOpenRsvp: () => onSwitchTab(1),
                onAddToCalendar: () => _addToGoogleCalendar(detail),
                onOpenMaps: () => _openMaps(detail),
                onOpenGifts: () => onSwitchTab(4),
                onOpenWishes: () => onSwitchTab(4),
              ),
            ] else ...[
              UiSectionCard(
                backgroundColor: ui.roseTintBg,
                borderColor: ui.roseTintBorder,
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (detail.effectiveCoverImageUrl != null)
                      WeddingCoverFrameWidget(
                        key: const Key('guest-summary-cover-image'),
                        weddingTitle: detail.weddingTitle,
                        coverImageUrl: detail.effectiveCoverImageUrl,
                        webBaseUrl: webBaseUrl,
                        apiOrigin: apiOrigin,
                        config: const WeddingCoverFrameConfig(
                          aspect: CoverAspectPreset.classic3x2,
                          frameStyle: CoverFrameStyle.galleryMat,
                          focal: CoverFocalAlignment.top,
                        ),
                        onTapImage: () => showWeddingCoverLightbox(
                          context,
                          rawUrl: detail.effectiveCoverImageUrl!,
                          webBaseUrl: webBaseUrl,
                          apiOrigin: apiOrigin,
                          title: detail.weddingTitle,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 24,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: ui.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: ui.roseTintBorder),
                            ),
                            child: Icon(
                              Icons.favorite_rounded,
                              size: 20,
                              color: ui.roseAccent,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'TRÂN TRỌNG KÍNH MỜI',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.4,
                              color: ui.roseAccent,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            detail.addressedName,
                            textAlign: TextAlign.center,
                            style: editorialTextStyle(
                              context,
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            detail.greeting ??
                                'Sự hiện diện của bạn là niềm vinh hạnh lớn của gia đình hai bên trong ngày trọng đại.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              height: 1.55,
                              color: ui.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (countdown != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: ui.goldBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ui.goldBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_rounded,
                        size: 16,
                        color: ui.goldText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          countdown,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ui.goldText,
                            fontFeatures: AppUiTokens.tabularNums,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              UiSectionHeading(detail.receptionName ?? 'Thông tin buổi tiệc'),
              const SizedBox(height: 8),
              UiSectionCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (formattedStart != null) ...[
                      _InfoRow(
                        icon: Icons.schedule_rounded,
                        label: 'Thời gian',
                        value: formattedStart,
                      ),
                      if (detail.venueName != null ||
                          detail.venueAddress != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Divider(height: 1, color: ui.divider),
                        ),
                    ],
                    if (detail.venueName != null ||
                        detail.venueAddress != null)
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        label: detail.venueName ?? 'Địa điểm tổ chức',
                        value: detail.venueAddress ?? '',
                      ),
                    if (hasMap || parsedStart != null) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          if (hasMap)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _openMaps(detail),
                                icon: const Icon(
                                  Icons.directions_rounded,
                                  size: 16,
                                ),
                                label: const Text('Chỉ đường'),
                              ),
                            ),
                          if (hasMap && parsedStart != null)
                            const SizedBox(width: 8),
                          if (parsedStart != null)
                            Expanded(
                              child: UiPrimaryButton(
                                label: 'Thêm vào lịch',
                                icon: Icons.event_available_rounded,
                                compact: true,
                                onPressed: () => _addToGoogleCalendar(detail),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: ui.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ui.divider),
          ),
          child: Icon(icon, size: 16, color: ui.textPrimary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: ui.textPrimary,
                ),
              ),
              if (value.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: ui.textMuted,
                    fontFeatures: AppUiTokens.tabularNums,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _GuestRsvpTab extends ConsumerStatefulWidget {
  const _GuestRsvpTab({required this.token});

  final String token;

  @override
  ConsumerState<_GuestRsvpTab> createState() => _GuestRsvpTabState();
}

class _GuestRsvpTabState extends ConsumerState<_GuestRsvpTab> {
  final Map<String, String> _memberDecisions = {};
  final List<TextEditingController> _extraControllers = [];
  final _dietaryController = TextEditingController();
  final _noteController = TextEditingController();
  bool _initialized = false;
  bool _submitting = false;
  String? _feedback;
  bool _feedbackIsError = false;
  int _selectedHubIdx = 0;
  String? _activeHubReceptionInvId;

  @override
  void dispose() {
    for (final c in _extraControllers) {
      c.dispose();
    }
    _dietaryController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _initFromData(GuestRsvpData data) {
    _memberDecisions.clear();
    if (data.participants.isNotEmpty) {
      for (final p in data.participants) {
        final raw = p.attendanceStatus.toUpperCase();
        _memberDecisions[p.id] =
            (raw == 'ATTENDING' || raw == 'MAYBE' || raw == 'DECLINED')
                ? raw
                : (data.status == 'DECLINED'
                    ? 'DECLINED'
                    : data.status == 'MAYBE'
                        ? 'MAYBE'
                        : 'ATTENDING');
      }
    } else {
      final fallbackStatus =
          data.status == 'PENDING' ? 'ATTENDING' : data.status;
      _memberDecisions['__primary__'] = fallbackStatus;
    }

    for (final c in _extraControllers) {
      c.dispose();
    }
    _extraControllers.clear();
    for (final name in data.pendingExtraNames) {
      _extraControllers.add(TextEditingController(text: name));
    }

    _dietaryController.text = data.dietaryNote ?? '';
    _noteController.text = data.note ?? '';
  }

  void _addCompanionRow() {
    if (_extraControllers.length >= 10) return;
    setState(() => _extraControllers.add(TextEditingController()));
  }

  void _removeCompanionRow(int index) {
    final removed = _extraControllers.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _submit(GuestRsvpData current) async {
    for (final ctrl in _extraControllers) {
      if (ctrl.text.trim().isEmpty) {
        setState(() {
          _feedback =
              'Vui lòng nhập họ tên cho người đi cùng hoặc bấm xóa dòng trống.';
          _feedbackIsError = true;
        });
        return;
      }
    }

    final attendees = <GuestRsvpAttendeeInput>[];
    if (current.participants.isNotEmpty) {
      for (final p in current.participants) {
        attendees.add(
          GuestRsvpAttendeeInput(
            participantId: p.id,
            guestId: p.guestId,
            fullName: p.fullName,
            decision: _memberDecisions[p.id] ?? 'ATTENDING',
          ),
        );
      }
    } else {
      attendees.add(
        GuestRsvpAttendeeInput(
          fullName: current.recipientName?.isNotEmpty == true
              ? current.recipientName!
              : 'Quý khách',
          decision: _memberDecisions['__primary__'] ?? 'ATTENDING',
        ),
      );
    }

    final hasAttendingOrMaybe = attendees
        .any((a) => a.decision == 'ATTENDING' || a.decision == 'MAYBE');
    if (hasAttendingOrMaybe) {
      for (final ctrl in _extraControllers) {
        attendees.add(
          GuestRsvpAttendeeInput(
            fullName: ctrl.text.trim(),
            decision: 'ATTENDING',
          ),
        );
      }
    }

    final yesCount = attendees.where((a) => a.decision == 'ATTENDING').length;
    final maybeCount = attendees.where((a) => a.decision == 'MAYBE').length;
    final overallStatus =
        yesCount > 0 ? 'ATTENDING' : maybeCount > 0 ? 'MAYBE' : 'DECLINED';
    final partySize =
        yesCount > 0 ? yesCount : (maybeCount > 0 ? maybeCount : 1);

    setState(() {
      _submitting = true;
      _feedback = null;
      _feedbackIsError = false;
    });
    try {
      final hubRecId = _activeHubReceptionInvId;
      final result = hubRecId != null
          ? await ref.read(guestRepositoryProvider).submitHubReceptionRsvp(
                token: widget.token,
                receptionInvitationId: hubRecId,
                expectedVersion: current.version,
                status: overallStatus,
                partySize: partySize,
                note: _noteController.text,
                dietaryNote: _dietaryController.text,
                attendees: attendees,
                isUpdate: current.hasResponded,
              )
          : await ref.read(guestRepositoryProvider).submitRsvp(
                token: widget.token,
                expectedVersion: current.version,
                status: overallStatus,
                partySize: partySize,
                note: _noteController.text,
                dietaryNote: _dietaryController.text,
                attendees: attendees,
                isUpdate: current.hasResponded,
              );
      _initialized = false;
      ref.invalidate(guestRsvpProvider(widget.token));
      ref.invalidate(guestRsvpHubProvider(widget.token));
      ref.invalidate(guestSeatingMapProvider(widget.token));
      if (mounted) {
        setState(() {
          _feedback = result.thankYouMessage?.isNotEmpty == true
              ? result.thankYouMessage!
              : result.receiptNotice?.isNotEmpty == true
                  ? result.receiptNotice!
                  : 'Cảm ơn bạn đã xác nhận tham dự!';
          _feedbackIsError = false;
        });
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() {
          _feedback = failure.message;
          _feedbackIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final hub = ref.watch(guestRsvpHubProvider(widget.token)).valueOrNull;
    final hubReceptions = hub?.receptions ?? const <GuestRsvpHubReception>[];
    final useHub = hubReceptions.length >= 2;
    final rsvpAsync = ref.watch(guestRsvpProvider(widget.token));

    final AsyncValue<GuestRsvpData> effectiveAsync;
    if (useHub) {
      final safeIdx = _selectedHubIdx.clamp(0, hubReceptions.length - 1);
      final activeRec = hubReceptions[safeIdx];
      _activeHubReceptionInvId = activeRec.receptionInvitationId;
      effectiveAsync = AsyncValue.data(activeRec.rsvp);
    } else {
      _activeHubReceptionInvId = null;
      effectiveAsync = rsvpAsync;
    }

    return AsyncValueWidget<GuestRsvpData>(
      value: effectiveAsync,
      onRetry: () {
        ref.invalidate(guestRsvpProvider(widget.token));
        ref.invalidate(guestRsvpHubProvider(widget.token));
      },
      data: (data) {
        if (!_initialized) {
          _initialized = true;
          _initFromData(data);
        }

        final primaryRows = data.participants.isNotEmpty
            ? data.participants
                .map((p) => (id: p.id, name: p.fullName))
                .toList()
            : [
                (
                  id: '__primary__',
                  name: data.recipientName?.isNotEmpty == true
                      ? data.recipientName!
                      : 'Quý khách',
                ),
              ];
        final anyComing = primaryRows.any(
          (r) => (_memberDecisions[r.id] ?? 'ATTENDING') != 'DECLINED',
        );
        final extraCount = anyComing ? _extraControllers.length : 0;
        final willNeedApproval = extraCount > data.autoApproveExtraRemaining;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (useHub) ...[
              const UiSectionHeading('Chọn buổi tiệc để xác nhận'),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < hubReceptions.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      UiFilterPill(
                        label:
                            '${hubReceptions[i].label}${hubReceptions[i].rsvp.hasResponded ? ' ✓' : ''}',
                        selected: i ==
                            _selectedHubIdx.clamp(0, hubReceptions.length - 1),
                        onTap: () {
                          if (_selectedHubIdx == i) return;
                          setState(() {
                            _selectedHubIdx = i;
                            _initialized = false;
                            _feedback = null;
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const UiSectionHeading('Thành viên trong thiệp mời'),
                UiStatusPill(
                  text: 'Được mời: ${data.expectedPeople} người',
                  background: ui.surfaceSubtle,
                  foreground: ui.textSecondary,
                  roundedFull: true,
                ),
              ],
            ),
            if (data.pendingApproval) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: ui.amberBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ui.amberBorder),
                ),
                child: Text(
                  data.pendingExtraNames.isNotEmpty
                      ? 'Đang chờ cô dâu chú rể duyệt người đi cùng: ${data.pendingExtraNames.join(", ")}.'
                      : 'Yêu cầu thêm người đi cùng của bạn đã được chuyển tới cô dâu chú rể xem xét.',
                  style: TextStyle(fontSize: 12, color: ui.amberText),
                ),
              ),
            ],
            const SizedBox(height: 8),
            UiSectionCard(
              child: Column(
                children: [
                  for (var i = 0; i < primaryRows.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: ui.divider),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            primaryRows[i].name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: ui.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          IgnorePointer(
                            ignoring: data.isLocked,
                            child: Opacity(
                              opacity: data.isLocked ? 0.6 : 1,
                              child: _RsvpChoiceRow(
                                selected:
                                    _memberDecisions[primaryRows[i].id] ??
                                        'ATTENDING',
                                onChanged: (v) => setState(
                                  () => _memberDecisions[primaryRows[i].id] = v,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (anyComing) ...[
              const SizedBox(height: 18),
              const UiSectionHeading('Người đi cùng thêm'),
              const SizedBox(height: 6),
              if (!data.allowExtraSlotRequests)
                Text(
                  'Cô dâu chú rể không mở đăng ký thêm người đi cùng cho buổi tiệc này.',
                  style: TextStyle(fontSize: 12, color: ui.textMuted),
                )
              else if (data.autoApproveExtraRemaining > 0)
                Text(
                  'Có thể thêm tối đa ${data.autoApproveExtraRemaining} người đi cùng được tự động xác nhận ngay.',
                  style: TextStyle(fontSize: 12, color: ui.emeraldText),
                ),
              if (willNeedApproval && data.allowExtraSlotRequests) ...[
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: ui.amberBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ui.amberBorder),
                  ),
                  child: Text(
                    'Vượt định mức tự duyệt — yêu cầu sẽ được gửi tới cô dâu chú rể để sắp xếp bàn chu đáo hơn.',
                    style: TextStyle(fontSize: 11.5, color: ui.amberText),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              for (var i = 0; i < _extraControllers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _extraControllers[i],
                          enabled: !data.isLocked,
                          decoration: InputDecoration(
                            labelText: 'Họ tên người đi cùng #${i + 1}',
                            hintText: 'VD: Nguyễn Thị Bình',
                          ),
                        ),
                      ),
                      if (!data.isLocked)
                        IconButton(
                          tooltip: 'Xóa',
                          onPressed: () => _removeCompanionRow(i),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: ui.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              if (!data.isLocked &&
                  data.allowExtraSlotRequests &&
                  _extraControllers.length < 10)
                UiDashedActionButton(
                  icon: Icons.person_add_alt_1_outlined,
                  label: 'Thêm người đi cùng',
                  onPressed: _addCompanionRow,
                ),
            ],
            const SizedBox(height: 18),
            const UiSectionHeading('Ghi chú & Chế độ ăn'),
            const SizedBox(height: 8),
            UiSectionCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  TextField(
                    controller: _dietaryController,
                    enabled: !data.isLocked,
                    decoration: const InputDecoration(
                      labelText: 'Chế độ ăn / dị ứng (tùy chọn)',
                      hintText: 'VD: 1 suất ăn chay, dị ứng hải sản...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _noteController,
                    enabled: !data.isLocked,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Lời nhắn tới cô dâu chú rể',
                      hintText: 'VD: Gia đình có 1 bé nhỏ, cần ghế trẻ em...',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_feedback != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _feedbackIsError ? ui.redBg : ui.emeraldBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _feedbackIsError ? ui.redBorder : ui.emeraldBorder,
                  ),
                ),
                child: Text(
                  _feedback!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _feedbackIsError ? ui.redText : ui.emeraldText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            UiPrimaryButton(
              label: data.isLocked ? 'RSVP đã khóa' : 'Gửi xác nhận',
              icon: data.isLocked ? Icons.lock_outline : Icons.check_rounded,
              tone: UiButtonTone.brand,
              loading: _submitting,
              onPressed: data.isLocked ? null : () => _submit(data),
            ),
          ],
        );
      },
    );
  }
}

class _GuestQrTicketTab extends ConsumerStatefulWidget {
  const _GuestQrTicketTab({
    required this.token,
    required this.detail,
    required this.onOpenMap,
  });

  final String token;
  final GuestInvitationDetail? detail;
  final VoidCallback onOpenMap;

  @override
  ConsumerState<_GuestQrTicketTab> createState() => _GuestQrTicketTabState();
}

class _GuestQrTicketTabState extends ConsumerState<_GuestQrTicketTab> {
  bool _savingQr = false;

  Future<void> _saveQrToGallery(Uint8List bytes) async {
    if (_savingQr) return;
    setState(() => _savingQr = true);
    try {
      final saver = ref.read(qrImageSaverServiceProvider);
      final fileName = buildQrTicketFileName(widget.detail?.addressedName);
      final res = await saver.savePngToGallery(
        bytes: bytes,
        fileName: fileName,
      );
      if (!mounted) return;
      switch (res.status) {
        case QrImageSaveStatus.saved:
          context.showSnackBar(
            'Đã lưu Vé QR vào thư viện ảnh (${res.savedPath ?? 'Pictures/InviteMe'}).',
          );
        case QrImageSaveStatus.unsupported:
          context.showSnackBar(
            'Lưu ảnh trực tiếp hỗ trợ trên điện thoại Android. Bạn có thể chụp màn hình để lưu vé.',
          );
        case QrImageSaveStatus.failed:
          context.showSnackBar(
            res.errorMessage ?? 'Không thể lưu Vé QR vào thư viện ảnh.',
            isError: true,
          );
      }
    } finally {
      if (mounted) setState(() => _savingQr = false);
    }
  }

  Future<void> _openVenueDirections() async {
    final d = widget.detail;
    if (d == null) return;
    final uri = buildGoogleMapsDirectionsUri(
      mapUrl: d.mapUrl,
      venueName: d.venueName,
      venueAddress: d.venueAddress,
    );
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _addToCalendar() async {
    final d = widget.detail;
    if (d == null) return;
    final uri = buildGoogleCalendarEventUri(
      weddingTitle: d.weddingTitle,
      addressedName: d.addressedName,
      receptionName: d.receptionName,
      startsAtIso: d.startsAt,
      venueName: d.venueName,
      venueAddress: d.venueAddress,
    );
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _showFullscreenQrModal(Uint8List bytes) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.detail?.addressedName ?? 'Vé QR Check-in',
                  textAlign: TextAlign.center,
                  style: editorialTextStyle(
                    ctx,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Đưa sát máy quét lễ tân để nhận diện ngay',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Color(0xFF71717A)),
                ),
                const SizedBox(height: 18),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 280,
                    maxHeight: 280,
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Image.memory(bytes, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF111114),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Đóng'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _copyShareLink() async {
    final base = ref.read(studioWebBaseUrlProvider).replaceAll(RegExp(r'/+$'), '');
    final link = '$base/invite/${widget.token}';
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) {
      context.showSnackBar('Đã sao chép link thiệp để chia sẻ cho người thân.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final token = widget.token;
    final detail = widget.detail;
    final onOpenMap = widget.onOpenMap;
    final ui = context.ui;
    final qrAsync = ref.watch(guestQrBytesProvider(token));
    final mapAsync = ref.watch(guestSeatingMapProvider(token));
    final mapsUri = detail == null
        ? null
        : buildGoogleMapsDirectionsUri(
            mapUrl: detail.mapUrl,
            venueName: detail.venueName,
            venueAddress: detail.venueAddress,
          );
    final calendarUri = detail == null
        ? null
        : buildGoogleCalendarEventUri(
            weddingTitle: detail.weddingTitle,
            addressedName: detail.addressedName,
            receptionName: detail.receptionName,
            startsAtIso: detail.startsAt,
            venueName: detail.venueName,
            venueAddress: detail.venueAddress,
          );
    final primarySeat = mapAsync.valueOrNull?.receptions
        .expand((r) => r.seats)
        .where((s) => s.status != 'UNUSED' && s.tableName != null)
        .firstOrNull;
    final parsedStart = detail?.startsAt != null
        ? DateTime.tryParse(detail!.startsAt!)?.toLocal()
        : null;
    final formattedStart = parsedStart != null
        ? DateFormat('HH:mm · dd/MM/yyyy').format(parsedStart)
        : null;

    return ColoredBox(
      color: ui.surfaceMuted,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          // Apple-Wallet Pure White Wedding Pass
          Container(
            decoration: BoxDecoration(
              color: ui.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: ui.border),
              boxShadow: [
                BoxShadow(
                  color: ui.cardShadow,
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Clean 4px Bridal Rose signature top hairline
                Container(height: 4, color: ui.roseAccent),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
                  child: Column(
                    children: [
                      Text(
                        'VÉ CHECK-IN NGÀY TIỆC',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                          color: ui.roseAccent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        detail?.addressedName ?? 'Quý khách',
                        textAlign: TextAlign.center,
                        style: editorialTextStyle(
                          context,
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                        ),
                      ),
                      if (detail?.receptionName != null ||
                          formattedStart != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          [
                            if (detail?.receptionName != null)
                              detail!.receptionName!,
                            ?formattedStart,
                          ].join(' · '),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: ui.textSecondary,
                            fontFeatures: AppUiTokens.tabularNums,
                          ),
                        ),
                      ],
                      if (detail?.venueName != null &&
                          detail!.venueName!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail.venueName!,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, color: ui.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, color: ui.divider),

                // QR Zone
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
                  child: Column(
                    children: [
                      Text(
                        'Đưa mã này cho lễ tân tại sảnh để check-in trong 3 giây',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: ui.textMuted),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 224,
                        width: 224,
                        child: AsyncValueWidget(
                          value: qrAsync,
                          onRetry: () =>
                              ref.invalidate(guestQrBytesProvider(token)),
                          data: (bytes) => InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _showFullscreenQrModal(bytes),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: ui.border,
                                  width: 1.2,
                                ),
                              ),
                              child: Image.memory(bytes, fit: BoxFit.contain),
                            ),
                          ),
                        ),
                      ),
                      if (qrAsync.valueOrNull != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Chạm vào mã QR để phóng to toàn màn hình',
                          style: TextStyle(fontSize: 11, color: ui.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),

                // Ticket Tear-Line with crisp notches matching #F7F7F9 backdrop
                SizedBox(
                  height: 24,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          children: List.generate(
                            28,
                            (idx) => Expanded(
                              child: Container(
                                height: 1.2,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                color: idx.isEven
                                    ? ui.borderStrong
                                    : Colors.transparent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -12,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: ui.surfaceMuted,
                            shape: BoxShape.circle,
                            border: Border.all(color: ui.border),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -12,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: ui.surfaceMuted,
                            shape: BoxShape.circle,
                            border: Border.all(color: ui.border),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Seat Stub + 1-tap jump to Floor Map
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (primarySeat != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: ui.roseTintBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: ui.roseTintBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.table_restaurant_rounded,
                                size: 18,
                                color: ui.roseAccent,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${primarySeat.tableName}${primarySeat.seatNumber != null ? ' · Ghế G${primarySeat.seatNumber}' : ''}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: ui.roseAccent,
                                  fontFeatures: AppUiTokens.tabularNums,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        UiPrimaryButton(
                          label: 'Xem vị trí bàn trên sơ đồ',
                          icon: Icons.map_outlined,
                          tone: UiButtonTone.ink,
                          compact: true,
                          onPressed: onOpenMap,
                        ),
                      ] else
                        Center(
                          child: UiStatusPill(
                            text: 'Chưa công bố số bàn',
                            background: ui.surfaceSubtle,
                            foreground: ui.textMuted,
                            roundedFull: true,
                          ),
                        ),
                      if (qrAsync.valueOrNull != null ||
                          mapsUri != null ||
                          calendarUri != null) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (qrAsync.valueOrNull != null)
                              OutlinedButton.icon(
                                onPressed: _savingQr
                                    ? null
                                    : () => _saveQrToGallery(
                                          qrAsync.valueOrNull!,
                                        ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ui.textPrimary,
                                  side: BorderSide(color: ui.border),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: _savingQr
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.download_rounded,
                                        size: 16,
                                      ),
                                label: Text(
                                  _savingQr ? 'Đang lưu...' : 'Lưu ảnh QR',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            if (mapsUri != null)
                              OutlinedButton.icon(
                                onPressed: _openVenueDirections,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ui.roseAccent,
                                  side: BorderSide(color: ui.roseTintBorder),
                                  backgroundColor: ui.roseTintBg,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.directions_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Chỉ đường',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            if (calendarUri != null)
                              OutlinedButton.icon(
                                onPressed: _addToCalendar,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: ui.textPrimary,
                                  side: BorderSide(color: ui.border),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.event_available_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Thêm lịch',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            OutlinedButton.icon(
                              onPressed: _copyShareLink,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: ui.textPrimary,
                                side: BorderSide(color: ui.border),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.share_outlined,
                                size: 16,
                              ),
                              label: const Text(
                                'Chia sẻ',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.offline_pin_outlined,
                            size: 14,
                            color: ui.emeraldSolid,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Vé đã được lưu offline trên máy',
                            style: TextStyle(fontSize: 11.5, color: ui.textMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestSeatingMapTab extends ConsumerStatefulWidget {
  const _GuestSeatingMapTab({required this.token});

  final String token;

  @override
  ConsumerState<_GuestSeatingMapTab> createState() =>
      _GuestSeatingMapTabState();
}

class _GuestSeatingMapTabState extends ConsumerState<_GuestSeatingMapTab> {
  int _selectedReceptionIdx = 0;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final mapAsync = ref.watch(guestSeatingMapProvider(widget.token));
    return AsyncValueWidget<GuestSeatingMapResponse>(
      value: mapAsync,
      onRetry: () => ref.invalidate(guestSeatingMapProvider(widget.token)),
      data: (response) {
        if (!response.published || response.receptions.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Sơ đồ chỗ ngồi chưa được cô dâu chú rể công bố. Vui lòng quay lại gần ngày tiệc.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: ui.textMuted),
              ),
            ),
          );
        }

        final safeIdx = _selectedReceptionIdx < response.receptions.length
            ? _selectedReceptionIdx
            : 0;
        final reception = response.receptions[safeIdx];

        final movedSeats = reception.seats
            .where((s) => s.status != 'UNUSED' && s.movedFromPlannedTable)
            .toList();

        return Column(
          children: [
            if (movedSeats.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Container(
                  key: const Key('guest-map-table-moved-banner'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: ui.blueBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ui.blueText.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.compare_arrows_rounded,
                        size: 16,
                        color: ui.blueText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cập nhật chỗ ngồi: ${movedSeats.map((s) => '${s.plannedTableName} → ${s.tableName}').toSet().join(', ')}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ui.blueText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (response.receptions.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: response.receptions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final rec = response.receptions[idx];
                      final active = idx == safeIdx;
                      return ChoiceChip(
                        label: Text(
                          rec.receptionName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                active ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                        selected: active,
                        onSelected: (_) =>
                            setState(() => _selectedReceptionIdx = idx),
                      );
                    },
                  ),
                ),
              ),
            Expanded(
              child: GuestFloorMapCanvas(
                reception: reception,
                onRefresh: () =>
                    ref.invalidate(guestSeatingMapProvider(widget.token)),
              ),
            ),
          ],
        );
      },
    );
  }
}

enum _GuestGiftSubTab { gift, wishes }

class _GuestGiftAndWishesTab extends ConsumerStatefulWidget {
  const _GuestGiftAndWishesTab({
    required this.token,
    required this.detail,
  });

  final String token;
  final GuestInvitationDetail? detail;

  @override
  ConsumerState<_GuestGiftAndWishesTab> createState() =>
      _GuestGiftAndWishesTabState();
}

class _GuestGiftAndWishesTabState
    extends ConsumerState<_GuestGiftAndWishesTab> {
  _GuestGiftSubTab _subTab = _GuestGiftSubTab.gift;
  final _giftAmountController = TextEditingController(text: '1000000');
  final _giftNoteController = TextEditingController();
  final _vnd = NumberFormat.decimalPattern('vi_VN');
  bool _busyGift = false;

  @override
  void dispose() {
    _giftAmountController.dispose();
    _giftNoteController.dispose();
    super.dispose();
  }

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) {
      context.showSnackBar('Đã sao chép $label.');
    }
  }

  Future<void> _createGift(GuestGiftPageData page) async {
    final digits =
        _giftAmountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(digits) ?? 0;
    if (amount < 10000) {
      context.showSnackBar('Số tiền mừng tối thiểu 10.000 đ.', isError: true);
      return;
    }
    setState(() => _busyGift = true);
    try {
      final accountId = page.accounts.firstOrNull?.id;
      final created = await ref.read(guestRepositoryProvider).createGuestGift(
            token: widget.token,
            amount: amount,
            accountId:
                accountId != null && accountId.isNotEmpty ? accountId : null,
            message: _giftNoteController.text,
          );
      _giftNoteController.clear();
      ref.invalidate(guestGiftPageProvider(widget.token));
      if (mounted) {
        context.showSnackBar(
          'Đã tạo mã mừng cưới ${_vnd.format(amount)} đ${created.transferContent != null ? ' · ND: ${created.transferContent}' : ''}.',
        );
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busyGift = false);
    }
  }

  Future<void> _claimGift(String giftId) async {
    setState(() => _busyGift = true);
    try {
      await ref.read(guestRepositoryProvider).claimGuestGift(
            token: widget.token,
            giftId: giftId,
          );
      ref.invalidate(guestGiftPageProvider(widget.token));
      if (mounted) {
        context.showSnackBar('Đã báo chuyển khoản tới cô dâu chú rể.');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busyGift = false);
    }
  }

  Future<void> _openWishSheet(String slug) async {
    final nameCtrl =
        TextEditingController(text: widget.detail?.recipientName ?? '');
    final msgCtrl = TextEditingController();
    var busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) => UiBottomSheetShell(
          title: 'Gửi lời chúc lên sổ lưu bút',
          subtitle: 'Gửi những lời chúc tốt đẹp nhất đến cô dâu & chú rể.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Tên của bạn'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Lời chúc phúc',
                  hintText: 'Chúc hai bạn trăm năm hạnh phúc...',
                ),
              ),
              const SizedBox(height: 16),
              UiPrimaryButton(
                label: 'Gửi lời chúc',
                icon: Icons.favorite_outline_rounded,
                loading: busy,
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  final msg = msgCtrl.text.trim();
                  if (name.isEmpty || msg.isEmpty) {
                    context.showSnackBar(
                      'Hãy nhập tên và lời chúc.',
                      isError: true,
                    );
                    return;
                  }
                  setSheet(() => busy = true);
                  try {
                    await ref.read(guestRepositoryProvider).addWish(
                          slug: slug,
                          name: name,
                          message: msg,
                        );
                    ref.invalidate(guestWishesProvider(slug));
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      this.context.showSnackBar(
                            'Đã gửi lời chúc lên sổ lưu bút!',
                          );
                    }
                  } on AppFailure catch (f) {
                    if (context.mounted) {
                      context.showSnackBar(f.message, isError: true);
                    }
                    setSheet(() => busy = false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    msgCtrl.dispose();
  }

  Future<void> _showDeclareItemSheet() async {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final msgCtrl = TextEditingController();
    var busy = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheet) => UiBottomSheetShell(
          title: 'Khai báo quà hiện vật',
          subtitle:
              'Gửi trước hoặc mang đến sảnh tiệc (nhẫn vàng, bộ ấm trà, quà tặng...).',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên quà tặng *',
                  hintText: 'VD: 1 chỉ vàng SJC, Bộ chăn ga...',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số lượng'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: msgCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Lời chúc kèm theo (tùy chọn)',
                ),
              ),
              const SizedBox(height: 16),
              UiPrimaryButton(
                label: 'Gửi khai báo quà tặng',
                icon: Icons.card_giftcard_rounded,
                tone: UiButtonTone.brand,
                loading: busy,
                onPressed: () async {
                  final itemName = nameCtrl.text.trim();
                  if (itemName.isEmpty) {
                    context.showSnackBar(
                      'Vui lòng nhập tên quà tặng.',
                      isError: true,
                    );
                    return;
                  }
                  final qty = int.tryParse(qtyCtrl.text.trim()) ?? 1;
                  setSheet(() => busy = true);
                  try {
                    await ref.read(guestRepositoryProvider).declareGiftItem(
                          token: widget.token,
                          itemName: itemName,
                          quantity: qty,
                          message: msgCtrl.text.trim(),
                        );
                    ref.invalidate(guestGiftPageProvider(widget.token));
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    if (mounted) {
                      this.context.showSnackBar(
                            'Đã ghi nhận quà hiện vật của bạn!',
                          );
                    }
                  } on AppFailure catch (f) {
                    if (context.mounted) {
                      context.showSnackBar(f.message, isError: true);
                    }
                    setSheet(() => busy = false);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    qtyCtrl.dispose();
    msgCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final giftAsync = ref.watch(guestGiftPageProvider(widget.token));
    final slug = widget.detail?.weddingSlug;
    final wishesAsync = slug != null && slug.isNotEmpty
        ? ref.watch(guestWishesProvider(slug))
        : null;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: UiSegmentedControl<_GuestGiftSubTab>(
            selected: _subTab,
            items: const [
              (value: _GuestGiftSubTab.gift, label: 'Mừng cưới VietQR'),
              (value: _GuestGiftSubTab.wishes, label: 'Sổ lưu bút'),
            ],
            onChanged: (v) => setState(() => _subTab = v),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(guestGiftPageProvider(widget.token));
              if (slug != null && slug.isNotEmpty) {
                ref.invalidate(guestWishesProvider(slug));
              }
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_subTab == _GuestGiftSubTab.gift)
                  giftAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator.adaptive()),
                    ),
                    error: (_, _) => UiSectionCard(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Cô dâu chú rể chưa mở mục mừng cưới trực tuyến cho thiệp này.',
                        style: TextStyle(fontSize: 13, color: ui.textMuted),
                      ),
                    ),
                    data: (page) {
                      if (!page.qrEnabled || page.accounts.isEmpty) {
                        return UiSectionCard(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Mục mừng cưới VietQR hiện đang ẩn.',
                            style: TextStyle(fontSize: 13, color: ui.textMuted),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final acc in page.accounts)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: UiSectionCard(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      acc.label?.isNotEmpty == true
                                          ? '${acc.label} · ${acc.bankName}'
                                          : acc.bankName,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: ui.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${acc.accountName} · ${acc.accountNumber}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: ui.textSecondary,
                                        fontFeatures: AppUiTokens.tabularNums,
                                      ),
                                    ),
                                    if (acc.qrImageUrl != null &&
                                        acc.qrImageUrl!.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Center(
                                        child: Image.network(
                                          acc.qrImageUrl!,
                                          width: 184,
                                          height: 184,
                                          fit: BoxFit.contain,
                                          frameBuilder: (
                                            context,
                                            child,
                                            frame,
                                            wasSync,
                                          ) {
                                            if (wasSync || frame != null) {
                                              return Container(
                                                padding:
                                                    const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  border: Border.all(
                                                    color: ui.border,
                                                  ),
                                                ),
                                                child: child,
                                              );
                                            }
                                            return Container(
                                              width: 184,
                                              height: 184,
                                              decoration: BoxDecoration(
                                                color: ui.surfaceMuted,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: ui.border,
                                                ),
                                              ),
                                              alignment: Alignment.center,
                                              child:
                                                  const SizedBox(
                                                width: 22,
                                                height: 22,
                                                child: CircularProgressIndicator
                                                    .adaptive(
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                            );
                                          },
                                          errorBuilder: (_, _, _) => Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: ui.surfaceMuted,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: ui.border,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    color: ui.surface,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      10,
                                                    ),
                                                    border: Border.all(
                                                      color: ui.border,
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    Icons.qr_code_2_rounded,
                                                    size: 22,
                                                    color: ui.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        'Mã VietQR ngân hàng',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: ui.textPrimary,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        'Mở ảnh mã QR hoặc sao chép STK bên dưới.',
                                                        style: TextStyle(
                                                          fontSize: 11.5,
                                                          color: ui.textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                OutlinedButton(
                                                  onPressed: () {
                                                    final uri = Uri.tryParse(
                                                      acc.qrImageUrl!,
                                                    );
                                                    if (uri != null) {
                                                      launchUrl(
                                                        uri,
                                                        mode: LaunchMode
                                                            .externalApplication,
                                                      );
                                                    }
                                                  },
                                                  style:
                                                      OutlinedButton.styleFrom(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 7,
                                                    ),
                                                    minimumSize: Size.zero,
                                                    tapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,
                                                  ),
                                                  child: const Text(
                                                    'Xem QR',
                                                    style:
                                                        TextStyle(fontSize: 12),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: () => _copy(
                                              'số tài khoản',
                                              acc.accountNumber,
                                            ),
                                            icon: const Icon(
                                              Icons.copy_rounded,
                                              size: 15,
                                            ),
                                            label: const Text('Sao chép STK'),
                                          ),
                                        ),
                                        if (acc.transferContent != null &&
                                            acc.transferContent!.isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () => _copy(
                                                'nội dung CK',
                                                acc.transferContent!,
                                              ),
                                              icon: const Icon(
                                                Icons.notes_rounded,
                                                size: 15,
                                              ),
                                              label: const Text('Sao chép ND'),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          const UiSectionHeading('Tạo mã mừng cưới cá nhân hóa'),
                          const SizedBox(height: 8),
                          UiSectionCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: _giftAmountController,
                                  keyboardType: TextInputType.number,
                                  onChanged: (_) => setState(() {}),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: ui.textPrimary,
                                    fontFeatures: AppUiTokens.tabularNums,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Số tiền mừng (VNĐ)',
                                    helperText: () {
                                      final d = _giftAmountController.text
                                          .replaceAll(RegExp(r'[^0-9]'), '');
                                      final v = int.tryParse(d);
                                      return v != null && v > 0
                                          ? 'Hiển thị: ${_vnd.format(v)} đ'
                                          : null;
                                    }(),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  children: (page.suggestedAmounts.isNotEmpty
                                          ? page.suggestedAmounts
                                          : const [500000, 1000000, 2000000])
                                      .map(
                                        (v) => UiFilterPill(
                                          label: v >= 1000000
                                              ? '${v ~/ 1000000}tr'
                                              : '${v ~/ 1000}k',
                                          selected:
                                              _giftAmountController.text == '$v',
                                          onTap: () => setState(
                                            () => _giftAmountController.text =
                                                '$v',
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _giftNoteController,
                                  decoration: const InputDecoration(
                                    labelText: 'Lời chúc kèm theo (tùy chọn)',
                                  ),
                                ),
                                const SizedBox(height: 14),
                                UiPrimaryButton(
                                  label: 'Tạo mã chuyển khoản',
                                  icon: Icons.qr_code_rounded,
                                  tone: UiButtonTone.brand,
                                  loading: _busyGift,
                                  onPressed: () => _createGift(page),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: _showDeclareItemSheet,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: ui.textPrimary,
                                    side: BorderSide(color: ui.border),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 11,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.card_giftcard_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Hoặc khai báo quà hiện vật (Vàng / Quà tặng)',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (page.myGifts.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            UiSectionHeading(
                              'Lịch sử mừng cưới (${page.myGifts.length})',
                            ),
                            const SizedBox(height: 8),
                            UiSectionCard(
                              child: Column(
                                children: [
                                  for (var i = 0;
                                      i < page.myGifts.length;
                                      i++) ...[
                                    if (i > 0)
                                      Divider(height: 1, color: ui.divider),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 11,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  page.myGifts[i].amount != null
                                                      ? '${_vnd.format(page.myGifts[i].amount)} đ'
                                                      : (page.myGifts[i]
                                                              .itemName ??
                                                          'Quà mừng'),
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: ui.textPrimary,
                                                    fontFeatures:
                                                        AppUiTokens.tabularNums,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Builder(
                                                  builder: (_) {
                                                    final st = page
                                                        .myGifts[i].status
                                                        .toUpperCase();
                                                    final (label, bg, fg) =
                                                        switch (st) {
                                                      'CONFIRMED' ||
                                                      'VERIFIED' =>
                                                        (
                                                          'Đã xác nhận',
                                                          ui.emeraldBg,
                                                          ui.emeraldText,
                                                        ),
                                                      'CLAIMED' => (
                                                          'Đã báo chuyển khoản',
                                                          ui.blueBg,
                                                          ui.blueText,
                                                        ),
                                                      'CANCELLED' => (
                                                          'Đã hủy',
                                                          ui.redBg,
                                                          ui.redText,
                                                        ),
                                                      _ => (
                                                          'Chờ chuyển khoản',
                                                          ui.amberBg,
                                                          ui.amberText,
                                                        ),
                                                    };
                                                    return UiStatusPill(
                                                      text: label,
                                                      background: bg,
                                                      foreground: fg,
                                                    );
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (page.myGifts[i].status ==
                                              'PENDING')
                                            UiPrimaryButton(
                                              label: 'Đã CK',
                                              compact: true,
                                              onPressed: _busyGift
                                                  ? null
                                                  : () => _claimGift(
                                                        page.myGifts[i].id,
                                                      ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  )
                else ...[
                  if (slug != null && slug.isNotEmpty) ...[
                    UiDashedActionButton(
                      icon: Icons.favorite_outline_rounded,
                      label: '+ Gửi lời chúc mừng lên sổ lưu bút',
                      onPressed: () => _openWishSheet(slug),
                    ),
                    const SizedBox(height: 14),
                    if (wishesAsync != null)
                      AsyncValueWidget<List<GuestStoryWish>>(
                        value: wishesAsync,
                        onRetry: () => ref.invalidate(guestWishesProvider(slug)),
                        data: (wishes) => wishes.isEmpty
                            ? const UiEmptyStateCard(
                                icon: Icons.favorite_outline_rounded,
                                title: 'Sổ lưu bút đang chờ lời chúc đầu tiên',
                                subtitle:
                                    'Hãy gửi vài dòng chúc phúc để lưu giữ kỷ niệm cho cô dâu & chú rể.',
                              )
                            : Column(
                                children: [
                                  for (var i = 0; i < wishes.length; i++) ...[
                                    if (i > 0) const SizedBox(height: 10),
                                    UiSectionCard(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                width: 28,
                                                height: 28,
                                                decoration: BoxDecoration(
                                                  color: ui.roseTintBg,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons.favorite_rounded,
                                                  size: 13,
                                                  color: ui.roseAccent,
                                                ),
                                              ),
                                              const SizedBox(width: 9),
                                              Expanded(
                                                child: Text(
                                                  wishes[i].name,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: ui.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '"${wishes[i].message}"',
                                            style: editorialTextStyle(
                                              context,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w400,
                                              fontStyle: FontStyle.italic,
                                              color: ui.textSecondary,
                                              height: 1.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                      ),
                  ] else
                    UiSectionCard(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Sổ lưu bút chưa sẵn sàng cho thiệp này.',
                        style: TextStyle(fontSize: 12.5, color: ui.textMuted),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RsvpChoiceRow extends StatelessWidget {
  const _RsvpChoiceRow({
    required this.selected,
    required this.onChanged,
  });

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final options = [
      (
        value: 'ATTENDING',
        label: 'Sẽ đi',
        icon: Icons.check_circle_rounded,
        activeBg: ui.emeraldBg,
        activeBorder: ui.emeraldBorder,
        activeFg: ui.emeraldText,
      ),
      (
        value: 'MAYBE',
        label: 'Phân vân',
        icon: Icons.help_rounded,
        activeBg: ui.amberBg,
        activeBorder: ui.amberBorder,
        activeFg: ui.amberText,
      ),
      (
        value: 'DECLINED',
        label: 'Không đi',
        icon: Icons.cancel_rounded,
        activeBg: ui.redBg,
        activeBorder: ui.redBorder,
        activeFg: ui.redText,
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Builder(
              builder: (_) {
                final opt = options[i];
                final isSelected = opt.value == selected;
                return Material(
                  color: isSelected ? opt.activeBg : ui.surfaceMuted,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? opt.activeBorder : ui.border,
                      width: isSelected ? 1.4 : 1,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(opt.value);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 6,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            opt.icon,
                            size: 15,
                            color: isSelected ? opt.activeFg : ui.textMuted,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              opt.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color:
                                    isSelected ? opt.activeFg : ui.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
