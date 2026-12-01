import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'app_preferences.dart';
import 'app_store.dart';

const paper = Color(0xFFF7F5F0);
const sheet = Color(0xFFFFFEFB);
const ink = Color(0xFF203139);
const muted = Color(0xFF526168);
const line = Color(0xFFE4DFD5);
const blue = Color(0xFF244E78);
const blueWash = Color(0xFFE8EEF7);
const moss = Color(0xFF3E6150);
const mossWash = Color(0xFFE6EFE6);
const rust = Color(0xFF9A452D);
const rustWash = Color(0xFFF7E8DE);
const amber = Color(0xFF76511B);
const amberWash = Color(0xFFF7EDD4);

ThemeData albumTheme([
  AlbumPreferences preferences = const AlbumPreferences(),
]) {
  final (accent, wash, canvas, panel) = switch (preferences.skin) {
    AlbumSkin.paper => (blue, blueWash, paper, sheet),
    AlbumSkin.pine => (
      moss,
      mossWash,
      const Color(0xFFF0F5EF),
      const Color(0xFFFBFEFA),
    ),
    AlbumSkin.clay => (
      rust,
      rustWash,
      const Color(0xFFFBF3EB),
      const Color(0xFFFFFAF4),
    ),
  };
  final generated = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: preferences.nightMode ? Brightness.dark : Brightness.light,
  );
  final scheme = preferences.nightMode
      ? generated.copyWith(outline: generated.outlineVariant)
      : generated.copyWith(
          primary: accent,
          onPrimary: Colors.white,
          secondaryContainer: wash,
          onSecondaryContainer: accent,
          surface: panel,
          onSurface: ink,
          onSurfaceVariant: muted,
          outline: line,
          error: rust,
        );
  final background = preferences.nightMode
      ? scheme.surfaceContainerLowest
      : canvas;
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: background,
    textTheme: base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      border: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: scheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.secondaryContainer,
      surfaceTintColor: Colors.transparent,
      height: 66,
    ),
    dividerTheme: DividerThemeData(
      space: 1,
      thickness: 1,
      color: scheme.outline,
    ),
  );
}

ColorScheme albumColors(BuildContext context) => Theme.of(context).colorScheme;

(Color, Color) albumAccent(BuildContext context, Color color, Color wash) {
  final scheme = albumColors(context);
  if (color == blue) return (scheme.primary, scheme.secondaryContainer);
  if (scheme.brightness == Brightness.light) return (color, wash);
  return (
    Color.lerp(color, Colors.white, .62)!,
    Color.alphaBlend(color.withValues(alpha: .32), scheme.surface),
  );
}

String isoDate(DateTime date) => date.toIso8601String().substring(0, 10);

void message(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirm(
  BuildContext context,
  String title,
  String text, {
  String cancelLabel = '取消',
  String acceptLabel = '删除',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(acceptLabel),
          ),
        ],
      ),
    ) ??
    false;

Future<T?> openPage<T>(BuildContext context, Widget child) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => child));

class EditorExitGuard extends StatefulWidget {
  const EditorExitGuard({
    super.key,
    required this.controllers,
    required this.busy,
    this.hasNonTextChanges = false,
    required this.child,
  });

  final List<TextEditingController> controllers;
  final bool busy;
  final bool hasNonTextChanges;
  final Widget child;

  @override
  State<EditorExitGuard> createState() => _EditorExitGuardState();
}

class _EditorExitGuardState extends State<EditorExitGuard> {
  late final List<String> _originalText;
  late final Listenable _textChanges;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _originalText = [
      for (final controller in widget.controllers) controller.text,
    ];
    _textChanges = Listenable.merge(widget.controllers);
  }

  bool get _hasChanges =>
      widget.hasNonTextChanges ||
      widget.controllers.indexed.any(
        (entry) => entry.$2.text != _originalText[entry.$1],
      );

  Future<void> _onPop(bool didPop, Object? result) async {
    if (didPop || widget.busy || _confirming || !_hasChanges) return;
    _confirming = true;
    try {
      final discard = await confirm(
        context,
        '放弃未保存的更改？',
        '离开后，本次编辑的内容不会保存。',
        cancelLabel: '继续编辑',
        acceptLabel: '放弃更改',
      );
      if (discard &&
          mounted &&
          !widget.busy &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, result);
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _textChanges,
    child: widget.child,
    builder: (context, child) => PopScope<Object?>(
      canPop: !widget.busy && !_hasChanges,
      onPopInvokedWithResult: _onPop,
      child: AbsorbPointer(absorbing: widget.busy, child: child!),
    ),
  );
}

class PageList extends StatelessWidget {
  const PageList({super.key, required this.children, this.storageKey});
  final List<Widget> children;
  final String? storageKey;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: ListView(
        key: storageKey == null ? null : PageStorageKey(storageKey),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: children,
      ),
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 5, bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 32,
            height: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Text(
              subtitle!,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: albumColors(context).onSurfaceVariant,
              ),
            ),
          ),
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action});
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 9),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        ?action,
      ],
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: color ?? albumColors(context).surface,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: albumColors(context).outline),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class Label extends StatelessWidget {
  const Label(this.text, {super.key, this.color, this.background});
  final String text;
  final Color? color;
  final Color? background;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background ?? albumColors(context).secondaryContainer,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        text,
        style: TextStyle(
          color: color ?? albumColors(context).onSecondaryContainer,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    super.key,
    this.color,
    this.background,
    this.size = 46,
  });
  final IconData icon;
  final Color? color;
  final Color? background;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background ?? albumColors(context).secondaryContainer,
      borderRadius: BorderRadius.circular(12),
    ),
    alignment: Alignment.center,
    child: Icon(
      icon,
      color: color ?? albumColors(context).onSecondaryContainer,
      size: size * .53,
    ),
  );
}

class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.controller, required this.hint});
  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, _) => TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search),
        suffixIcon: value.text.isEmpty
            ? null
            : IconButton(
                tooltip: '清空搜索',
                onPressed: controller.clear,
                icon: const Icon(Icons.close),
              ),
      ),
    ),
  );
}

class FilterStrip extends StatelessWidget {
  const FilterStrip({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(right: 7),
            child: ChoiceChip(
              label: Text(option),
              selected: option == selected,
              showCheckmark: false,
              selectedColor: albumColors(context).secondaryContainer,
              onSelected: (_) => onSelect(option),
            ),
          ),
      ],
    ),
  );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 27),
    child: Column(
      children: [
        IconTile(icon),
        const SizedBox(height: 13),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: albumColors(context).onSurfaceVariant,
            height: 1.5,
          ),
        ),
        if (action != null)
          Padding(padding: const EdgeInsets.only(top: 15), child: action),
      ],
    ),
  );
}

class DateField extends StatelessWidget {
  const DateField(
    this.label,
    this.value,
    this.onChanged, {
    super.key,
    this.lastDate,
  });
  final String label;
  final String value;
  final ValueChanged<String> onChanged;
  final DateTime? lastDate;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.calendar_today_outlined, size: 20),
    title: Text(label),
    subtitle: Text(value.isEmpty ? '未设置' : value),
    trailing: value.isEmpty
        ? const Icon(Icons.chevron_right)
        : IconButton(
            tooltip: '清除$label',
            onPressed: () => onChanged(''),
            icon: const Icon(Icons.close),
          ),
    onTap: () async {
      final last = lastDate ?? DateTime(2100, 12, 31);
      final initial = DateTime.tryParse(value) ?? DateTime.now();
      final result = await showDatePicker(
        context: context,
        initialDate: initial.isAfter(last) ? last : initial,
        firstDate: DateTime(1900),
        lastDate: last,
      );
      if (context.mounted && result != null) onChanged(isoDate(result));
    },
  );
}

class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: albumColors(context).surface,
      border: Border(top: BorderSide(color: albumColors(context).outline)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    ),
  );
}

Future<String?> pickAttachment(String source) async {
  final image = await NativeBridge.image(source);
  return image == null ? null : base64Encode(image);
}

class AttachmentStrip extends StatelessWidget {
  const AttachmentStrip({super.key, required this.images, this.onRemove});
  final List<String> images;
  final ValueChanged<int>? onRemove;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (index, image) in images.indexed)
          Stack(
            children: [
              Material(
                color: albumColors(context).surface,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    final gallery = List.of(images);
                    openPage(
                      context,
                      AlbumImageViewer(
                        count: gallery.length,
                        initialIndex: index,
                        imageBuilder: (context, index) => _AttachmentImage(
                          gallery[index],
                          label: '证件图片 ${index + 1}',
                        ),
                      ),
                    );
                  },
                  child: SizedBox(
                    width: 132,
                    height: 96,
                    child: _AttachmentImage(
                      image,
                      thumbnail: true,
                      label: '查看图片 ${index + 1}',
                    ),
                  ),
                ),
              ),
              if (onRemove != null)
                Positioned(
                  right: 0,
                  top: 0,
                  child: IconButton.filledTonal(
                    tooltip: '移除图片 ${index + 1}',
                    onPressed: () => onRemove!(index),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}

class AlbumImageViewer extends StatefulWidget {
  const AlbumImageViewer({
    super.key,
    required this.count,
    required this.imageBuilder,
    this.initialIndex = 0,
    this.title = '图片',
    this.caption,
  });
  final int count;
  final IndexedWidgetBuilder imageBuilder;
  final int initialIndex;
  final String title;
  final String Function(int)? caption;

  @override
  State<AlbumImageViewer> createState() => _AlbumImageViewerState();
}

class _AlbumImageViewerState extends State<AlbumImageViewer> {
  final _transform = TransformationController();
  late int _index = widget.initialIndex;
  int _viewerGeneration = 0;

  void _showImage(int index) {
    _transform.value = Matrix4.identity();
    setState(() {
      _index = index;
      // Replace the viewer to stop any remaining pan or zoom animation.
      _viewerGeneration++;
    });
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    final caption = widget.caption?.call(_index);
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.title} ${_index + 1} / $count'),
        actions: [
          ValueListenableBuilder(
            valueListenable: _transform,
            builder: (context, matrix, _) => IconButton(
              tooltip: '还原缩放',
              onPressed: matrix.isIdentity() ? null : () => _showImage(_index),
              icon: const Icon(Icons.fit_screen_outlined),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SizedBox.expand(
          child: InteractiveViewer(
            key: ValueKey(_viewerGeneration),
            transformationController: _transform,
            maxScale: 5,
            child: Center(child: widget.imageBuilder(context, _index)),
          ),
        ),
      ),
      bottomNavigationBar: count == 1 && caption == null
          ? null
          : BottomAction(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (caption != null)
                    Text(caption, textAlign: TextAlign.center),
                  if (count > 1)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        OutlinedButton(
                          onPressed: _index > 0
                              ? () => _showImage(_index - 1)
                              : null,
                          child: const Text('上一张'),
                        ),
                        OutlinedButton(
                          onPressed: _index < count - 1
                              ? () => _showImage(_index + 1)
                              : null,
                          child: const Text('下一张'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}

class _AttachmentImage extends StatefulWidget {
  const _AttachmentImage(this.image, {this.thumbnail = false, this.label});
  final String image;
  final bool thumbnail;
  final String? label;

  @override
  State<_AttachmentImage> createState() => _AttachmentImageState();
}

class _AttachmentImageState extends State<_AttachmentImage> {
  late Uint8List? _bytes = _decode();

  Uint8List? _decode() {
    try {
      return base64Decode(widget.image);
    } on FormatException {
      return null;
    }
  }

  @override
  void didUpdateWidget(_AttachmentImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) _bytes = _decode();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final unavailable = Center(
      child: widget.thumbnail
          ? const Icon(Icons.broken_image_outlined, semanticLabel: '图片无法显示')
          : const Text('图片无法显示'),
    );
    if (bytes == null) return unavailable;
    return Image.memory(
      bytes,
      fit: widget.thumbnail ? BoxFit.cover : BoxFit.contain,
      cacheWidth: widget.thumbnail ? 440 : null,
      semanticLabel: widget.label,
      errorBuilder: (_, _, _) => unavailable,
    );
  }
}
