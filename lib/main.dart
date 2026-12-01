import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'album_ui.dart';
import 'app_preferences.dart';
import 'app_store.dart';
import 'certificate_pages.dart';
import 'document_pages.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AlbumStartup());
}

class AlbumStartup extends StatefulWidget {
  const AlbumStartup({super.key});

  @override
  State<AlbumStartup> createState() => _AlbumStartupState();
}

class _AlbumStartupState extends State<AlbumStartup> {
  late final store = AppStore();
  late final load = store.init();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: load,
    builder: (context, snapshot) =>
        snapshot.connectionState == ConnectionState.done && !snapshot.hasError
        ? AlbumApp(store: store)
        : MaterialApp(
            theme: albumTheme(),
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: snapshot.hasError
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          '无法读取本机资料，请退出应用后重试。',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : const CircularProgressIndicator(),
              ),
            ),
          ),
  );
}

class AlbumApp extends StatefulWidget {
  const AlbumApp({super.key, required this.store});
  final AppStore store;
  @override
  State<AlbumApp> createState() => _AlbumAppState();
}

class _AlbumAppState extends State<AlbumApp> {
  static const pageTitles = ['票夹', '准备清单', '成就图鉴'];
  int selected = 1;

  void switchTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => selected = index);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.store.preferences,
    builder: (context, preferences, _) => _buildApp(preferences),
  );

  Widget _buildApp(AlbumPreferences preferences) {
    final theme = albumTheme(preferences);
    final colors = theme.colorScheme;
    final settings = Builder(
      builder: (context) => IconButton(
        tooltip: '设置',
        onPressed: () => openPage(context, SettingsPage(store: widget.store)),
        icon: const Icon(Icons.settings_outlined),
      ),
    );
    return MaterialApp(
      title: '证件集邮册',
      theme: theme,
      builder: (context, child) {
        if (preferences.fontSize == AlbumFontSize.standard) return child!;
        final media = MediaQuery.of(context);
        final scale =
            media.textScaler.scale(16) / 16 * preferences.fontSize.scale;
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        );
      },
      debugShowCheckedModeBanner: false,
      locale: const Locale('zh', 'CN'),
      supportedLocales: const [Locale('zh', 'CN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        appBar: AppBar(
          toolbarHeight: 50,
          titleSpacing: preferences.leftHanded ? 0 : 20,
          leading: preferences.leftHanded ? settings : null,
          title: Text(
            pageTitles[selected],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          actions: [
            if (selected == 2)
              ListenableBuilder(
                listenable: widget.store,
                builder: (context, _) {
                  final store = widget.store;
                  final catalog = store.catalog;
                  return Label(
                    '已点亮 ${catalog.where(store.isLit).length} / ${catalog.length}',
                  );
                },
              ),
            if (!preferences.leftHanded) settings,
            const SizedBox(width: 10),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: selected,
            children: [
              DocumentWallet(store: widget.store),
              PreparationPage(
                store: widget.store,
                onBrowse: () => switchTab(2),
              ),
              AchievementPage(store: widget.store),
            ],
          ),
        ),
        floatingActionButtonLocation: preferences.leftHanded
            ? FloatingActionButtonLocation.startFloat
            : FloatingActionButtonLocation.endFloat,
        floatingActionButton: selected == 0
            ? Builder(
                builder: (context) => FloatingActionButton(
                  tooltip: '添加证件',
                  shape: const CircleBorder(),
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  onPressed: () =>
                      openPage(context, DocumentEditor(store: widget.store)),
                  child: const Icon(Icons.add),
                ),
              )
            : null,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.outline)),
          ),
          child: NavigationBar(
            selectedIndex: selected,
            onDestinationSelected: switchTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.confirmation_number_outlined),
                selectedIcon: Icon(Icons.confirmation_number),
                label: '票夹',
              ),
              NavigationDestination(
                icon: Icon(Icons.playlist_add_check_outlined),
                selectedIcon: Icon(Icons.playlist_add_check),
                label: '准备中',
              ),
              NavigationDestination(
                icon: Icon(Icons.workspace_premium_outlined),
                selectedIcon: Icon(Icons.workspace_premium),
                label: '点亮',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.store});
  final AppStore store;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late Future<int> bytes = widget.store.bytesUsed();
  bool clearing = false;
  bool savingPreferences = false;

  Future<void> updatePreferences(AlbumPreferences value) async {
    if (savingPreferences) return;
    setState(() => savingPreferences = true);
    try {
      await widget.store.putPreferences(value);
    } catch (_) {
      if (mounted) message(context, '设置保存失败，请重试');
    } finally {
      if (mounted) setState(() => savingPreferences = false);
    }
  }

  Future<void> clear() async {
    if (clearing ||
        !await confirm(context, '清空本机资料？', '证书进度、自建证书、证件与图片都会从此设备删除。')) {
      return;
    }
    if (!mounted || clearing) return;
    setState(() => clearing = true);
    try {
      final remindersCleared = await widget.store.clearAll();
      if (mounted) {
        message(context, remindersCleared ? '本机资料已清空' : '本机资料已清空，旧提醒取消失败');
      }
    } catch (_) {
      if (mounted) message(context, '清空失败，请重试');
    } finally {
      if (mounted) {
        setState(() {
          clearing = false;
          bytes = widget.store.bytesUsed();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('设置')),
    body: PageList(
      children: [
        ValueListenableBuilder(
          valueListenable: widget.store.preferences,
          builder: (context, preferences, _) => Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('夜间模式'),
                  value: preferences.nightMode,
                  onChanged: savingPreferences
                      ? null
                      : (value) => updatePreferences(
                          preferences.copyWith(nightMode: value),
                        ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('皮肤切换'),
                  trailing: DropdownButton<AlbumSkin>(
                    value: preferences.skin,
                    items: [
                      for (final skin in AlbumSkin.values)
                        DropdownMenuItem(value: skin, child: Text(skin.label)),
                    ],
                    onChanged: savingPreferences
                        ? null
                        : (value) {
                            if (value != null) {
                              updatePreferences(
                                preferences.copyWith(skin: value),
                              );
                            }
                          },
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('左手模式'),
                  subtitle: const Text('将添加和设置移到左侧'),
                  value: preferences.leftHanded,
                  onChanged: savingPreferences
                      ? null
                      : (value) => updatePreferences(
                          preferences.copyWith(leftHanded: value),
                        ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('字体大小'),
                  trailing: DropdownButton<AlbumFontSize>(
                    value: preferences.fontSize,
                    items: [
                      for (final size in AlbumFontSize.values)
                        DropdownMenuItem(value: size, child: Text(size.label)),
                    ],
                    onChanged: savingPreferences
                        ? null
                        : (value) {
                            if (value != null) {
                              updatePreferences(
                                preferences.copyWith(fontSize: value),
                              );
                            }
                          },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SectionTitle('本机资料'),
        Panel(
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.storage_outlined),
                title: const Text('数据占用'),
                trailing: FutureBuilder<int>(
                  future: bytes,
                  builder: (context, snapshot) => Text(
                    snapshot.data == null
                        ? '—'
                        : '${(snapshot.data! / 1024).toStringAsFixed(1)} KB',
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.delete_outline,
                  color: albumColors(context).error,
                ),
                title: Text(clearing ? '正在清空…' : '清空本机资料'),
                onTap: clearing ? null : clear,
              ),
            ],
          ),
        ),
        const SectionTitle('关于证件集邮册'),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '试用版 0.4.14',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 9),
              Text(
                '点亮表示你自行记录已取得。报名和办理以当期当地规定为准。',
                style: TextStyle(
                  color: albumColors(context).onSurfaceVariant,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                '资料仅在本机加密保存。卸载应用后，本机记录和证件无法恢复。',
                style: TextStyle(
                  color: albumColors(context).onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
