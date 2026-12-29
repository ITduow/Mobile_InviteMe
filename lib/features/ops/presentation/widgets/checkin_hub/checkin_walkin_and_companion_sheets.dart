import 'package:flutter/material.dart';

import '../../../../../core/services/qr_scanner_service.dart';
import '../../../../../core/utils/vietnamese_text.dart';
import '../../../domain/ops_models.dart';
import 'checkin_hub_palette.dart';

final class WalkInDraft {
  const WalkInDraft({
    required this.name,
    required this.peopleCount,
    required this.note,
    required this.confirmDifferentPerson,
  });

  final String name;
  final int peopleCount;
  final String note;
  final bool confirmDifferentPerson;
}

final class CompanionDraft {
  const CompanionDraft({
    required this.name,
    required this.note,
  });

  final String name;
  final String note;
}

/// Bottom Sheet: Add Walk-in Guest (1:1 prototype with duplicate detection & 1/2/3/4 chips).
Future<WalkInDraft?> showCheckInWalkInSheet({
  required BuildContext context,
  required List<OpsSeatingPlaceItem> existingPlaces,
}) {
  return showModalBottomSheet<WalkInDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _WalkInSheetBody(existingPlaces: existingPlaces),
  );
}

class _WalkInSheetBody extends StatefulWidget {
  const _WalkInSheetBody({required this.existingPlaces});

  final List<OpsSeatingPlaceItem> existingPlaces;

  @override
  State<_WalkInSheetBody> createState() => _WalkInSheetBodyState();
}

class _WalkInSheetBodyState extends State<_WalkInSheetBody> {
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  int _count = 1;
  OpsSeatingPlaceItem? _duplicateMatch;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _submit({bool force = false}) {
    final rawName = _nameCtrl.text.trim();
    if (rawName.isNotEmpty && !force) {
      final norm = removeDiacritics(rawName);
      final dup = widget.existingPlaces
          .where((p) => removeDiacritics(p.personName) == norm)
          .firstOrNull;
      if (dup != null) {
        setState(() => _duplicateMatch = dup);
        return;
      }
    }
    final existingWalkIns =
        widget.existingPlaces.where((p) => p.isWalkIn).length;
    final resolvedName =
        rawName.isNotEmpty ? rawName : 'Khách vãng lai ${existingWalkIns + 1}';
    Navigator.of(context).pop(
      WalkInDraft(
        name: resolvedName,
        peopleCount: _count,
        note: _noteCtrl.text.trim(),
        confirmDifferentPerson: force,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: CheckInHubPalette.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thêm khách vãng lai',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: CheckInHubPalette.gray900,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Tạo nhanh bản ghi khách và chọn bàn ngay sau đó.',
                          style: TextStyle(
                            fontSize: 12,
                            color: CheckInHubPalette.gray500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: CheckInHubPalette.gray400,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Tên khách / đại diện (tùy chọn)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: CheckInHubPalette.gray700,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                onChanged: (_) {
                  if (_duplicateMatch != null) {
                    setState(() => _duplicateMatch = null);
                  }
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Để trống sẽ tự sinh: Khách vãng lai 1...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: CheckInHubPalette.gray400,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray200,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                ),
              ),
              if (_duplicateMatch != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CheckInHubPalette.amber50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: CheckInHubPalette.amber200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '"${_duplicateMatch!.personName}" đã có trong danh sách (${_duplicateMatch!.groupName}).',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: CheckInHubPalette.amber800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => _submit(force: true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CheckInHubPalette.amber600,
                          foregroundColor: CheckInHubPalette.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Vẫn tạo khách mới',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Số lượng người',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: CheckInHubPalette.gray700,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var n = 1; n <= 4; n++) ...[
                    if (n > 1) const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _count = n),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _count == n
                                ? CheckInHubPalette.gray900
                                : CheckInHubPalette.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _count == n
                                  ? CheckInHubPalette.gray900
                                  : CheckInHubPalette.gray200,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$n',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _count == n
                                  ? CheckInHubPalette.white
                                  : CheckInHubPalette.gray700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Ghi chú ăn uống / dị ứng (tùy chọn)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: CheckInHubPalette.gray700,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Ví dụ: Ăn chay, dị ứng hải sản...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: CheckInHubPalette.gray400,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray200,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => _submit(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: CheckInHubPalette.gray900,
                  foregroundColor: CheckInHubPalette.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Tiếp tục chọn bàn & ghế',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom Sheet: Add Companion (+1) to the currently viewed family group.
Future<CompanionDraft?> showCheckInCompanionSheet({
  required BuildContext context,
  required String groupName,
}) {
  return showModalBottomSheet<CompanionDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CompanionSheetBody(groupName: groupName),
  );
}

class _CompanionSheetBody extends StatefulWidget {
  const _CompanionSheetBody({required this.groupName});

  final String groupName;

  @override
  State<_CompanionSheetBody> createState() => _CompanionSheetBodyState();
}

class _CompanionSheetBodyState extends State<_CompanionSheetBody> {
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: CheckInHubPalette.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Thêm người đi kèm (+1)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: CheckInHubPalette.gray900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Thêm vào nhóm "${widget.groupName}" và gợi ý bàn cùng gia đình.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: CheckInHubPalette.gray500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: CheckInHubPalette.gray400,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Tên người đi kèm (tùy chọn)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: CheckInHubPalette.gray700,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Để trống tự sinh: ${widget.groupName} - người +1',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: CheckInHubPalette.gray400,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray200,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Ghi chú ăn uống (tùy chọn)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: CheckInHubPalette.gray700,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _noteCtrl,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Ví dụ: Ghế trẻ em, ăn chay...',
                  hintStyle: const TextStyle(
                    fontSize: 13,
                    color: CheckInHubPalette.gray400,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray200,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: CheckInHubPalette.gray900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  final raw = _nameCtrl.text.trim();
                  Navigator.of(context).pop(
                    CompanionDraft(
                      name: raw.isNotEmpty
                          ? raw
                          : '${widget.groupName} - người +1',
                      note: _noteCtrl.text.trim(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: CheckInHubPalette.gray900,
                  foregroundColor: CheckInHubPalette.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Thêm & chọn bàn',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom Sheet for QR code / ticket lookup from the "Quét QR" header button.
Future<String?> showCheckInQrLookupSheet(
  BuildContext context, {
  Future<QrScanResult> Function()? onScanCamera,
}) {
  final ctrl = TextEditingController();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
      return Container(
        decoration: const BoxDecoration(
          color: CheckInHubPalette.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, bottomInset + 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Quét / Tra cứu mã QR vé mời',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: CheckInHubPalette.gray900,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Dán mã QR hoặc đường link thiệp để mở ngay nhóm khách.',
                            style: TextStyle(
                              fontSize: 12,
                              color: CheckInHubPalette.gray500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: CheckInHubPalette.gray400,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: ctrl,
                  autofocus: onScanCamera == null,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) {
                    if (v.trim().isNotEmpty) Navigator.of(ctx).pop(v.trim());
                  },
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.qr_code_scanner_rounded),
                    hintText: 'Nhập mã vé hoặc link thiệp...',
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: CheckInHubPalette.gray200,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: CheckInHubPalette.gray900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () {
                    final v = ctrl.text.trim();
                    if (v.isNotEmpty) Navigator.of(ctx).pop(v);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CheckInHubPalette.gray900,
                    foregroundColor: CheckInHubPalette.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Mở nhóm khách',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
                if (onScanCamera != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final result = await onScanCamera();
                      if (!ctx.mounted) return;
                      if (result.status == QrScanStatus.scanned &&
                          result.rawValue != null &&
                          result.rawValue!.isNotEmpty) {
                        Navigator.of(ctx).pop(result.rawValue);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CheckInHubPalette.gray900,
                      side: const BorderSide(color: CheckInHubPalette.gray200),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.photo_camera_outlined, size: 17),
                    label: const Text(
                      'Mở camera quét QR',
                      style:
                          TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  ).whenComplete(ctrl.dispose);
}
