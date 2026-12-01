import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import 'app_preferences.dart';
import 'catalog.dart';

enum DocumentReminderResult {
  none,
  scheduled,
  datesPassed,
  permissionDenied,
  unavailable,
}

class NativeBridge {
  static const _channel = MethodChannel('document_album/native');

  static Future<String> key() async =>
      (await _channel.invokeMethod<String>('key'))!;
  static Future<Uint8List?> image(String source) async {
    final raw = await _channel.invokeMethod<String>('image', {
      'source': source,
    });
    return raw == null ? null : base64Decode(raw);
  }

  static Future<DocumentReminderResult> schedule(DocumentItem item) async {
    final result = await _channel.invokeMethod<String>('schedule', {
      'id': item.id,
      'expiry': item.expiry,
      'days': item.reminderDays,
    });
    return switch (result) {
      'scheduled' => DocumentReminderResult.scheduled,
      'datesPassed' => DocumentReminderResult.datesPassed,
      'permissionDenied' => DocumentReminderResult.permissionDenied,
      _ => DocumentReminderResult.unavailable,
    };
  }

  static Future<void> cancel(String id) =>
      _channel.invokeMethod<void>('cancel', {'id': id});
  static Future<void> clear() => _channel.invokeMethod<void>('clear');
  static Future<void> excludeBackup(String path) =>
      _channel.invokeMethod<void>('excludeBackup', {'path': path});
}

class UserCertificate {
  UserCertificate({
    required this.id,
    this.status = '想获取',
    this.checked = const [],
    this.note = '',
    this.targetDate = '',
    this.acquiredDate = '',
    this.number = '',
    this.expiry = '',
    this.issuer = '',
    this.image = '',
  });
  final String id;
  String status;
  List<String> checked;
  String note;
  String targetDate;
  String acquiredDate;
  String number;
  String expiry;
  String issuer;
  String image;

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'checked': checked,
    'note': note,
    'targetDate': targetDate,
    'acquiredDate': acquiredDate,
    'number': number,
    'expiry': expiry,
    'issuer': issuer,
    'image': image,
  };
  factory UserCertificate.fromJson(Map<String, dynamic> j) => UserCertificate(
    id: j['id'] as String,
    status: j['status'] as String? ?? '想获取',
    checked: List<String>.from(j['checked'] as List? ?? []),
    note: j['note'] as String? ?? '',
    targetDate: j['targetDate'] as String? ?? '',
    acquiredDate: j['acquiredDate'] as String? ?? '',
    number: j['number'] as String? ?? '',
    expiry: j['expiry'] as String? ?? '',
    issuer: j['issuer'] as String? ?? '',
    image: j['image'] as String? ?? '',
  );
}

class DocumentItem {
  DocumentItem({
    required this.id,
    required this.type,
    required this.name,
    this.holder = '',
    this.number = '',
    this.issuer = '',
    this.issued = '',
    this.expiry = '',
    this.note = '',
    this.images = const [],
    this.reminderDays = const [],
  });
  final String id;
  String type;
  String name;
  String holder;
  String number;
  String issuer;
  String issued;
  String expiry;
  String note;
  List<String> images;
  List<int> reminderDays;

  String get maskedNumber {
    if (number.isEmpty) return '';
    final compact = number.replaceAll(' ', '');
    return '•••• ${compact.length <= 4 ? compact : compact.substring(compact.length - 4)}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'name': name,
    'holder': holder,
    'number': number,
    'issuer': issuer,
    'issued': issued,
    'expiry': expiry,
    'note': note,
    'images': images,
    'reminderDays': reminderDays,
  };
  factory DocumentItem.fromJson(Map<String, dynamic> j) => DocumentItem(
    id: j['id'] as String,
    type: j['type'] as String? ?? '其他',
    name: j['name'] as String? ?? '',
    holder: j['holder'] as String? ?? '',
    number: j['number'] as String? ?? '',
    issuer: j['issuer'] as String? ?? '',
    issued: j['issued'] as String? ?? '',
    expiry: j['expiry'] as String? ?? '',
    note: j['note'] as String? ?? '',
    images: List<String>.from(j['images'] as List? ?? []),
    reminderDays: List<int>.from(j['reminderDays'] as List? ?? []),
  );
}

class AppStore extends ChangeNotifier {
  final _cipher = AesGcm.with256bits();
  late SecretKey _key;
  late File _file;
  Future<void> _pending = Future.value();
  Future<void> _pendingMutation = Future.value();
  Future<void> _pendingPreferences = Future.value();
  final _preferences = ValueNotifier(const AlbumPreferences());
  bool ready = false;
  final custom = <Certificate>[];
  final certificates = <String, UserCertificate>{};
  final documents = <DocumentItem>[];

  List<Certificate> get catalog => [...builtInCertificates, ...custom];

  bool isLit(Certificate item) => certificates[item.id]?.status == '已取得';

  ValueListenable<AlbumPreferences> get preferences => _preferences;
  File get _preferencesFile => File('${_file.path}.appearance');

  Certificate? certificate(String id) {
    for (final c in catalog) {
      if (c.id == id) return c;
    }
    return null;
  }

  static String newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

  Future<void> init() async {
    _key = SecretKey(base64Decode(await NativeBridge.key()));
    final dir = await getApplicationSupportDirectory();
    _file = File('${dir.path}${Platform.pathSeparator}private.v1');
    await _load();
  }

  @visibleForTesting
  Future<void> initWith(File file, SecretKey key) async {
    _file = file;
    _key = key;
    await _load();
  }

  Future<void> _load() async {
    if (await _file.exists()) {
      final data =
          jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
      final box = SecretBox(
        base64Decode(data['body'] as String),
        nonce: base64Decode(data['nonce'] as String),
        mac: Mac(base64Decode(data['mac'] as String)),
      );
      final plain = await _cipher.decrypt(box, secretKey: _key);
      final root = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
      custom.addAll(
        (root['custom'] as List? ?? []).map(
          (e) => Certificate.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
      for (final e in root['certificates'] as List? ?? []) {
        final record = UserCertificate.fromJson(
          Map<String, dynamic>.from(e as Map),
        );
        certificates[record.id] = record;
      }
      documents.addAll(
        (root['documents'] as List? ?? []).map(
          (e) => DocumentItem.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    }
    final file = _preferencesFile;
    if (await file.exists()) {
      try {
        final json = jsonDecode(await file.readAsString());
        if (json is Map<String, dynamic>) {
          _preferences.value = AlbumPreferences.fromJson(json);
        }
      } on FormatException {
        // Fall back to the default appearance if the preferences are invalid.
      } on FileSystemException {
        // Keep the main vault accessible if the appearance file is unreadable.
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> putPreferences(AlbumPreferences value) {
    _pendingPreferences = _pendingPreferences.catchError((Object _) {}).then((
      _,
    ) async {
      final file = _preferencesFile;
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(jsonEncode(value.toJson()), flush: true);
      await temporary.rename(file.path);
      _preferences.value = value;
    });
    return _pendingPreferences;
  }

  Future<void> save() {
    _pending = _pending
        .catchError((Object _) {})
        .then((_) async {
          final root = {
            'version': 1,
            'custom': custom.map((e) => e.toJson()).toList(),
            'certificates': certificates.values.map((e) => e.toJson()).toList(),
            'documents': documents.map((e) => e.toJson()).toList(),
          };
          final box = await _cipher.encrypt(
            utf8.encode(jsonEncode(root)),
            secretKey: _key,
          );
          final payload = jsonEncode({
            'nonce': base64Encode(box.nonce),
            'mac': base64Encode(box.mac.bytes),
            'body': base64Encode(box.cipherText),
          });
          final tmp = File('${_file.path}.tmp');
          await tmp.writeAsString(payload, flush: true);
          await tmp.rename(_file.path);
          if (Platform.isIOS) await NativeBridge.excludeBackup(_file.path);
        })
        .then((_) => notifyListeners());
    return _pending;
  }

  Future<T> _serializeMutation<T>(Future<T> Function() mutation) {
    final operation = _pendingMutation.then((_) => mutation());
    _pendingMutation = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<void> putCertificateRecord(String id, UserCertificate? record) =>
      _serializeMutation(() async {
        final original = certificates[id];
        if (record == null) {
          certificates.remove(id);
        } else {
          certificates[id] = record;
        }
        try {
          await save();
        } catch (_) {
          if (original == null) {
            certificates.remove(id);
          } else {
            certificates[id] = original;
          }
          rethrow;
        }
      });

  Future<void> putCustomCertificate(String id, Certificate? item) =>
      _serializeMutation(() async {
        final previous = custom.toList();
        final record = certificates[id];
        final index = custom.indexWhere((entry) => entry.id == id);
        if (item == null) {
          custom.removeWhere((entry) => entry.id == id);
          certificates.remove(id);
        } else if (index < 0) {
          custom.add(item);
        } else {
          custom[index] = item;
        }
        try {
          await save();
        } catch (_) {
          custom
            ..clear()
            ..addAll(previous);
          if (record != null) certificates[id] = record;
          rethrow;
        }
      });

  Future<DocumentReminderResult> upsertDocument(DocumentItem item) =>
      _serializeMutation(() async {
        final index = documents.indexWhere((d) => d.id == item.id);
        final previous = index < 0 ? null : documents[index];
        if (index < 0) {
          documents.add(item);
        } else {
          documents[index] = item;
        }
        try {
          await save();
        } catch (_) {
          if (previous == null) {
            documents.remove(item);
          } else {
            documents[index] = previous;
          }
          rethrow;
        }
        try {
          if (item.expiry.isNotEmpty && item.reminderDays.isNotEmpty) {
            return await NativeBridge.schedule(item);
          }
          await NativeBridge.cancel(item.id);
        } catch (_) {
          return DocumentReminderResult.unavailable;
        }
        return DocumentReminderResult.none;
      });

  Future<void> deleteDocument(String id) => _serializeMutation(() async {
    final index = documents.indexWhere((d) => d.id == id);
    if (index < 0) return;
    await NativeBridge.cancel(id);
    final previous = documents.removeAt(index);
    try {
      await save();
    } catch (_) {
      documents.insert(index, previous);
      rethrow;
    }
  });

  Future<bool> clearAll() => _serializeMutation(() async {
    await _pending.catchError((Object _) {});
    if (await _file.exists()) await _file.delete();
    custom.clear();
    certificates.clear();
    documents.clear();
    notifyListeners();
    try {
      await NativeBridge.clear();
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  });

  Future<int> bytesUsed() async =>
      await _file.exists() ? await _file.length() : 0;
}
