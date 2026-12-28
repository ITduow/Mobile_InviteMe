import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../shared/widgets/async_value_widget.dart';
import '../../domain/entities/guest_models.dart';
import '../providers/guest_providers.dart';
import '../widgets/guest_floor_map_canvas.dart';

class GuestInvitationShellScreen extends ConsumerStatefulWidget {
  const GuestInvitationShellScreen({
    super.key,
    required this.token,
  });

  final String token;

  @override
  ConsumerState<GuestInvitationShellScreen> createState() =>
      _GuestInvitationShellScreenState();
}

class _GuestInvitationShellScreenState
    extends ConsumerState<GuestInvitationShellScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final invitationAsync = ref.watch(guestInvitationProvider(widget.token));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          invitationAsync.valueOrNull?.weddingTitle ?? 'Thiệp mời đám cưới',
        ),
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _InvitationOverviewTab(token: widget.token),
          _GuestRsvpTab(token: widget.token),
          _GuestQrTicketTab(token: widget.token),
          _GuestSeatingMapTab(token: widget.token),
          _GuestGiftAndWishesTab(
            token: widget.token,
            detail: invitationAsync.valueOrNull,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.mail_outline_rounded),
            selectedIcon: Icon(Icons.mail_rounded),
            label: 'Thiệp mời',
          ),
          NavigationDestination(
            icon: Icon(Icons.how_to_reg_outlined),
            selectedIcon: Icon(Icons.how_to_reg_rounded),
            label: 'RSVP',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_rounded),
            label: 'Vé QR',
          ),
          NavigationDestination(
            icon: Icon(Icons.table_restaurant_outlined),
            selectedIcon: Icon(Icons.table_restaurant_rounded),
            label: 'Sơ đồ',
          ),
          NavigationDestination(
            icon: Icon(Icons.card_giftcard_outlined),
            selectedIcon: Icon(Icons.card_giftcard_rounded),
            label: 'Lưu bút',
          ),
        ],
      ),
    );
  }
}

class _InvitationOverviewTab extends ConsumerWidget {
  const _InvitationOverviewTab({required this.token});

  final String token;

  Future<void> _openMaps(GuestInvitationDetail detail) async {
    final raw = detail.mapUrl ??
        (detail.venueAddress ?? detail.venueName ?? '');
    if (raw.trim().isEmpty) return;
    final uri = raw.startsWith('http')
        ? Uri.tryParse(raw)
        : Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': raw});
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _addToGoogleCalendar(GuestInvitationDetail detail) async {
    final start = detail.startsAt != null
        ? DateTime.tryParse(detail.startsAt!)?.toUtc()
        : null;
    if (start == null) return;
    final end = start.add(const Duration(hours: 3));
    String fmt(DateTime dt) =>
        '${dt.year.toString().padLeft(4, '0')}'
        '${dt.month.toString().padLeft(2, '0')}'
        '${dt.day.toString().padLeft(2, '0')}T'
        '${dt.hour.toString().padLeft(2, '0')}'
        '${dt.minute.toString().padLeft(2, '0')}'
        '${dt.second.toString().padLeft(2, '0')}Z';

    final location = [
      if (detail.venueName != null && detail.venueName!.isNotEmpty)
        detail.venueName!,
      if (detail.venueAddress != null && detail.venueAddress!.isNotEmpty)
        detail.venueAddress!,
    ].join(' - ');

    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': detail.receptionName?.isNotEmpty == true
          ? '${detail.weddingTitle} · ${detail.receptionName}'
          : detail.weddingTitle,
      'dates': '${fmt(start)}/${fmt(end)}',
      if (location.isNotEmpty) 'location': location,
      'details': 'Thiệp mời gửi tới ${detail.addressedName} (InviteMe).',
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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
    final detailAsync = ref.watch(guestInvitationProvider(token));
    return AsyncValueWidget<GuestInvitationDetail>(
      value: detailAsync,
      onRetry: () => ref.invalidate(guestInvitationProvider(token)),
      data: (detail) {
        final parsedStart = detail.startsAt != null
            ? DateTime.tryParse(detail.startsAt!)?.toLocal()
            : null;
        final countdown = _countdownLabel(parsedStart);
        final formattedStart = parsedStart != null
            ? DateFormat('HH:mm · dd/MM/yyyy').format(parsedStart)
            : detail.startsAt;

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Card(
              color: AppColors.brideSoft,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      size: 40,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Trân trọng kính mời',
                      style: context.textTheme.labelLarge?.copyWith(
                        color: AppColors.primary,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      detail.addressedName,
                      textAlign: TextAlign.center,
                      style: context.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      detail.greeting ??
                          'Sự hiện diện của bạn là niềm vinh hạnh lớn của gia đình hai bên trong ngày trọng đại.',
                      textAlign: TextAlign.center,
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            if (countdown != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Card(
                color: AppColors.groomSoft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.hourglass_top_rounded,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          countdown,
                          style: context.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      detail.receptionName ?? 'Thông tin buổi tiệc',
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (formattedStart != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.schedule_rounded),
                        title: const Text('Thời gian'),
                        subtitle: Text(formattedStart),
                      ),
                    if (detail.venueName != null || detail.venueAddress != null)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(detail.venueName ?? 'Địa điểm tổ chức'),
                        subtitle: detail.venueAddress != null
                            ? Text(detail.venueAddress!)
                            : null,
                      ),
                    if (detail.mapUrl != null ||
                        detail.venueAddress != null ||
                        detail.venueName != null ||
                        parsedStart != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (detail.mapUrl != null ||
                              detail.venueAddress != null ||
                              detail.venueName != null)
                            OutlinedButton.icon(
                              onPressed: () => _openMaps(detail),
                              icon: const Icon(Icons.directions_rounded),
                              label: const Text('Chỉ đường'),
                            ),
                          if (parsedStart != null)
                            FilledButton.tonalIcon(
                              onPressed: () => _addToGoogleCalendar(detail),
                              icon: const Icon(Icons.event_available_rounded),
                              label: const Text('Thêm vào lịch'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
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
        _memberDecisions[p.id] = (raw == 'ATTENDING' ||
                raw == 'MAYBE' ||
                raw == 'DECLINED')
            ? raw
            : (data.status == 'DECLINED'
                ? 'DECLINED'
                : data.status == 'MAYBE'
                    ? 'MAYBE'
                    : 'ATTENDING');
      }
    } else {
      final fallbackStatus = data.status == 'PENDING' ? 'ATTENDING' : data.status;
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

    final hasAttendingOrMaybe =
        attendees.any((a) => a.decision == 'ATTENDING' || a.decision == 'MAYBE');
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
    final partySize = yesCount > 0 ? yesCount : (maybeCount > 0 ? maybeCount : 1);

    setState(() {
      _submitting = true;
      _feedback = null;
      _feedbackIsError = false;
    });
    try {
      final result = await ref.read(guestRepositoryProvider).submitRsvp(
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
    final rsvpAsync = ref.watch(guestRsvpProvider(widget.token));
    return AsyncValueWidget<GuestRsvpData>(
      value: rsvpAsync,
      onRetry: () => ref.invalidate(guestRsvpProvider(widget.token)),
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
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Xác nhận tham dự (RSVP)',
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Số suất được mời: ${data.expectedPeople} người',
                      style: context.textTheme.bodySmall,
                    ),
                    if (data.pendingApproval) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Text(
                          data.pendingExtraNames.isNotEmpty
                              ? 'Đang chờ cô dâu chú rể duyệt người đi cùng: ${data.pendingExtraNames.join(", ")}.'
                              : 'Yêu cầu thêm người đi cùng của bạn đã được chuyển tới cô dâu chú rể xem xét.',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Thành viên trong thiệp mời',
                      style: context.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ...primaryRows.map((row) {
                      final selected = _memberDecisions[row.id] ?? 'ATTENDING';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              row.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                  value: 'ATTENDING',
                                  label: Text('Sẽ đi'),
                                ),
                                ButtonSegment(
                                  value: 'MAYBE',
                                  label: Text('Phân vân'),
                                ),
                                ButtonSegment(
                                  value: 'DECLINED',
                                  label: Text('Không đi'),
                                ),
                              ],
                              selected: {selected},
                              onSelectionChanged: data.isLocked
                                  ? null
                                  : (set) => setState(
                                        () =>
                                            _memberDecisions[row.id] = set.first,
                                      ),
                            ),
                          ],
                        ),
                      );
                    }),
                    if (anyComing) ...[
                      const Divider(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Người đi cùng thêm',
                              style: context.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!data.isLocked && data.allowExtraSlotRequests)
                            TextButton.icon(
                              onPressed: _extraControllers.length >= 10
                                  ? null
                                  : _addCompanionRow,
                              icon: const Icon(Icons.person_add_alt_1_rounded,
                                  size: 18),
                              label: const Text('Thêm người'),
                            ),
                        ],
                      ),
                      if (!data.allowExtraSlotRequests)
                        Text(
                          'Cô dâu chú rể không mở đăng ký thêm người đi cùng cho buổi tiệc này.',
                          style: context.textTheme.bodySmall,
                        )
                      else if (data.autoApproveExtraRemaining > 0)
                        Text(
                          'Có thể thêm tối đa ${data.autoApproveExtraRemaining} người đi cùng được tự động xác nhận ngay.',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                      if (willNeedApproval && data.allowExtraSlotRequests) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.brideSoft,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusSm),
                          ),
                          child: const Text(
                            'Số lượng người đi cùng vượt định mức tự duyệt — yêu cầu sẽ được gửi tới cô dâu chú rể để sắp xếp bàn chu đáo hơn.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      for (var i = 0; i < _extraControllers.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _extraControllers[i],
                                  enabled: !data.isLocked,
                                  decoration: InputDecoration(
                                    isDense: true,
                                    labelText: 'Họ tên người đi cùng #${i + 1}',
                                    hintText: 'VD: Nguyễn Thị Bình',
                                  ),
                                ),
                              ),
                              if (!data.isLocked)
                                IconButton(
                                  tooltip: 'Xóa',
                                  onPressed: () => _removeCompanionRow(i),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _dietaryController,
                      enabled: !data.isLocked,
                      decoration: const InputDecoration(
                        labelText: 'Chế độ ăn / dị ứng (tùy chọn)',
                        hintText: 'VD: 1 suất ăn chay, dị ứng hải sản...',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _noteController,
                      enabled: !data.isLocked,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Lời nhắn tới cô dâu chú rể',
                        hintText: 'VD: Gia đình có 1 bé nhỏ, cần ghế trẻ em...',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (_feedback != null) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: _feedbackIsError
                              ? AppColors.error.withValues(alpha: 0.1)
                              : AppColors.success.withValues(alpha: 0.1),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusSm),
                        ),
                        child: Text(
                          _feedback!,
                          style: TextStyle(
                            color: _feedbackIsError
                                ? AppColors.error
                                : AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    FilledButton(
                      onPressed:
                          data.isLocked || _submitting ? null : () => _submit(data),
                      child: Text(
                        data.isLocked
                            ? 'RSVP đã khóa'
                            : _submitting
                                ? 'Đang gửi...'
                                : 'Gửi xác nhận',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _GuestQrTicketTab extends ConsumerWidget {
  const _GuestQrTicketTab({required this.token});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qrAsync = ref.watch(guestQrBytesProvider(token));
    final mapAsync = ref.watch(guestSeatingMapProvider(token));
    final primarySeat = mapAsync.valueOrNull?.receptions
        .expand((r) => r.seats)
        .where((s) => s.status != 'UNUSED' && s.tableName != null)
        .firstOrNull;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Text(
                  'Vé QR Check-in ngày tiệc',
                  style: context.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Đưa mã này cho lễ tân khi tới sảnh để check-in nhanh và xem vị trí bàn ngồi.',
                  textAlign: TextAlign.center,
                  style: context.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 240,
                  width: 240,
                  child: AsyncValueWidget(
                    value: qrAsync,
                    onRetry: () => ref.invalidate(guestQrBytesProvider(token)),
                    data: (bytes) => Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(color: AppColors.brideBorder),
                      ),
                      child: Image.memory(bytes, fit: BoxFit.contain),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (primarySeat != null)
                  Chip(
                    avatar: const Icon(
                      Icons.table_restaurant_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    label: Text(
                      '${primarySeat.tableName}'
                      '${primarySeat.seatNumber != null ? ' · Ghế #${primarySeat.seatNumber}' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GuestSeatingMapTab extends ConsumerWidget {
  const _GuestSeatingMapTab({required this.token});

  final String token;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mapAsync = ref.watch(guestSeatingMapProvider(token));
    return AsyncValueWidget<GuestSeatingMapResponse>(
      value: mapAsync,
      onRetry: () => ref.invalidate(guestSeatingMapProvider(token)),
      data: (response) {
        if (!response.published || response.receptions.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Sơ đồ chỗ ngồi chưa được cô dâu chú rể công bố. Vui lòng quay lại gần ngày tiệc.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final reception = response.receptions.first;
        return GuestFloorMapCanvas(reception: reception);
      },
    );
  }
}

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
  final _wishNameController = TextEditingController();
  final _wishMessageController = TextEditingController();
  final _giftAmountController = TextEditingController(text: '1000000');
  final _giftNoteController = TextEditingController();
  final _vnd = NumberFormat.decimalPattern('vi_VN');
  bool _busyWish = false;
  bool _busyGift = false;

  @override
  void initState() {
    super.initState();
    _wishNameController.text = widget.detail?.recipientName ?? '';
  }

  @override
  void dispose() {
    _wishNameController.dispose();
    _wishMessageController.dispose();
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

  Future<void> _createAndClaimGift(GuestGiftPageData page) async {
    final digits = _giftAmountController.text.replaceAll(RegExp(r'[^0-9]'), '');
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
            accountId: accountId != null && accountId.isNotEmpty
                ? accountId
                : null,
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

  Future<void> _submitWish(String slug) async {
    final name = _wishNameController.text.trim();
    final msg = _wishMessageController.text.trim();
    if (name.isEmpty || msg.isEmpty) {
      context.showSnackBar('Hãy nhập tên và lời chúc.', isError: true);
      return;
    }
    setState(() => _busyWish = true);
    try {
      await ref.read(guestRepositoryProvider).addWish(
            slug: slug,
            name: name,
            message: msg,
          );
      _wishMessageController.clear();
      ref.invalidate(guestWishesProvider(slug));
      if (mounted) {
        context.showSnackBar('Đã gửi lời chúc lên sổ lưu bút!');
      }
    } on AppFailure catch (f) {
      if (mounted) context.showSnackBar(f.message, isError: true);
    } finally {
      if (mounted) setState(() => _busyWish = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final giftAsync = ref.watch(guestGiftPageProvider(widget.token));
    final slug = widget.detail?.weddingSlug;
    final wishesAsync = slug != null && slug.isNotEmpty
        ? ref.watch(guestWishesProvider(slug))
        : null;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(guestGiftPageProvider(widget.token));
        if (slug != null && slug.isNotEmpty) {
          ref.invalidate(guestWishesProvider(slug));
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            'Mừng cưới VietQR',
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          giftAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Center(child: CircularProgressIndicator.adaptive()),
            ),
            error: (_, _) => const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'Cô dâu chú rể chưa mở mục mừng cưới trực tuyến cho thiệp này.',
                ),
              ),
            ),
            data: (page) {
              if (!page.qrEnabled || page.accounts.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Text('Mục mừng cưới VietQR hiện đang ẩn.'),
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...page.accounts.map(
                    (acc) => Card(
                      color: AppColors.brideSoft,
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              acc.label?.isNotEmpty == true
                                  ? '${acc.label} · ${acc.bankName}'
                                  : acc.bankName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text('${acc.accountName} · ${acc.accountNumber}'),
                            if (acc.qrImageUrl != null &&
                                acc.qrImageUrl!.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.sm),
                              Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    acc.qrImageUrl!,
                                    width: 180,
                                    height: 180,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const SizedBox(),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.xs,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _copy('số tài khoản', acc.accountNumber),
                                  icon: const Icon(Icons.copy_rounded, size: 16),
                                  label: const Text('Sao chép STK'),
                                ),
                                if (acc.transferContent != null &&
                                    acc.transferContent!.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: () => _copy(
                                      'nội dung CK',
                                      acc.transferContent!,
                                    ),
                                    icon:
                                        const Icon(Icons.notes_rounded, size: 16),
                                    label: const Text('Sao chép ND'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Tạo mã mừng cưới cá nhân hóa',
                            style: context.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            controller: _giftAmountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Số tiền mừng (VNĐ)',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            children: (page.suggestedAmounts.isNotEmpty
                                    ? page.suggestedAmounts
                                    : const [500000, 1000000, 2000000])
                                .map(
                                  (v) => ActionChip(
                                    label: Text('${v ~/ 1000}k'),
                                    onPressed: () =>
                                        _giftAmountController.text = '$v',
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          TextField(
                            controller: _giftNoteController,
                            decoration: const InputDecoration(
                              labelText: 'Lời chúc kèm theo (tùy chọn)',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          FilledButton.icon(
                            onPressed: _busyGift
                                ? null
                                : () => _createAndClaimGift(page),
                            icon: const Icon(Icons.qr_code_rounded),
                            label: const Text('Tạo mã chuyển khoản'),
                          ),
                          if (page.myGifts.isNotEmpty) ...[
                            const Divider(height: 24),
                            ...page.myGifts.map(
                              (g) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  g.amount != null
                                      ? '${_vnd.format(g.amount)} đ'
                                      : (g.itemName ?? 'Quà mừng'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${g.status}${g.transferContent != null ? ' · ${g.transferContent}' : ''}',
                                ),
                                trailing: g.status == 'PENDING'
                                    ? TextButton(
                                        onPressed: _busyGift
                                            ? null
                                            : () => _claimGift(g.id),
                                        child: const Text('Đã chuyển'),
                                      )
                                    : const Icon(
                                        Icons.check_circle_rounded,
                                        color: AppColors.success,
                                        size: 18,
                                      ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Sổ lưu bút chúc phúc',
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (slug == null || slug.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text('Thiệp này chưa bật sổ lưu bút công khai.'),
              ),
            )
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _wishNameController,
                      decoration: const InputDecoration(
                        labelText: 'Tên của bạn',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: _wishMessageController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Lời chúc gửi cô dâu chú rể',
                        hintText: 'Chúc hai bạn trăm năm hạnh phúc...',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton.icon(
                      onPressed: _busyWish ? null : () => _submitWish(slug),
                      icon: const Icon(Icons.favorite_rounded),
                      label: Text(_busyWish ? 'Đang gửi...' : 'Gửi lời chúc'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (wishesAsync != null)
              AsyncValueWidget<List<GuestStoryWish>>(
                value: wishesAsync,
                onRetry: () => ref.invalidate(guestWishesProvider(slug)),
                data: (wishes) {
                  if (wishes.isEmpty) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: Text('Hãy là người đầu tiên gửi lời chúc!'),
                      ),
                    );
                  }
                  return Column(
                    children: wishes
                        .map(
                          (w) => Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: AppColors.brideSoft,
                                foregroundColor: AppColors.primary,
                                child: Icon(Icons.favorite_border_rounded,
                                    size: 18),
                              ),
                              title: Text(
                                w.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(w.message),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}
