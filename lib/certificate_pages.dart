import 'package:flutter/material.dart';

import 'album_ui.dart';
import 'app_store.dart';
import 'catalog.dart';
import 'document_pages.dart';

const _all = '全部';
const _wanted = '想获取';
const _preparing = '准备中';
const _lit = '已取得';

(IconData, Color, Color) _badge(BuildContext context, String category) {
  final (icon, color, wash) = switch (category) {
    '基础证件' => (Icons.badge_outlined, blue, blueWash),
    '出行证件' => (Icons.directions_car_outlined, blue, blueWash),
    '家庭与财产' => (Icons.house_outlined, rust, rustWash),
    '经营证照' => (Icons.storefront_outlined, amber, amberWash),
    '公共服务' => (Icons.volunteer_activism_outlined, moss, mossWash),
    '学历学籍' => (Icons.school_outlined, moss, mossWash),
    '作业许可' => (Icons.construction_outlined, amber, amberWash),
    '职业资格' => (Icons.business_center_outlined, blue, blueWash),
    '职业技能等级' => (Icons.build_outlined, rust, rustWash),
    '教育考试' => (Icons.school_outlined, moss, mossWash),
    '技能考试' => (Icons.fact_check_outlined, amber, amberWash),
    _ => (
      Icons.bookmark_outline,
      const Color(0xFF6A467B),
      const Color(0xFFEEE7F3),
    ),
  };
  final (accent, background) = albumAccent(context, color, wash);
  return (icon, accent, background);
}

class AchievementPage extends StatefulWidget {
  const AchievementPage({super.key, required this.store});
  final AppStore store;

  @override
  State<AchievementPage> createState() => _AchievementPageState();
}

class _AchievementPageState extends State<AchievementPage> {
  final search = TextEditingController();
  String category = _all;
  String status = _all;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([search, widget.store]),
    builder: (context, _) {
      final catalog = widget.store.catalog;
      final categories = {_all, ...catalog.map((item) => item.category)};
      final selected = categories.contains(category) ? category : _all;
      final hasFilters = selected != _all || status != _all;
      final items = searchCertificates(
        catalog.where(
          (item) =>
              (selected == _all || selected == item.category) &&
              (status == _all || widget.store.isLit(item) == (status == '已点亮')),
        ),
        search.text,
      );
      final controls = <Widget>[
        SearchBox(controller: search, hint: '搜索证件、证书或关键词'),
        const SizedBox(height: 7),
        FilterStrip(
          options: categories.toList(),
          selected: selected,
          onSelect: (value) => setState(() => category = value),
        ),
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: PopupMenuButton<String>(
                  tooltip: '筛选点亮状态',
                  initialValue: status,
                  onSelected: (value) => setState(() => status = value),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: _all, child: Text('全部状态')),
                    PopupMenuItem(value: '已点亮', child: Text('已点亮')),
                    PopupMenuItem(value: '未点亮', child: Text('未点亮')),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(status == _all ? '全部状态' : status)),
                        const Icon(Icons.arrow_drop_down, size: 19),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => openPage(
                context,
                CustomCertificateEditor(store: widget.store),
              ),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('自建证书'),
            ),
          ],
        ),
        const SizedBox(height: 5),
      ];
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: CustomScrollView(
            key: const PageStorageKey('achievements'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                sliver: SliverList.list(children: controls),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: items.isEmpty
                    ? SliverToBoxAdapter(
                        child: EmptyPanel(
                          icon: Icons.search_off,
                          title: '没有匹配的证件或证书',
                          body: hasFilters
                              ? '当前筛选条件下没有匹配项。'
                              : '试试证件名称、常用简称或关键词。',
                          action: hasFilters
                              ? OutlinedButton(
                                  onPressed: () => setState(() {
                                    category = _all;
                                    status = _all;
                                  }),
                                  child: const Text('清除筛选'),
                                )
                              : null,
                        ),
                      )
                    : _AchievementGrid(store: widget.store, items: items),
              ),
            ],
          ),
        ),
      );
    },
  );
}

(Color, Color, Color) _unlitStyle(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? (
        const Color(0xFFCCCCCE),
        const Color(0xFF262628),
        const Color(0xFF444447),
      )
    : (
        const Color(0xFF555961),
        const Color(0xFFF0F0F0),
        const Color(0xFFDDDEE1),
      );

class _AchievementGrid extends StatelessWidget {
  const _AchievementGrid({required this.store, required this.items});
  final AppStore store;
  final List<Certificate> items;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context);
      final width = constraints.crossAxisExtent;
      final singleColumn = scale.scale(14) > 20 || width < 245;
      final columns = singleColumn
          ? 1
          : width >= 510
          ? 3
          : 2;
      return SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          mainAxisExtent: 116 + scale.scale(14) * 2.8 + scale.scale(11) * 1.4,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return _AchievementCard(
            key: ValueKey('achievement-${item.id}'),
            item: item,
            record: store.certificates[item.id],
            onTap: () =>
                openPage(context, CertificateDetail(store: store, id: item.id)),
          );
        },
      );
    },
  );
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({
    super.key,
    required this.item,
    required this.record,
    required this.onTap,
  });
  final Certificate item;
  final UserCertificate? record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lit = record?.status == _lit;
    final (icon, categoryColor, categoryWash) = _badge(context, item.category);
    final (unlitInk, unlitPaper, unlitStamp) = _unlitStyle(context);
    final sample = item.sample;
    final color = lit ? categoryColor : unlitInk;
    final background = lit ? categoryWash : unlitPaper;
    final date = record?.acquiredDate ?? '';
    final status = lit ? (date.isEmpty ? '已点亮' : '已点亮 · $date') : '未点亮';
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: BorderSide(color: lit ? color.withValues(alpha: .28) : unlitStamp),
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: ShapeDecoration(color: background, shape: shape),
      child: Material(
        type: MaterialType.transparency,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
            child: Column(
              children: [
                ClipPath(
                  clipper: const _StampEdge(),
                  child: Container(
                    width: sample == null ? 57 : 92,
                    height: 63,
                    alignment: Alignment.center,
                    color: lit ? color : unlitStamp,
                    child: sample == null
                        ? Icon(
                            icon,
                            size: 29,
                            color: lit
                                ? Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.black
                                      : Colors.white
                                : unlitInk,
                          )
                        : Padding(
                            padding: const EdgeInsets.all(5),
                            child: _CatalogSampleImage(
                              asset: sample.asset,
                              lit: lit,
                              thumbnail: true,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Center(
                    child: Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: lit ? albumColors(context).onSurface : unlitInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: color, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CatalogSampleImage extends StatelessWidget {
  const _CatalogSampleImage({
    required this.asset,
    required this.lit,
    this.thumbnail = false,
    this.label,
  });

  final String asset;
  final bool lit;
  final bool thumbnail;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      asset,
      fit: BoxFit.contain,
      cacheWidth: thumbnail ? 260 : null,
      excludeFromSemantics: label == null,
      semanticLabel: label,
      errorBuilder: (_, _, _) => const Icon(Icons.image_not_supported_outlined),
    );
    if (lit) return image;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        .2126,
        .7152,
        .0722,
        0,
        0,
        .2126,
        .7152,
        .0722,
        0,
        0,
        .2126,
        .7152,
        .0722,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: image,
    );
  }
}

class _StampEdge extends CustomClipper<Path> {
  const _StampEdge();

  @override
  Path getClip(Size size) {
    final notches = Path();
    for (var x = 6.0; x < size.width - 2; x += 7.5) {
      notches.addOval(Rect.fromCircle(center: Offset(x, 0), radius: 2.5));
      notches.addOval(
        Rect.fromCircle(center: Offset(x, size.height), radius: 2.5),
      );
    }
    for (var y = 6.0; y < size.height - 2; y += 7.5) {
      notches.addOval(Rect.fromCircle(center: Offset(0, y), radius: 2.5));
      notches.addOval(
        Rect.fromCircle(center: Offset(size.width, y), radius: 2.5),
      );
    }
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      notches,
    );
  }

  @override
  bool shouldReclip(_StampEdge oldClipper) => false;
}

class PreparationPage extends StatelessWidget {
  const PreparationPage({
    super.key,
    required this.store,
    required this.onBrowse,
  });
  final AppStore store;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final plans = store.catalog.where((item) {
        final status = store.certificates[item.id]?.status;
        return status == _preparing || status == _wanted;
      }).toList();
      return PageList(
        storageKey: 'preparation',
        children: [
          if (plans.isEmpty)
            EmptyPanel(
              icon: Icons.playlist_add_check_outlined,
              title: '清单是空的',
              body: '在成就图鉴里选择证件或证书加入清单。',
              action: OutlinedButton(
                onPressed: onBrowse,
                child: const Text('查看成就图鉴'),
              ),
            ),
          for (final item in plans) _PreparationRow(store: store, item: item),
        ],
      );
    },
  );
}

class _PreparationRow extends StatelessWidget {
  const _PreparationRow({required this.store, required this.item});
  final AppStore store;
  final Certificate item;

  @override
  Widget build(BuildContext context) {
    final (icon, _, _) = _badge(context, item.category);
    final (unlitInk, unlitPaper, _) = _unlitStyle(context);
    final colors = albumColors(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: colors.outline),
        ),
        child: ListTile(
          leading: IconTile(icon, color: unlitInk, background: unlitPaper),
          title: Text(
            item.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () =>
              openPage(context, CertificateDetail(store: store, id: item.id)),
        ),
      ),
    );
  }
}

class CertificateDetail extends StatefulWidget {
  const CertificateDetail({super.key, required this.store, required this.id});
  final AppStore store;
  final String id;

  @override
  State<CertificateDetail> createState() => _CertificateDetailState();
}

class _CertificateDetailState extends State<CertificateDetail> {
  bool saving = false;

  Future<void> change(
    UserCertificate? previous,
    String status, {
    String? condition,
    bool checked = false,
  }) async {
    if (saving) return;
    setState(() => saving = true);
    final record = previous == null
        ? UserCertificate(id: widget.id)
        : UserCertificate.fromJson(previous.toJson());
    record.status = status;
    if (status == _lit && record.acquiredDate.isEmpty) {
      record.acquiredDate = isoDate(DateTime.now());
    }
    if (condition != null) {
      final conditions = record.checked.toSet();
      checked ? conditions.add(condition) : conditions.remove(condition);
      record.checked = conditions.toList();
    }
    try {
      await widget.store.putCertificateRecord(widget.id, record);
      if (mounted && previous?.status != _lit && status == _lit) {
        message(context, '已点亮');
      }
    } catch (_) {
      if (mounted) message(context, '记录保存失败，请重试');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final item = widget.store.certificate(widget.id);
      if (item == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('此证书已删除')),
        );
      }
      final record = widget.store.certificates[item.id];
      final status = record?.status;
      final samples = item.samples;
      final isDocument = item.isDocument;
      final checkedCount = item.conditions
          .where((c) => record?.checked.contains(c) ?? false)
          .length;
      final (icon, categoryColor, categoryWash) = _badge(
        context,
        item.category,
      );
      final (unlitInk, unlitPaper, _) = _unlitStyle(context);
      final color = status == _lit ? categoryColor : unlitInk;
      final wash = status == _lit ? categoryWash : unlitPaper;
      return Scaffold(
        appBar: AppBar(
          title: Text(isDocument ? '证件详情' : '证书详情'),
          actions: [
            if (item.custom)
              IconButton(
                tooltip: '编辑自建证书',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final removed = await openPage<bool>(
                    context,
                    CustomCertificateEditor(store: widget.store, item: item),
                  );
                  if (context.mounted && removed == true) {
                    Navigator.pop(context);
                  }
                },
              ),
          ],
        ),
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
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      Label(
                        '类别 · ${item.category}',
                        color: color,
                        background: wash,
                      ),
                      Label(
                        status == _lit ? '已点亮' : '未点亮',
                        color: color,
                        background: wash,
                      ),
                      if (samples.isNotEmpty)
                        TextButton.icon(
                          icon: const Icon(Icons.image_outlined, size: 18),
                          label: Text(
                            samples.length == 1
                                ? '查看样图'
                                : '查看样图 ${samples.length} 张',
                          ),
                          onPressed: () => openPage(
                            context,
                            AlbumImageViewer(
                              count: samples.length,
                              title: isDocument ? '证件样图' : '证书样图',
                              caption: (index) => samples[index].caption,
                              imageBuilder: (context, index) =>
                                  _CatalogSampleImage(
                                    asset: samples[index].asset,
                                    lit: true,
                                    label: samples[index].caption,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            SectionTitle(isDocument ? '证件能干什么' : '证书能干什么'),
            Panel(
              child: _GuideText(
                item.purpose.isEmpty ? '暂未填写用途。' : item.purpose,
              ),
            ),
            const SectionTitle('证明了什么'),
            Panel(
              child: _GuideText(item.proof.isEmpty ? '暂未填写证明内容。' : item.proof),
            ),
            SectionTitle(
              '获取条件',
              action: item.conditions.isEmpty
                  ? null
                  : Text(
                      '$checkedCount / ${item.conditions.length}',
                      style: TextStyle(
                        color: albumColors(context).onSurfaceVariant,
                      ),
                    ),
            ),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: item.conditions.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('暂无条件资料'),
                    )
                  : Column(
                      children: [
                        for (final condition in item.conditions)
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: _GuideText(condition),
                            value: record?.checked.contains(condition) ?? false,
                            onChanged: saving
                                ? null
                                : (value) => change(
                                    record,
                                    status == _lit ? _lit : _preparing,
                                    condition: condition,
                                    checked: value ?? false,
                                  ),
                          ),
                      ],
                    ),
            ),
            if (item.steps.isNotEmpty) ...[
              const SectionTitle('获取流程'),
              Panel(
                child: Column(
                  children: [
                    for (final (index, step) in item.steps.indexed)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: index == item.steps.length - 1 ? 0 : 12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Label('${index + 1}'),
                            const SizedBox(width: 10),
                            Expanded(child: _GuideText(step)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (record != null && status != _lit)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: saving
                      ? null
                      : () async {
                          final accepted = await confirm(
                            context,
                            '移出准备清单？',
                            '已勾选的条件也会清除。',
                          );
                          if (!mounted || saving || !accepted) return;
                          setState(() => saving = true);
                          try {
                            await widget.store.putCertificateRecord(
                              item.id,
                              null,
                            );
                          } catch (_) {
                            if (mounted) message(this.context, '移出失败，请重试');
                          } finally {
                            if (mounted) setState(() => saving = false);
                          }
                        },
                  child: const Text('移出准备清单'),
                ),
              ),
          ],
        ),
        bottomNavigationBar: BottomAction(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              if (status == _lit) ...[
                OutlinedButton.icon(
                  onPressed: saving ? null : () => change(record, _preparing),
                  icon: const Icon(Icons.undo),
                  label: const Text('撤销点亮'),
                ),
                FilledButton.icon(
                  onPressed: saving
                      ? null
                      : () => openPage(
                          context,
                          DocumentEditor.fromCertificate(
                            store: widget.store,
                            certificate: item,
                          ),
                        ),
                  icon: const Icon(Icons.add),
                  label: const Text('添加到票夹'),
                ),
              ] else ...[
                if (status != _preparing)
                  OutlinedButton(
                    onPressed: saving
                        ? null
                        : () => change(
                            record,
                            status == null ? _wanted : _preparing,
                          ),
                    child: Text(status == null ? '加入计划' : '开始准备'),
                  ),
                FilledButton.icon(
                  onPressed: saving ? null : () => change(record, _lit),
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(isDocument ? '点亮证件' : '点亮证书'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _GuideText extends StatelessWidget {
  const _GuideText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final split = text.indexOf('｜');
    if (split < 0) return Text(text, style: const TextStyle(height: 1.5));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text.substring(0, split),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 3),
        Text(
          text.substring(split + 1),
          style: TextStyle(
            color: albumColors(context).onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class CustomCertificateEditor extends StatefulWidget {
  const CustomCertificateEditor({super.key, required this.store, this.item});
  final AppStore store;
  final Certificate? item;
  @override
  State<CustomCertificateEditor> createState() =>
      _CustomCertificateEditorState();
}

class _CustomCertificateEditorState extends State<CustomCertificateEditor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.item?.name);
  late final category = TextEditingController(text: widget.item?.category);
  late final purpose = TextEditingController(text: widget.item?.purpose);
  late final proof = TextEditingController(text: widget.item?.proof);
  late final conditions = TextEditingController(
    text: widget.item?.conditions.join('\n'),
  );
  late final steps = TextEditingController(text: widget.item?.steps.join('\n'));
  late final id = widget.item?.id ?? AppStore.newId();
  late final controllers = [name, category, purpose, proof, conditions, steps];
  bool saving = false;

  @override
  void dispose() {
    for (final controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> parseLines(String text) => text
      .split('\n')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList();

  Future<void> submit({bool remove = false}) async {
    if (saving) return;
    if (!remove &&
        (name.text.trim().isEmpty || !form.currentState!.validate())) {
      message(context, '请填写证书名称');
      return;
    }
    if (remove && !await confirm(context, '删除自建证书？', '此证书和对应的个人记录都会删除。')) {
      return;
    }
    if (!mounted || saving) return;
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    try {
      await widget.store.putCustomCertificate(
        id,
        remove
            ? null
            : Certificate(
                id: id,
                name: name.text.trim(),
                category: category.text.trim().isEmpty
                    ? '自定义'
                    : category.text.trim(),
                purpose: purpose.text.trim(),
                proof: proof.text.trim(),
                conditions: parseLines(conditions.text),
                steps: parseLines(steps.text),
                custom: true,
              ),
      );
      if (mounted) Navigator.pop(context, remove);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        message(context, '未能保存更改，请重试');
      }
    }
  }

  @override
  Widget build(BuildContext context) => EditorExitGuard(
    controllers: controllers,
    busy: saving,
    child: buildEditor(context),
  );

  Widget buildEditor(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.item == null ? '自建证书' : '编辑自建证书')),
    body: Form(
      key: form,
      child: PageList(
        children: [
          const SectionTitle('基本信息'),
          TextFormField(
            controller: name,
            decoration: const InputDecoration(labelText: '证书名称 *'),
            validator: (value) =>
                value == null || value.trim().isEmpty ? '请输入证书名称' : null,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: category,
            decoration: const InputDecoration(labelText: '分类', hintText: '自定义'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: purpose,
            decoration: const InputDecoration(labelText: '证书能干什么'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: proof,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: '证明了什么'),
          ),
          const SectionTitle('获取指引'),
          TextField(
            controller: conditions,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: '获取条件',
              hintText: '每行填写一项条件',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: steps,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: '获取流程',
              hintText: '每行填写一步',
            ),
          ),
          if (widget.item != null)
            TextButton(
              onPressed: saving ? null : () => submit(remove: true),
              child: const Text('删除此证书'),
            ),
        ],
      ),
    ),
    bottomNavigationBar: BottomAction(
      child: FilledButton(
        onPressed: saving ? null : submit,
        child: Text(saving ? '保存中…' : '保存证书'),
      ),
    ),
  );
}
