import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class ReminderConfig {
  const ReminderConfig({
    required this.frequency,
    required this.reminderDay,
    required this.reminderMonth,
    this.reminderWeekday,
    required this.isEnabled,
    this.updatedBy,
  });

  final String frequency; // 'annual' | 'monthly' | 'weekly'
  final int reminderDay;
  final int reminderMonth;
  final int? reminderWeekday; // 1=Lundi … 7=Dimanche
  final bool isEnabled;
  final String? updatedBy;

  factory ReminderConfig.fromJson(Map<String, dynamic> json) => ReminderConfig(
        frequency: json['frequency'] as String? ?? 'annual',
        reminderDay: json['reminder_day'] as int? ?? 1,
        reminderMonth: json['reminder_month'] as int? ?? 11,
        reminderWeekday: json['reminder_weekday'] as int?,
        isEnabled: json['is_enabled'] as bool? ?? true,
        updatedBy: json['updated_by'] as String?,
      );
}

class ReminderConfigNotifier extends AsyncNotifier<ReminderConfig> {
  @override
  Future<ReminderConfig> build() async {
    final client = ref.read(httpClientProvider);
    final data = await client.get(ApiConstants.annualReportReminderConfig);
    return ReminderConfig.fromJson(data as Map<String, dynamic>);
  }

  Future<void> saveConfig({
    required String frequency,
    required int day,
    required int month,
    int? weekday,
    required bool enabled,
  }) async {
    final client = ref.read(httpClientProvider);
    final body = <String, dynamic>{
      'frequency': frequency,
      'reminder_day': day,
      'reminder_month': month,
      'is_enabled': enabled,
    };
    if (weekday != null) body['reminder_weekday'] = weekday;
    final data = await client.patch(ApiConstants.annualReportReminderConfig, body: body);
    state = AsyncData(ReminderConfig.fromJson(data as Map<String, dynamic>));
  }
}

final reminderConfigProvider =
    AsyncNotifierProvider<ReminderConfigNotifier, ReminderConfig>(
        ReminderConfigNotifier.new);
