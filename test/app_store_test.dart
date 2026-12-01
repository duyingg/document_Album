import 'dart:async';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:document_album/app_preferences.dart';
import 'package:document_album/app_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('清空后发起的保存会在重启后保留', () async {
    final dir = await Directory.systemTemp.createTemp('album-clear-save-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}${Platform.pathSeparator}private.v1');
    final key = SecretKey(List<int>.filled(32, 0));
    final store = AppStore();
    await store.initWith(file, key);
    store.documents.add(DocumentItem(id: 'old', type: '其他', name: '旧证件'));
    await store.save();

    final cleanupStarted = Completer<void>();
    final releaseCleanup = Completer<void>();
    const channel = MethodChannel('document_album/native');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'clear' || call.arguments?['id'] == 'old') {
        if (!cleanupStarted.isCompleted) cleanupStarted.complete();
        await releaseCleanup.future;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final clear = store.clearAll();
    await cleanupStarted.future;
    final save = store.upsertDocument(
      DocumentItem(id: 'new', type: '其他', name: '新证件'),
    );
    releaseCleanup.complete();
    await Future.wait([clear, save]);

    final restored = AppStore();
    await restored.initWith(file, key);
    expect(restored.documents.map((item) => item.id), ['new']);
  });

  test('证件资料加密落盘，重启后可读取', () async {
    final dir = await Directory.systemTemp.createTemp('star-cert-store-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}${Platform.pathSeparator}private.v1');
    final key = SecretKey(List<int>.generate(32, (i) => i));
    final first = AppStore();
    await first.initWith(file, key);
    first.documents.add(
      DocumentItem(
        id: 'one',
        type: '银行卡',
        name: '储蓄卡',
        number: '6222000012345678',
      ),
    );
    await first.save();
    first.documents.first.note = '只写普通备注';
    await first.save();
    final disk = await file.readAsString();
    expect(disk, isNot(contains('6222000012345678')));
    expect(disk, isNot(contains('只写普通备注')));

    final second = AppStore();
    await second.initWith(file, key);
    expect(second.documents.single.maskedNumber, '•••• 5678');
    expect(second.documents.single.note, '只写普通备注');
  });

  test('重启后保留上次保存的外观设置', () async {
    final dir = await Directory.systemTemp.createTemp('album-preferences-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}${Platform.pathSeparator}private.v1');
    final key = SecretKey(List<int>.filled(32, 0));
    final first = AppStore();
    await first.initWith(file, key);
    const preferences = AlbumPreferences(
      nightMode: true,
      skin: AlbumSkin.clay,
      leftHanded: true,
      fontSize: AlbumFontSize.large,
    );
    await Future.wait([
      first.putPreferences(const AlbumPreferences(skin: AlbumSkin.pine)),
      first.putPreferences(preferences),
    ]);
    final restored = AppStore();
    await restored.initWith(file, key);
    expect(restored.preferences.value.toJson(), preferences.toJson());
    expect(await restored.bytesUsed(), 0);
  });
}
