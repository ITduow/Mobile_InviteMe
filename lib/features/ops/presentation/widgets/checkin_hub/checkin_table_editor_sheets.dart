import 'package:flutter/material.dart';

import '../../../../../shared/ui/app_ui_components.dart';
import '../../../../../shared/ui/app_ui_tokens.dart';
import '../../../domain/ops_models.dart';

final class CreateTableDraft {
  const CreateTableDraft({
    required this.isReserve,
    required this.name,
    required this.capacity,
    this.side,
    this.reason,
  });

  final bool isReserve;
  final String name;
  final int capacity;
  final String? side;
  final String? reason;
}

final class EditTableDraft {
  const EditTableDraft({
    required this.name,
    required this.capacity,
    required this.side,
  });

  final String name;
  final int capacity;
  final String? side;
}

final class MergeTablesDraft {
  const MergeTablesDraft({
    required this.targetTable,
    required this.arrivedOnly,
  });

  final OpsSeatingTable targetTable;
  final bool arrivedOnly;
}

Future<CreateTableDraft?> showCreateTableSheet(
  BuildContext context, {
  required int suggestedIndex,
}) {
  return showModalBottomSheet<CreateTableDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CreateTableSheet(suggestedIndex: suggestedIndex),
  );
}

Future<EditTableDraft?> showEditTableSheet(
  BuildContext context, {
  required OpsSeatingTable table,
}) {
  return showModalBottomSheet<EditTableDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _EditTableSheet(table: table),
  );
}

Future<MergeTablesDraft?> showMergeTablesSheet(
  BuildContext context, {
  required OpsSeatingTable sourceTable,
  required List<OpsSeatingTable> allTables,
}) {
  return showModalBottomSheet<MergeTablesDraft>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _MergeTablesSheet(
      sourceTable: sourceTable,
      allTables: allTables,
    ),
  );
}

class _CreateTableSheet extends StatefulWidget {
  const _CreateTableSheet({required this.suggestedIndex});

  final int suggestedIndex;

  @override
  State<_CreateTableSheet> createState() => _CreateTableSheetState();
}

class _CreateTableSheetState extends State<_CreateTableSheet> {
  bool _isReserve = false;
  late final TextEditingController _nameCtrl;
  final TextEditingController _reasonCtrl = TextEditingController();
  int _capacity = 10;
  String _side = 'BRIDE';
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: 'Bàn ${widget.suggestedIndex}');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (_isReserve) {
      final validCap = const [8, 10, 12].contains(_capacity) ? _capacity : 10;
      Navigator.of(context).pop(
        CreateTableDraft(
          isReserve: true,
          name: 'DP',
          capacity: validCap,
          reason: _reasonCtrl.text.trim().isEmpty
              ? 'Kê thêm bàn dự phòng trên di động'
              : _reasonCtrl.text.trim(),
        ),
      );
      return;
    }

    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Vui lòng nhập tên bàn.');
      return;
    }
    Navigator.of(context).pop(
      CreateTableDraft(
        isReserve: false,
        name: name,
        capacity: _capacity.clamp(1, 20),
        side: _side == 'UNSPECIFIED' ? null : _side,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiBottomSheetShell(
      title: 'Thêm bàn tiệc mới',
      subtitle: 'Tạo thêm bàn chính hoặc kê bàn dự phòng khẩn cấp vào sơ đồ.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiSegmentedControl<bool>(
            selected: _isReserve,
            items: const [
              (value: false, label: 'Bàn chính'),
              (value: true, label: 'Bàn dự phòng'),
            ],
            onChanged: (v) => setState(() {
              _isReserve = v;
              _error = null;
              if (v && !const [8, 10, 12].contains(_capacity)) {
                _capacity = 10;
              }
            }),
          ),
          const SizedBox(height: 16),
          if (!_isReserve) ...[
            TextField(
              controller: _nameCtrl,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: 'Tên bàn',
                hintText: 'VD: G08, T05, VIP 1...',
                counterText: '',
                errorText: _error,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 14),
            Text(
              'Khu vực',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: ui.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            UiSegmentedControl<String>(
              selected: _side,
              items: const [
                (value: 'BRIDE', label: 'Nhà gái'),
                (value: 'GROOM', label: 'Nhà trai'),
                (value: 'UNSPECIFIED', label: 'Chung'),
              ],
              onChanged: (v) => setState(() => _side = v),
            ),
            const SizedBox(height: 14),
            _CapacityPicker(
              capacity: _capacity,
              presets: const [6, 8, 10, 12],
              allowCustomStepper: true,
              onChanged: (v) => setState(() => _capacity = v),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ui.emeraldBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ui.emeraldBorder),
              ),
              child: Text(
                'Bàn dự phòng khẩn cấp sẽ được kê ra và mở sẵn ngay để xếp khách đi cùng hoặc khách vãng lai.',
                style: TextStyle(fontSize: 12, color: ui.emeraldText),
              ),
            ),
            const SizedBox(height: 14),
            _CapacityPicker(
              capacity: const [8, 10, 12].contains(_capacity) ? _capacity : 10,
              presets: const [8, 10, 12],
              allowCustomStepper: false,
              onChanged: (v) => setState(() => _capacity = v),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reasonCtrl,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Lý do kê thêm (tùy chọn)',
                hintText: 'VD: Phát sinh khách nhà gái đi thêm...',
                counterText: '',
              ),
            ),
          ],
          const SizedBox(height: 18),
          UiPrimaryButton(
            label: _isReserve ? 'Kê & mở bàn dự phòng' : 'Tạo bàn mới',
            icon: Icons.add_rounded,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _EditTableSheet extends StatefulWidget {
  const _EditTableSheet({required this.table});

  final OpsSeatingTable table;

  @override
  State<_EditTableSheet> createState() => _EditTableSheetState();
}

class _EditTableSheetState extends State<_EditTableSheet> {
  late final TextEditingController _nameCtrl;
  late int _capacity;
  late String _side;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.table.name);
    _capacity = widget.table.capacity.clamp(1, 20);
    final rawSide = widget.table.side?.toUpperCase();
    _side = (rawSide == 'BRIDE' || rawSide == 'GROOM') ? rawSide! : 'UNSPECIFIED';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Tên bàn không được để trống.');
      return;
    }
    if (_capacity < widget.table.assignedCount) {
      setState(
        () => _error =
            'Bàn đang có ${widget.table.assignedCount} khách ngồi — không thể giảm số ghế nhỏ hơn ${widget.table.assignedCount}.',
      );
      return;
    }
    Navigator.of(context).pop(
      EditTableDraft(
        name: name,
        capacity: _capacity.clamp(1, 20),
        side: _side,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiBottomSheetShell(
      title: 'Chỉnh sửa bàn ${widget.table.name}',
      subtitle:
          'Đang có ${widget.table.assignedCount}/${widget.table.capacity} ghế được xếp.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _nameCtrl,
            maxLength: 100,
            decoration: InputDecoration(
              labelText: 'Tên bàn',
              counterText: '',
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 14),
          if (!widget.table.isReserve) ...[
            Text(
              'Khu vực',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: ui.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            UiSegmentedControl<String>(
              selected: _side,
              items: const [
                (value: 'BRIDE', label: 'Nhà gái'),
                (value: 'GROOM', label: 'Nhà trai'),
                (value: 'UNSPECIFIED', label: 'Chung'),
              ],
              onChanged: (v) => setState(() => _side = v),
            ),
            const SizedBox(height: 14),
          ],
          _CapacityPicker(
            capacity: _capacity,
            presets: const [6, 8, 10, 12],
            minCapacity: widget.table.assignedCount.clamp(1, 20),
            allowCustomStepper: true,
            onChanged: (v) => setState(() {
              _capacity = v;
              _error = null;
            }),
          ),
          const SizedBox(height: 18),
          UiPrimaryButton(
            label: 'Lưu thay đổi',
            icon: Icons.check_rounded,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _MergeTablesSheet extends StatefulWidget {
  const _MergeTablesSheet({
    required this.sourceTable,
    required this.allTables,
  });

  final OpsSeatingTable sourceTable;
  final List<OpsSeatingTable> allTables;

  @override
  State<_MergeTablesSheet> createState() => _MergeTablesSheetState();
}

class _MergeTablesSheetState extends State<_MergeTablesSheet> {
  bool _arrivedOnly = false;
  OpsSeatingTable? _selectedTarget;

  int get _peopleToMove => _arrivedOnly
      ? widget.sourceTable.arrivedCount
      : widget.sourceTable.assignedCount;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final candidates = widget.allTables
        .where(
          (t) =>
              t.id != widget.sourceTable.id && (!t.isReserve || t.isOpen),
        )
        .toList()
      ..sort((a, b) => b.freeSeats.compareTo(a.freeSeats));

    final canConfirm = _selectedTarget != null &&
        _peopleToMove > 0 &&
        _selectedTarget!.freeSeats >= _peopleToMove;

    return UiBottomSheetShell(
      title: 'Gộp bàn ${widget.sourceTable.name}',
      subtitle:
          'Chuyển khách từ ${widget.sourceTable.name} (${widget.sourceTable.assignedCount} khách · ${widget.sourceTable.arrivedCount} đã đến) sang bàn khác.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ui.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ui.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chỉ gộp khách đã đến',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ui.textPrimary,
                        ),
                      ),
                      Text(
                        _arrivedOnly
                            ? 'Chuyển ${widget.sourceTable.arrivedCount} khách đã check-in'
                            : 'Chuyển toàn bộ ${widget.sourceTable.assignedCount} khách đang ngồi bàn này',
                        style: TextStyle(fontSize: 11.5, color: ui.textMuted),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _arrivedOnly,
                  onChanged: (v) => setState(() {
                    _arrivedOnly = v;
                    if (_selectedTarget != null &&
                        _selectedTarget!.freeSeats < _peopleToMove) {
                      _selectedTarget = null;
                    }
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          UiSectionHeading(
            'Chọn bàn đích (cần $_peopleToMove ghế trống)',
          ),
          const SizedBox(height: 8),
          if (candidates.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Không có bàn đích khả dụng để gộp.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: ui.textMuted),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: candidates.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, idx) {
                  final t = candidates[idx];
                  final fits = _peopleToMove > 0 && t.freeSeats >= _peopleToMove;
                  final selected = _selectedTarget?.id == t.id;
                  return Opacity(
                    opacity: fits ? 1 : 0.45,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: fits
                          ? () => setState(() => _selectedTarget = t)
                          : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? ui.ctaBg : ui.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? ui.ctaBg : ui.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.name,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          selected ? ui.ctaFg : ui.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${t.displaySubtitle} · ${t.assignedCount}/${t.capacity} ghế',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: selected
                                          ? ui.ctaFg.withValues(alpha: 0.78)
                                          : ui.textMuted,
                                      fontFeatures: AppUiTokens.tabularNums,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            UiStatusPill(
                              text: 'Còn ${t.freeSeats} ghế',
                              background: selected
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : fits
                                      ? ui.emeraldBg
                                      : ui.surfaceSubtle,
                              foreground: selected
                                  ? ui.ctaFg
                                  : fits
                                      ? ui.emeraldText
                                      : ui.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 16),
          UiPrimaryButton(
            label: _selectedTarget == null
                ? 'Chọn bàn đích để gộp'
                : 'Gộp $_peopleToMove khách sang ${_selectedTarget!.name}',
            icon: Icons.merge_type_rounded,
            onPressed: canConfirm
                ? () => Navigator.of(context).pop(
                      MergeTablesDraft(
                        targetTable: _selectedTarget!,
                        arrivedOnly: _arrivedOnly,
                      ),
                    )
                : null,
          ),
        ],
      ),
    );
  }
}

class _CapacityPicker extends StatelessWidget {
  const _CapacityPicker({
    required this.capacity,
    required this.presets,
    required this.allowCustomStepper,
    required this.onChanged,
    this.minCapacity = 1,
  });

  final int capacity;
  final List<int> presets;
  final bool allowCustomStepper;
  final ValueChanged<int> onChanged;
  final int minCapacity;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Số ghế (mâm)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: ui.textSecondary,
              ),
            ),
            if (allowCustomStepper)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MiniStepBtn(
                    icon: Icons.remove_rounded,
                    enabled: capacity > minCapacity,
                    onTap: () => onChanged((capacity - 1).clamp(minCapacity, 20)),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '$capacity ghế',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: ui.textPrimary,
                        fontFeatures: AppUiTokens.tabularNums,
                      ),
                    ),
                  ),
                  _MiniStepBtn(
                    icon: Icons.add_rounded,
                    enabled: capacity < 20,
                    onTap: () => onChanged((capacity + 1).clamp(minCapacity, 20)),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < presets.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Builder(
                  builder: (_) {
                    final v = presets[i];
                    final enabled = v >= minCapacity;
                    final selected = capacity == v;
                    return Opacity(
                      opacity: enabled ? 1 : 0.4,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: enabled ? () => onChanged(v) : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: selected ? ui.ctaBg : ui.surfaceMuted,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? ui.ctaBg : ui.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$v ghế',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected ? ui.ctaFg : ui.textPrimary,
                              fontFeatures: AppUiTokens.tabularNums,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _MiniStepBtn extends StatelessWidget {
  const _MiniStepBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: ui.surfaceMuted,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ui.border),
          ),
          child: Icon(icon, size: 16, color: ui.textPrimary),
        ),
      ),
    );
  }
}
