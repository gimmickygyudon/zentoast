import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:zentoast/src/toast.dart';

/// Represents a logged toast notification.
class ToastLog {
  /// Unique identifier of the toast.
  final String id;

  /// Timestamp when the toast was created.
  final DateTime timestamp;

  /// Tags associated with the toast.
  final List<String> tags;

  /// Payload data of the toast, filtered by configured keys.
  final Map<String, dynamic> payload;

  ToastLog({
    required this.id,
    required this.timestamp,
    required this.tags,
    required this.payload,
  });

  /// Creates a [ToastLog] from a map (e.g., from Hive).
  factory ToastLog.fromMap(Map<dynamic, dynamic> map) {
    return ToastLog(
      id: map['id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      tags: (map['tags'] as List).cast<String>(),
      payload: Map<String, dynamic>.from(map['payload'] as Map),
    );
  }

  /// Converts the [ToastLog] to a map for storage.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'tags': tags,
      'payload': payload,
    };
  }

  @override
  String toString() =>
      'ToastLog(id: $id, timestamp: $timestamp, tags: $tags, payload: $payload)';
}

/// Interface for storing and retrieving toast logs.
abstract class ToastStorage {
  /// Saves a toast log.
  Future<void> save(ToastLog log);

  /// Searches for toast logs based on tags and/or a query string.
  Future<List<ToastLog>> search({String? query, List<String>? tags});
}

/// A default implementation of [ToastStorage] using Hive (Community Edition).
class HiveToastStorage implements ToastStorage {
  static const String boxName = 'zentoast_logs';
  Box? _box;

  /// Initializes the Hive storage.
  Future<void> init() async {
    if (_box == null || !_box!.isOpen) {
      // Ensure Hive is initialized for Flutter environment.
      // This is safe to call multiple times.
      await Hive.initFlutter();
      _box = await Hive.openBox(boxName);
    }
  }

  @override
  Future<void> save(ToastLog log) async {
    await init();
    await _box!.put(log.id, log.toMap());
  }

  @override
  Future<List<ToastLog>> search({String? query, List<String>? tags}) async {
    await init();
    final allLogs = _box!.values.map((e) {
      if (e is Map) {
        return ToastLog.fromMap(e);
      }
      return null;
    }).whereType<ToastLog>();

    return allLogs.where((log) {
      bool matchesTags = true;
      if (tags != null && tags.isNotEmpty) {
        // Match if the log has at least one of the requested tags?
        // OR match if the log has ALL of the requested tags?
        // Usually filtering by tags implies "has any of these tags" or "has all".
        // Let's assume "has all" for stricter filtering, or "intersection is not empty" for broader.
        // Given "filter easily", let's check if the log's tags contain ANY of the search tags.
        matchesTags = tags.any((tag) => log.tags.contains(tag));
      }

      bool matchesQuery = true;
      if (query != null && query.isNotEmpty) {
        final lowerQuery = query.toLowerCase();
        // Search in payload values and tags
        matchesQuery = log.tags.any((t) => t.toLowerCase().contains(lowerQuery)) ||
            log.payload.values.any((v) =>
                v.toString().toLowerCase().contains(lowerQuery));
      }

      return matchesTags && matchesQuery;
    }).toList();
  }
}

/// The main entry point for ZenToast logging configuration.
class ZenToast {
  ZenToast._();

  static final ZenToast _instance = ZenToast._();
  static ZenToast get instance => _instance;

  ToastStorage _storage = HiveToastStorage();
  List<String> _keysToSave = [];
  bool _initialized = false;

  /// Returns the current storage implementation.
  ToastStorage get storage => _storage;

  /// Returns the currently configured keys to save.
  List<String> get keysToSave => List.unmodifiable(_keysToSave);

  /// Initializes the ZenToast logging system.
  ///
  /// [storage] - Custom storage implementation. If null, defaults to [HiveToastStorage].
  /// [keysToSave] - List of keys to extract from the toast payload. If empty, all keys might be saved depending on implementation (but logic below strictly filters).
  ///
  /// This should be called once at app startup.
  static Future<void> init({
    ToastStorage? storage,
    List<String> keysToSave = const [],
  }) async {
    if (storage != null) {
      _instance._storage = storage;
    }
    _instance._keysToSave = List.from(keysToSave);

    // Initialize default storage if needed
    if (_instance._storage is HiveToastStorage) {
       await (_instance._storage as HiveToastStorage).init();
    }

    _instance._initialized = true;
  }

  /// Updates the list of keys to save at runtime.
  static void updateKeysToSave(List<String> keys) {
    _instance._keysToSave = List.from(keys);
  }

  /// Logs a toast message.
  ///
  /// This is called automatically by [ToastProvider].
  Future<void> log(Toast toast) async {
    // If no payload and no tags, maybe we skip? Or just log existence?
    // Let's log if there is something to log.

    Map<String, dynamic> filteredPayload = {};
    if (toast.payload != null) {
      if (_keysToSave.isEmpty) {
        // If keysToSave is empty, should we save everything or nothing?
        // The requirement: "create a parameters which what keys it need to be saved for"
        // usually implies a whitelist.
        // However, if the user doesn't configure it, saving nothing is useless.
        // But defaults might be empty.
        // Let's assume if _keysToSave is empty, we save EVERYTHING (default behavior)
        // OR we save NOTHING.
        // "keys it need to be saved for" -> Whitelist.
        // "this parameters should be only initialize once and can be change during runtime."

        // Let's make a decision: If keysToSave is empty, save ALL payload.
        // Use '*' as a wildcard key?
        // Or strictly follow the whitelist. If I want to save everything, I pass nothing? No that's ambiguous.
        // Let's assume: If keysToSave is empty, save ALL.
        filteredPayload = Map.from(toast.payload!);
      } else {
        for (final key in _keysToSave) {
          if (toast.payload!.containsKey(key)) {
            filteredPayload[key] = toast.payload![key];
          }
        }
      }
    }

    final log = ToastLog(
      id: toast.id.toString(),
      timestamp: toast.creationTime,
      tags: toast.tags,
      payload: filteredPayload,
    );

    await _storage.save(log);
  }

  /// Retrieves logs based on filters.
  static Future<List<ToastLog>> getLogs({
    String? query,
    List<String>? tags,
  }) async {
    return _instance._storage.search(query: query, tags: tags);
  }
}
