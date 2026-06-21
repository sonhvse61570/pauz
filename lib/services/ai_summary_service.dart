import 'dart:convert';

import 'package:hive/hive.dart';

import 'reminder_policy.dart';

/// Result of the `ai-summary` edge function for a single day.
class AiSummary {
  const AiSummary({
    required this.summary,
    required this.focusTime,
    required this.interruptCount,
  });

  /// AI-written narrative of the day; empty when there is nothing to summarise.
  final String summary;

  /// Minutes spanned by the day's snapshots.
  final int focusTime;

  /// Number of snapshots captured that day.
  final int interruptCount;

  bool get isEmpty => summary.isEmpty;

  factory AiSummary.fromJson(Map<String, dynamic> json) => AiSummary(
    summary: (json['summary'] as String?) ?? '',
    focusTime: (json['focusTime'] as num?)?.toInt() ?? 0,
    interruptCount: (json['interruptCount'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'summary': summary,
    'focusTime': focusTime,
    'interruptCount': interruptCount,
  };
}

/// Invokes the `ai-summary` edge function for a day, returning its JSON body.
typedef AiSummaryInvoke =
    Future<Map<String, dynamic>> Function(String date, String locale);

/// Fetches the AI day-summary, caching one result per (day, locale) so the
/// edge function is called at most once per day per language.
class AiSummaryService {
  AiSummaryService({required this.cache, required this.invoke});

  static const _prefix = 'ai_summary_';

  final Box<String> cache;
  final AiSummaryInvoke invoke;

  String _key(DateTime day, String locale) =>
      '$_prefix${ReminderPolicy.dateKey(day)}_$locale';

  Future<AiSummary> forDay(DateTime day, String locale) async {
    final key = _key(day, locale);
    final cached = cache.get(key);
    if (cached != null) {
      return AiSummary.fromJson(
        jsonDecode(cached) as Map<String, dynamic>,
      );
    }
    final result = await invoke(ReminderPolicy.dateKey(day), locale);
    final summary = AiSummary.fromJson(result);
    // Only cache a real summary — an empty result (no snapshots yet, or the
    // function/key not configured) should be retried later in the day.
    if (summary.summary.isNotEmpty) {
      await cache.put(key, jsonEncode(summary.toJson()));
    }
    return summary;
  }
}
