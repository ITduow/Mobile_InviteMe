import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
            label: 'Sơ đồ bàn',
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(guestInvitationProvider(token));
    return AsyncValueWidget<GuestInvitationDetail>(
      value: detailAsync,
      onRetry: () => ref.invalidate(guestInvitationProvider(token)),
      data: (detail) => ListView(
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
                  if (detail.startsAt != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.schedule_rounded),
                      title: const Text('Thời gian'),
                      subtitle: Text(detail.startsAt!),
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
                      detail.venueName != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: () => _openMaps(detail),
                      icon: const Icon(Icons.directions_rounded),
                      label: const Text('Mở chỉ đường Google Maps'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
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
  String _status = 'ATTENDING';
  int _partySize = 1;
  final _noteController = TextEditingController();
  bool _initialized = false;
  bool _submitting = false;
  String? _feedback;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit(GuestRsvpData current) async {
    setState(() {
      _submitting = true;
      _feedback = null;
    });
    try {
      await ref.read(guestRepositoryProvider).submitRsvp(
            token: widget.token,
            expectedVersion: current.version,
            status: _status,
            partySize: _partySize,
            note: _noteController.text,
            isUpdate: current.hasResponded,
          );
      ref.invalidate(guestRsvpProvider(widget.token));
      ref.invalidate(guestSeatingMapProvider(widget.token));
      if (mounted) {
        setState(() {
          _feedback = 'Cảm ơn bạn đã xác nhận tham dự!';
        });
      }
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _feedback = failure.message);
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
          _status = data.status == 'PENDING' ? 'ATTENDING' : data.status;
          _partySize = data.confirmedPartySize > 0
              ? data.confirmedPartySize
              : data.expectedPeople;
          _noteController.text = data.note ?? '';
        }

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
                        child: const Text(
                          'Yêu cầu thêm người đi cùng của bạn đã được chuyển tới cô dâu chú rể xem xét.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'ATTENDING',
                          label: Text('Sẽ đi'),
                          icon: Icon(Icons.check_circle_outline_rounded),
                        ),
                        ButtonSegment(
                          value: 'MAYBE',
                          label: Text('Phân vân'),
                          icon: Icon(Icons.help_outline_rounded),
                        ),
                        ButtonSegment(
                          value: 'DECLINED',
                          label: Text('Không đi'),
                          icon: Icon(Icons.cancel_outlined),
                        ),
                      ],
                      selected: {_status},
                      onSelectionChanged: data.isLocked
                          ? null
                          : (set) => setState(() => _status = set.first),
                    ),
                    if (_status != 'DECLINED') ...[
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Tổng số người đi cùng (gồm bạn)'),
                          Row(
                            children: [
                              IconButton.outlined(
                                onPressed: data.isLocked || _partySize <= 1
                                    ? null
                                    : () => setState(() => _partySize--),
                                icon: const Icon(Icons.remove_rounded),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                ),
                                child: Text(
                                  '$_partySize',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ),
                              IconButton.outlined(
                                onPressed: data.isLocked || _partySize >= 12
                                    ? null
                                    : () => setState(() => _partySize++),
                                icon: const Icon(Icons.add_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _noteController,
                      enabled: !data.isLocked,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Lời nhắn / Ghi chú ăn chay, trẻ em',
                        hintText: 'VD: Gia đình có 1 bé nhỏ, 1 suất ăn chay...',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (_feedback != null) ...[
                      Text(
                        _feedback!,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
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
