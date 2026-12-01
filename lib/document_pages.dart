import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'album_ui.dart';
import 'app_store.dart';
import 'catalog.dart';

const _types = ['身份证', '银行卡', '驾驶证', '护照', '社保卡', '票券', '其他'];
const _expiryNoticeDays = 30;

enum _ExpiryFilter {
  all,
  upcoming,
  expired;

  bool includes(int? days) => switch (this) {
    all => true,
    upcoming => days != null && days >= 0 && days <= _expiryNoticeDays,
    expired => days != null && days < 0,
  };
}

(IconData, Color, Color) _style(BuildContext context, String type) {
  final (icon, color, wash) = switch (type) {
    '银行卡' => (Icons.credit_card, blue, blueWash),
    '驾驶证' => (Icons.directions_car_outlined, amber, amberWash),
    '护照' => (Icons.public, rust, rustWash),
    '社保卡' => (Icons.medical_services_outlined, moss, mossWash),
    '票券' => (Icons.confirmation_number_outlined, amber, amberWash),
    _ => (Icons.badge_outlined, blue, blueWash),
  };
  final (accent, background) = albumAccent(context, color, wash);
  return (icon, accent, background);
}

int? _daysUntil(String value, {DateTime? today}) {
  final date = DateTime.tryParse(value);
  if (date == null) return null;
  final reference = today ?? DateTime.now();
  return DateTime.utc(date.year, date.month, date.day)
      .difference(DateTime.utc(reference.year, reference.month, reference.day))
      .inDays;
}

Label? _expiryLabel(BuildContext context, int? days) {
  if (days == null || days > _expiryNoticeDays) return null;
  final (color, background) = days < 0
      ? albumAccent(context, rust, rustWash)
      : albumAccent(context, amber, amberWash);
  return Label(
    days < 0 ? '已过期' : (days == 0 ? '今天到期' : '$days 天后到期'),
    color: color,
    background: background,
  );
}

class DocumentWallet extends StatefulWidget {
  const DocumentWallet({super.key, required this.store});
  final AppStore store;
  @override
  State<DocumentWallet> createState() => _DocumentWalletState();
}

class _DocumentWalletState extends State<DocumentWallet> {
  late final AppLifecycleListener _lifecycle;
  String type = '全部';
  _ExpiryFilter expiryFilter = _ExpiryFilter.all;

  @override
  void initState() {
    super.initState();
    // Refresh the validity counts when returning to the app on another day.
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final all = widget.store.documents;
      final today = DateTime.now();
      final tickets = [
        for (final item in all)
          if (type == '全部' || type == item.type)
            (item: item, days: _daysUntil(item.expiry, today: today)),
      ];
      final upcoming = tickets
          .where((ticket) => _ExpiryFilter.upcoming.includes(ticket.days))
          .length;
      final expired = tickets
          .where((ticket) => _ExpiryFilter.expired.includes(ticket.days))
          .length;
      final expiryOptions = [
        (_ExpiryFilter.all, '不限日期'),
        (_ExpiryFilter.upcoming, '$_expiryNoticeDays 天内到期 $upcoming'),
        (_ExpiryFilter.expired, '已过期 $expired'),
      ];
      final results =
          tickets.where((ticket) => expiryFilter.includes(ticket.days)).toList()
            ..sort((a, b) {
              final byDate = switch (expiryFilter) {
                _ExpiryFilter.all => 0,
                _ExpiryFilter.upcoming => a.days!.compareTo(b.days!),
                _ExpiryFilter.expired => b.days!.compareTo(a.days!),
              };
              return byDate == 0 ? a.item.name.compareTo(b.item.name) : byDate;
            });
      return PageList(
        storageKey: 'wallet',
        children: [
          FilterStrip(
            options: const ['全部', ..._types],
            selected: type,
            onSelect: (option) => setState(() => type = option),
          ),
          Wrap(
            spacing: 7,
            children: [
              for (final (filter, label) in expiryOptions)
                ChoiceChip(
                  label: Text(label),
                  selected: filter == expiryFilter,
                  showCheckmark: false,
                  selectedColor: albumColors(context).secondaryContainer,
                  onSelected: (_) => setState(() => expiryFilter = filter),
                ),
            ],
          ),
          if (results.isEmpty)
            EmptyPanel(
              icon: Icons.folder_outlined,
              title: all.isEmpty ? '票夹是空的' : '没有匹配的票件',
              body: all.isEmpty ? '点击加号添加证件或票券。' : '当前类型和日期条件下没有匹配项。',
              action: all.isEmpty
                  ? null
                  : OutlinedButton(
                      onPressed: () => setState(() {
                        type = '全部';
                        expiryFilter = _ExpiryFilter.all;
                      }),
                      child: const Text('清除筛选'),
                    ),
            ),
          for (final ticket in results)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _TicketCard(
                item: ticket.item,
                daysUntilExpiry: ticket.days,
                onTap: () => openPage(
                  context,
                  DocumentDetail(store: widget.store, id: ticket.item.id),
                ),
              ),
            ),
          if (results.isNotEmpty) const SizedBox(height: 60),
        ],
      );
    },
  );
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.item,
    required this.daysUntilExpiry,
    required this.onTap,
  });
  final DocumentItem item;
  final int? daysUntilExpiry;
  final VoidCallback onTap;
  static const stubWidth = 55.0;

  @override
  Widget build(BuildContext context) {
    final colors = albumColors(context);
    final (icon, color, wash) = _style(context, item.type);
    final shape = _TicketShape(colors.outline);
    return Material(
      color: colors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Stack(
          children: [
            Positioned.fill(
              child: Row(
                children: [
                  const SizedBox(width: stubWidth),
                  CustomPaint(
                    painter: _Perforation(color),
                    size: const Size(1, double.infinity),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: stubWidth,
              child: ColoredBox(
                color: wash,
                child: Center(child: Icon(icon, color: color, size: 23)),
              ),
            ),
            Row(
              children: [
                const SizedBox(width: stubWidth),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(13, 13, 4, 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 7,
                          runSpacing: 5,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              item.type,
                              style: TextStyle(
                                fontSize: 12,
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (item.maskedNumber.isNotEmpty)
                              Text(
                                item.maskedNumber,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ?_expiryLabel(context, daysUntilExpiry),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Icon(
                    Icons.chevron_right,
                    color: colors.onSurfaceVariant,
                    size: 19,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketShape extends ShapeBorder {
  const _TicketShape(this.borderColor);
  final Color borderColor;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final ticket = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)));
    final notches = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(rect.left + _TicketCard.stubWidth, rect.top),
          radius: 6,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(rect.left + _TicketCard.stubWidth, rect.bottom),
          radius: 6,
        ),
      );
    return Path.combine(PathOperation.difference, ticket, notches);
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      getOuterPath(rect, textDirection: textDirection),
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  ShapeBorder scale(double t) => this;
}

class _Perforation extends CustomPainter {
  const _Perforation(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .4)
      ..strokeWidth = 1;
    for (var y = 9.0; y + 4 <= size.height - 8; y += 7) {
      canvas.drawLine(Offset(0, y), Offset(0, y + 4), paint);
    }
  }

  @override
  bool shouldRepaint(_Perforation oldDelegate) => color != oldDelegate.color;
}

class DocumentDetail extends StatefulWidget {
  const DocumentDetail({super.key, required this.store, required this.id});
  final AppStore store;
  final String id;
  @override
  State<DocumentDetail> createState() => _DocumentDetailState();
}

class _DocumentDetailState extends State<DocumentDetail> {
  bool reveal = false;
  bool deleting = false;
  Timer? _maskTimer;

  @override
  void dispose() {
    _maskTimer?.cancel();
    super.dispose();
  }

  void mask() {
    _maskTimer?.cancel();
    if (reveal) setState(() => reveal = false);
  }

  void toggleNumber() {
    if (reveal) {
      mask();
      return;
    }
    setState(() => reveal = true);
    _maskTimer = Timer(const Duration(seconds: 15), mask);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final item = widget.store.documents
          .where((entry) => entry.id == widget.id)
          .firstOrNull;
      if (item == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('此证件已删除')),
        );
      }
      final colors = albumColors(context);
      final (icon, color, wash) = _style(context, item.type);
      final expiry = _expiryLabel(context, _daysUntil(item.expiry));
      return Scaffold(
        appBar: AppBar(title: const Text('证件详情')),
        body: PageList(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconTile(icon, color: color, background: wash),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Label(
                        item.type,
                        color: color,
                        background: colors.surface,
                      ),
                      ?expiry,
                    ],
                  ),
                ],
              ),
            ),
            const SectionTitle('证件信息'),
            Panel(
              child: Column(
                children: [
                  if (item.number.isNotEmpty)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.type == '银行卡' ? '卡号' : '证件号码'),
                      subtitle: Text(
                        reveal ? item.number : item.maskedNumber,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: TextButton(
                        onPressed: toggleNumber,
                        child: Text(reveal ? '隐藏' : '显示 15 秒'),
                      ),
                    ),
                  if (item.holder.isNotEmpty) _InfoField('持有人', item.holder),
                  if (item.issuer.isNotEmpty)
                    _InfoField(
                      item.type == '银行卡' ? '发卡行' : '签发机构',
                      item.issuer,
                    ),
                  if (item.issued.isNotEmpty) _InfoField('签发日期', item.issued),
                  _InfoField('有效期至', item.expiry.isEmpty ? '未设置' : item.expiry),
                  if (item.reminderDays.isNotEmpty)
                    _InfoField(
                      '到期提醒',
                      item.reminderDays.map(_reminderLabel).join('、'),
                    ),
                ],
              ),
            ),
            if (item.images.isNotEmpty) ...[
              SectionTitle('证件图片 · ${item.images.length} 张'),
              AttachmentStrip(images: item.images),
            ],
            if (item.note.isNotEmpty) ...[
              const SectionTitle('备注'),
              Panel(child: Text(item.note)),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: deleting
                    ? null
                    : () async {
                        if (!await confirm(
                          context,
                          '删除证件？',
                          '证件资料和图片会从此设备删除。',
                        )) {
                          return;
                        }
                        if (!mounted || deleting) return;
                        setState(() => deleting = true);
                        try {
                          await widget.store.deleteDocument(item.id);
                          if (mounted) Navigator.pop(this.context);
                        } catch (_) {
                          if (mounted) {
                            setState(() => deleting = false);
                            message(this.context, '证件删除失败，请重试');
                          }
                        }
                      },
                child: Text('删除证件', style: TextStyle(color: colors.error)),
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          child: FilledButton.icon(
            onPressed: deleting
                ? null
                : () {
                    mask();
                    openPage(
                      context,
                      DocumentEditor(store: widget.store, item: item),
                    );
                  },
            icon: const Icon(Icons.edit_outlined),
            label: const Text('编辑证件'),
          ),
        ),
      );
    },
  );
}

class _InfoField extends StatelessWidget {
  const _InfoField(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(value),
  );
}

String _reminderLabel(int day) => day == 0 ? '到期当天' : '提前 $day 天';

class DocumentEditor extends StatefulWidget {
  const DocumentEditor({super.key, required this.store, this.item})
    : initialName = '',
      initialType = '身份证';

  DocumentEditor.fromCertificate({
    super.key,
    required this.store,
    required Certificate certificate,
  }) : item = null,
       initialName = certificate.name,
       initialType = switch (certificate.id) {
         'resident_id' || 'temporary_id' => '身份证',
         'bank_card' || 'credit_card' => '银行卡',
         'driver_license' || 'digital_driver_license' => '驾驶证',
         'passport' => '护照',
         'social_security_card' || 'digital_social_security_card' => '社保卡',
         _ => '其他',
       };

  final AppStore store;
  final DocumentItem? item;
  final String initialName;
  final String initialType;

  @override
  State<DocumentEditor> createState() => _DocumentEditorState();
}

class _DocumentEditorState extends State<DocumentEditor> {
  late final id = widget.item?.id ?? AppStore.newId();
  late final name = TextEditingController(
    text: widget.item?.name ?? widget.initialName,
  );
  late final number = TextEditingController(text: widget.item?.number);
  late final holder = TextEditingController(text: widget.item?.holder);
  late final issuer = TextEditingController(text: widget.item?.issuer);
  late final note = TextEditingController(text: widget.item?.note);
  late final initialType = widget.item?.type ?? widget.initialType;
  late String type = initialType;
  late String issued = widget.item?.issued ?? '';
  late String expiry = widget.item?.expiry ?? '';
  late final images = [...?widget.item?.images];
  late final reminders = {...?widget.item?.reminderDays};
  late final originalReminders = reminders.toSet();
  late final controllers = [name, number, holder, issuer, note];
  bool picking = false;
  bool saving = false;

  @override
  void dispose() {
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> addImage() async {
    if (images.length >= 4 || picking || saving) return;
    FocusScope.of(context).unfocus();
    setState(() => picking = true);
    try {
      final source = await showModalBottomSheet<String>(
        context: context,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('从相册选择'),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('拍照'),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
            ],
          ),
        ),
      );
      if (source == null || !mounted) return;
      final image = await pickAttachment(source);
      if (mounted && image != null) setState(() => images.add(image));
    } catch (_) {
      if (mounted) message(context, '无法读取图片，请重试');
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> submit() async {
    if (saving || picking) return;
    if (name.text.trim().isEmpty) {
      message(context, '请填写证件名称');
      return;
    }
    if (issued.isNotEmpty &&
        expiry.isNotEmpty &&
        issued.compareTo(expiry) > 0) {
      message(context, '到期日期应在签发日期当天或之后');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      final reminder = await widget.store.upsertDocument(
        DocumentItem(
          id: id,
          type: type,
          name: name.text.trim(),
          number: number.text.trim(),
          holder: holder.text.trim(),
          issuer: issuer.text.trim(),
          note: note.text.trim(),
          issued: issued,
          expiry: expiry,
          images: images.toList(),
          reminderDays: expiry.isEmpty
              ? []
              : [
                  for (final day in [30, 7, 0])
                    if (reminders.contains(day)) day,
                ],
        ),
      );
      if (mounted) {
        message(context, switch (reminder) {
          DocumentReminderResult.none => '证件已保存',
          DocumentReminderResult.scheduled => '证件已保存，已安排到期提醒',
          DocumentReminderResult.datesPassed => '证件已保存，所选提醒时间已过',
          DocumentReminderResult.permissionDenied => '证件已保存，开启系统通知后可重新设置提醒',
          DocumentReminderResult.unavailable => '证件已保存，提醒暂不可用',
        });
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        message(context, '证件保存失败，请重试');
      }
    }
  }

  @override
  Widget build(BuildContext context) => EditorExitGuard(
    controllers: controllers,
    busy: picking || saving,
    hasNonTextChanges:
        type != initialType ||
        issued != (widget.item?.issued ?? '') ||
        expiry != (widget.item?.expiry ?? '') ||
        !listEquals(images, widget.item?.images ?? const []) ||
        !setEquals(reminders, originalReminders),
    child: buildEditor(context),
  );

  Widget buildEditor(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.item == null ? '添加证件' : '编辑证件')),
    body: PageList(
      children: [
        const SectionTitle('基本信息'),
        DropdownButtonFormField<String>(
          initialValue: type,
          isExpanded: true,
          decoration: const InputDecoration(labelText: '证件类型'),
          items: [
            for (final item in _types)
              DropdownMenuItem(value: item, child: Text(item)),
          ],
          onChanged: (value) {
            if (value != null) setState(() => type = value);
          },
        ),
        const SizedBox(height: 10),
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: '证件名称 *'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: number,
          decoration: InputDecoration(labelText: type == '银行卡' ? '卡号' : '证件号码'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: holder,
          decoration: const InputDecoration(labelText: '持有人'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: issuer,
          decoration: InputDecoration(
            labelText: type == '银行卡' ? '发卡行' : '签发机构',
          ),
        ),
        const SectionTitle('有效期和提醒'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateField(
                '签发日期',
                issued,
                (value) => setState(() => issued = value),
              ),
              const Divider(),
              DateField(
                '到期日期',
                expiry,
                (value) => setState(() => expiry = value),
              ),
              if (expiry.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final day in [30, 7, 0])
                      FilterChip(
                        label: Text(_reminderLabel(day)),
                        selected: reminders.contains(day),
                        onSelected: (value) => setState(() {
                          value ? reminders.add(day) : reminders.remove(day);
                        }),
                      ),
                  ],
                ),
            ],
          ),
        ),
        SectionTitle('证件图片 · ${images.length} / 4'),
        if (images.isNotEmpty)
          AttachmentStrip(
            images: images,
            onRemove: (index) => setState(() => images.removeAt(index)),
          ),
        if (images.length < 4)
          OutlinedButton.icon(
            onPressed: picking || saving ? null : addImage,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('添加照片'),
          ),
        const SectionTitle('备注'),
        TextField(
          controller: note,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: '选填',
            helperText: '请勿记录银行卡密码或安全码',
          ),
        ),
      ],
    ),
    bottomNavigationBar: BottomAction(
      child: FilledButton(
        onPressed: saving || picking ? null : submit,
        child: Text(saving ? '保存中…' : (picking ? '正在处理图片…' : '保存证件')),
      ),
    ),
  );
}
