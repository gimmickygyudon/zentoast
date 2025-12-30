import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zentoast/zentoast.dart';

// Mock storage for testing
class MockToastStorage implements ToastStorage {
  final List<ToastLog> logs = [];

  @override
  Future<void> save(ToastLog log) async {
    logs.add(log);
  }

  @override
  Future<List<ToastLog>> search({String? query, List<String>? tags}) async {
    return logs.where((log) {
      if (tags != null && tags.isNotEmpty) {
        if (!tags.any((tag) => log.tags.contains(tag))) {
          return false;
        }
      }
      if (query != null) {
         final lowerQuery = query.toLowerCase();
         // Simple mock search
         return log.tags.any((t) => t.toLowerCase().contains(lowerQuery)) ||
             log.payload.values.any((v) =>
                v.toString().toLowerCase().contains(lowerQuery));
      }
      return true;
    }).toList();
  }
}

void main() {
  group('ZenToast Logging', () {
    late MockToastStorage mockStorage;

    setUp(() async {
      mockStorage = MockToastStorage();
      await ZenToast.init(storage: mockStorage, keysToSave: []);
    });

    test('saves toast with payload and tags', () async {
      final toast = Toast(
        builder: (_) => Container(),
        tags: ['info', 'system'],
        payload: {'message': 'Hello', 'code': 123},
      );

      await ZenToast.instance.log(toast);

      expect(mockStorage.logs.length, 1);
      final log = mockStorage.logs.first;
      expect(log.tags, containsAll(['info', 'system']));
      expect(log.payload['message'], 'Hello');
      expect(log.payload['code'], 123);
    });

    test('filters payload based on keysToSave', () async {
      await ZenToast.init(storage: mockStorage, keysToSave: ['message']);

      final toast = Toast(
        builder: (_) => Container(),
        payload: {'message': 'Hello', 'secret': 'hidden'},
      );

      await ZenToast.instance.log(toast);

      expect(mockStorage.logs.length, 1);
      final log = mockStorage.logs.first;
      expect(log.payload.containsKey('message'), true);
      expect(log.payload.containsKey('secret'), false);
    });

    test('can update keysToSave at runtime', () async {
      ZenToast.updateKeysToSave(['secret']);

      final toast = Toast(
        builder: (_) => Container(),
        payload: {'message': 'Hello', 'secret': 'visible'},
      );

      await ZenToast.instance.log(toast);

      final log = mockStorage.logs.first;
      expect(log.payload.containsKey('secret'), true);
      expect(log.payload.containsKey('message'), false);
    });

    test('search filters by tags', () async {
       final toast1 = Toast(
        builder: (_) => Container(),
        tags: ['error'],
        payload: {'msg': 'Error 1'},
      );
      final toast2 = Toast(
        builder: (_) => Container(),
        tags: ['info'],
        payload: {'msg': 'Info 1'},
      );

      await ZenToast.instance.log(toast1);
      await ZenToast.instance.log(toast2);

      final results = await ZenToast.getLogs(tags: ['error']);
      expect(results.length, 1);
      expect(results.first.tags, contains('error'));
    });
  });
}
