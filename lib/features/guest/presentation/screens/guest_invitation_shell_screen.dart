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
