/// Response model for `GET /api/v1/health`.
class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.service,
    required this.version,
    required this.environment,
    required this.currency,
    required this.timezone,
    required this.dateFormat,
    required this.serverDateIst,
    required this.serverDatetimeIst,
    required this.dbConnected,
    required this.dbDialect,
    this.foreignKeysEnabled,
    this.migrationRevision,
  });

  final String status;
  final String service;
  final String version;
  final String environment;
  final String currency;
  final String timezone;
  final String dateFormat;
  final String serverDateIst;
  final String serverDatetimeIst;
  final bool dbConnected;
  final String dbDialect;
  final bool? foreignKeysEnabled;
  final String? migrationRevision;

  bool get isHealthy => status == 'ok' && dbConnected;

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    final db = (json['database'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    return HealthStatus(
      status: json['status']?.toString() ?? 'degraded',
      service: json['service']?.toString() ?? 'SpendWise API',
      version: json['version']?.toString() ?? 'unknown',
      environment: json['environment']?.toString() ?? 'unknown',
      currency: json['currency']?.toString() ?? 'INR',
      timezone: json['timezone']?.toString() ?? 'Asia/Kolkata',
      dateFormat: json['date_format']?.toString() ?? 'DD/MM/YYYY',
      serverDateIst: json['server_date_ist']?.toString() ?? '--/--/----',
      serverDatetimeIst: json['server_datetime_ist']?.toString() ?? '',
      dbConnected: db['connected'] == true,
      dbDialect: db['dialect']?.toString() ?? 'unknown',
      foreignKeysEnabled: db['foreign_keys_enabled'] is bool
          ? db['foreign_keys_enabled'] as bool
          : null,
      migrationRevision: db['migration_revision']?.toString(),
    );
  }
}
