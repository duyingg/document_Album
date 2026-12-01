import 'package:document_album/app_preferences.dart';
import 'package:document_album/app_store.dart';
import 'package:document_album/catalog.dart';
import 'package:document_album/certificate_pages.dart';
import 'package:document_album/document_pages.dart';
import 'package:document_album/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryStore extends AppStore {
  final appearance = ValueNotifier(const AlbumPreferences());

  @override
  Future<void> save() async => notifyListeners();

  @override
  ValueNotifier<AlbumPreferences> get preferences => appearance;

  @override
  Future<void> putPreferences(AlbumPreferences value) async {
    appearance.value = value;
  }

  @override
  Future<int> bytesUsed() async => 0;
}

void main() {
  Future<void> tapNav(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  void phone(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('成就未点亮时为灰色，手动点亮后变彩色并离开准备清单', (tester) async {
    phone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(AlbumApp(store: store));
    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.selectedIndex, 1);
    expect(
      navBar.destinations.cast<NavigationDestination>().map(
        (item) => item.label,
      ),
      ['票夹', '准备中', '点亮'],
    );
    expect(find.text('准备清单'), findsOneWidget);
    final appBar = find.byType(AppBar);
    expect(
      find.descendant(of: appBar, matching: find.text('准备清单')),
      findsOneWidget,
    );
    expect(find.text('证件集邮册'), findsNothing);
    expect(find.byIcon(Icons.auto_awesome), findsNothing);
    await tester.tap(find.text('查看成就图鉴'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: appBar, matching: find.text('成就图鉴')),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextField, '搜索证件、证书或关键词'),
      '普通话',
    );
    await tester.pumpAndSettle();
    final badge = find.descendant(
      of: find.byKey(const ValueKey('achievement-putonghua')),
      matching: find.byType(AnimatedContainer),
    );
    Color badgeColor() =>
        (tester.widget<AnimatedContainer>(badge).decoration! as ShapeDecoration)
            .color!;
    Color grayscale = badgeColor();
    expect(grayscale.r, grayscale.g);
    expect(grayscale.g, grayscale.b);
    expect(find.text('已点亮 0 / 43'), findsOneWidget);
    await tester.tap(find.text('普通话水平测试'));
    await tester.pumpAndSettle();
    expect(find.text('类别 · 技能考试'), findsOneWidget);
    expect(find.text('证书能干什么'), findsOneWidget);
    expect(find.text('证明了什么'), findsOneWidget);
    for (final label in ['报名资格', '取证分数', '岗位等级']) {
      final condition = find.widgetWithText(CheckboxListTile, label);
      await tester.scrollUntilVisible(condition, 200);
      await tester.tap(condition);
      await tester.pumpAndSettle();
    }
    expect(store.certificates['putonghua']!.checked, hasLength(3));
    expect(store.certificates['putonghua']!.status, '准备中');
    await tester.scrollUntilVisible(find.text('查分取证'), 200);
    expect(find.text('资料来源'), findsNothing);
    expect(find.text('我的记录'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapNav(tester, '准备中');
    expect(find.text('普通话水平测试'), findsOneWidget);
    final list = find.byType(PreparationPage);
    expect(find.descendant(of: list, matching: find.text('准备中')), findsNothing);
    expect(
      find.descendant(of: list, matching: find.textContaining('已确认')),
      findsNothing,
    );
    await tester.tap(find.text('普通话水平测试'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('点亮证书'));
    await tester.pumpAndSettle();
    expect(find.text('撤销点亮'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('普通话水平测试'), findsNothing);
    await tapNav(tester, '票夹');
    expect(find.text('票夹是空的'), findsOneWidget);
    expect(store.documents, isEmpty);
    await tapNav(tester, '点亮');
    expect(find.text('已点亮 1 / 43'), findsOneWidget);
    expect(badgeColor(), isNot(grayscale));
    await tester.tap(find.text('普通话水平测试'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('撤销点亮'));
    await tester.pumpAndSettle();
    expect(store.certificates['putonghua']!.status, '准备中');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('已点亮 0 / 43'), findsOneWidget);
    expect(badgeColor(), grayscale);
  });

  testWidgets('基础证件可筛选、看离线样图并独立点亮', (tester) async {
    phone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(AlbumApp(store: store));
    await tapNav(tester, '点亮');
    await tester.tap(find.widgetWithText(ChoiceChip, '基础证件'));
    await tester.pumpAndSettle();
    for (final name in ['居民身份证', '银行卡（借记卡）', '中国普通护照']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('普通话水平测试'), findsNothing);
    await tester.tap(find.text('居民身份证'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看样图'));
    await tester.pumpAndSettle();
    expect(find.text('居民身份证人像面公开样张'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('点亮证件'));
    await tester.pumpAndSettle();
    expect(store.certificates['resident_id']?.status, '已取得');
    expect(store.documents, isEmpty);
  });

  testWidgets('图鉴可用常见简称搜索新增证件和职业资格', (tester) async {
    phone(tester);
    await tester.pumpWidget(AlbumApp(store: MemoryStore()));
    await tapNav(tester, '点亮');
    final search = find.widgetWithText(TextField, '搜索证件、证书或关键词');
    await tester.enterText(search, '驾照');
    await tester.pumpAndSettle();
    await tester.tap(find.text('机动车驾驶证'));
    await tester.pumpAndSettle();
    expect(find.text('证件详情'), findsOneWidget);
    expect(find.text('类别 · 出行证件'), findsOneWidget);
    expect(find.text('点亮证件'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.enterText(search, '一建');
    await tester.pumpAndSettle();
    expect(find.text('一级建造师职业资格证书'), findsOneWidget);
    expect(find.text('机动车驾驶证'), findsNothing);
  });

  test('内置图鉴的 43 个条目都有可离线读取的样图', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final samples = builtInCertificates.map((item) => item.sample).nonNulls;
    expect(builtInCertificates, hasLength(43));
    expect(
      builtInCertificates.any((item) => item.id == 'divorce_certificate'),
      isFalse,
    );
    expect(samples, hasLength(builtInCertificates.length));
    final assets = samples.map((sample) => sample.asset).toSet();
    expect(assets, hasLength(34));
    for (final asset in assets) {
      final data = await rootBundle.load(asset);
      expect(data.lengthInBytes, greaterThan(1000));
    }
  });

  testWidgets('票夹直接展示主动添加的票件，支持筛选和查看号码', (tester) async {
    phone(tester);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('document_album/native');
    messenger.setMockMethodCallHandler(channel, (call) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final store = MemoryStore();
    await tester.pumpWidget(AlbumApp(store: store));
    await tapNav(tester, '票夹');
    expect(find.byType(TextField), findsNothing);
    expect(find.text('票夹是空的'), findsOneWidget);
    expect(find.text('已收纳'), findsNothing);
    final add = find.byType(FloatingActionButton);
    expect(tester.widget<FloatingActionButton>(add).shape, isA<CircleBorder>());
    expect(tester.getRect(add).right, greaterThan(300));
    expect(
      tester.getRect(add).bottom,
      lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('证件类型'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '证件名称 *'), '测试证件');
    await tester.enterText(
      find.widgetWithText(TextField, '证件号码'),
      'TEST-12345678',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存证件'));
    await tester.pumpAndSettle();
    expect(store.documents.single.name, '测试证件');
    await tapNav(tester, '点亮');
    await tapNav(tester, '票夹');
    await tester.tap(find.widgetWithText(ChoiceChip, '银行卡'));
    await tester.pumpAndSettle();
    expect(find.text('没有匹配的票件'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '身份证'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('测试证件'));
    await tester.pumpAndSettle();
    expect(find.text('•••• 5678'), findsOneWidget);
    expect(find.text('TEST-12345678'), findsNothing);
    await tester.tap(find.text('显示 15 秒'));
    await tester.pumpAndSettle();
    expect(find.text('TEST-12345678'), findsOneWidget);
    await tester.pump(const Duration(seconds: 15));
    expect(find.text('TEST-12345678'), findsNothing);
  });

  for (final (result, feedback) in [
    ('scheduled', '证件已保存，已安排到期提醒'),
    ('datesPassed', '证件已保存，所选提醒时间已过'),
    ('permissionDenied', '证件已保存，开启系统通知后可重新设置提醒'),
  ]) {
    testWidgets('证件保存成功后反馈到期提醒结果 $result', (tester) async {
      phone(tester);
      const channel = MethodChannel('document_album/native');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'schedule') return result;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final store = MemoryStore();
      final item = DocumentItem(
        id: 'test',
        type: '其他',
        name: '测试证件',
        expiry: '2035-12-01',
        reminderDays: [7],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => DocumentEditor(store: store, item: item),
                  ),
                ),
                child: const Text('编辑'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存证件'));
      await tester.pumpAndSettle();
      expect(store.documents.single.name, '测试证件');
      expect(find.text(feedback), findsOneWidget);
    });
  }

  testWidgets('外观设置即时更新主题、字体和票夹按钮位置', (tester) async {
    phone(tester);
    final store = MemoryStore();
    await tester.pumpWidget(AlbumApp(store: store));
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    final night = find.widgetWithText(SwitchListTile, '夜间模式');
    final appearance = tester.element(night);
    expect(Theme.of(appearance).brightness, Brightness.light);
    await tester.tap(night);
    await tester.pumpAndSettle();
    expect(Theme.of(appearance).brightness, Brightness.dark);
    final paperAccent = Theme.of(appearance).colorScheme.primary;

    await tester.tap(find.text('纸蓝'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('松绿').last);
    await tester.pumpAndSettle();
    expect(store.preferences.value.skin, AlbumSkin.pine);
    expect(Theme.of(appearance).colorScheme.primary, isNot(paperAccent));

    await tester.tap(find.text('标准'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('特大').last);
    await tester.pumpAndSettle();
    expect(
      MediaQuery.textScalerOf(appearance).scale(20),
      closeTo(20 * AlbumFontSize.extraLarge.scale, .001),
    );

    await tester.tap(find.widgetWithText(SwitchListTile, '左手模式'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapNav(tester, '票夹');
    expect(tester.getTopLeft(find.byTooltip('设置')).dx, lessThan(60));
    expect(
      tester.getTopLeft(find.byType(FloatingActionButton)).dx,
      lessThan(70),
    );
    await tapNav(tester, '点亮');
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}
