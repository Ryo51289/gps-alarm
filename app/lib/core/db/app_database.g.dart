// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $TripsTable extends Trips with TableInfo<$TripsTable, TripRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TripsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destinationNameMeta = const VerificationMeta(
    'destinationName',
  );
  @override
  late final GeneratedColumn<String> destinationName = GeneratedColumn<String>(
    'destination_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destinationDetailMeta = const VerificationMeta(
    'destinationDetail',
  );
  @override
  late final GeneratedColumn<String> destinationDetail =
      GeneratedColumn<String>(
        'destination_detail',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DestinationKind, String>
  destinationKind = GeneratedColumn<String>(
    'destination_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<DestinationKind>($TripsTable.$converterdestinationKind);
  static const VerificationMeta _destLatMeta = const VerificationMeta(
    'destLat',
  );
  @override
  late final GeneratedColumn<double> destLat = GeneratedColumn<double>(
    'dest_lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destLngMeta = const VerificationMeta(
    'destLng',
  );
  @override
  late final GeneratedColumn<double> destLng = GeneratedColumn<double>(
    'dest_lng',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DestinationSource, String>
  destSource = GeneratedColumn<String>(
    'dest_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<DestinationSource>($TripsTable.$converterdestSource);
  @override
  late final GeneratedColumnWithTypeConverter<AlarmModeMsg, String> mode =
      GeneratedColumn<String>(
        'mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AlarmModeMsg>($TripsTable.$convertermode);
  static const VerificationMeta _distanceThresholdMMeta =
      const VerificationMeta('distanceThresholdM');
  @override
  late final GeneratedColumn<int> distanceThresholdM = GeneratedColumn<int>(
    'distance_threshold_m',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeThresholdMinMeta = const VerificationMeta(
    'timeThresholdMin',
  );
  @override
  late final GeneratedColumn<int> timeThresholdMin = GeneratedColumn<int>(
    'time_threshold_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _preAlertEnabledMeta = const VerificationMeta(
    'preAlertEnabled',
  );
  @override
  late final GeneratedColumn<bool> preAlertEnabled = GeneratedColumn<bool>(
    'pre_alert_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pre_alert_enabled" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<VehicleKindMsg, String>
  vehicleHint = GeneratedColumn<String>(
    'vehicle_hint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<VehicleKindMsg>($TripsTable.$convertervehicleHint);
  static const VerificationMeta _simulatedMeta = const VerificationMeta(
    'simulated',
  );
  @override
  late final GeneratedColumn<bool> simulated = GeneratedColumn<bool>(
    'simulated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("simulated" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<int> endedAt = GeneratedColumn<int>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TripOutcomeMsg?, String> result =
      GeneratedColumn<String>(
        'result',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TripOutcomeMsg?>($TripsTable.$converterresultn);
  @override
  late final GeneratedColumnWithTypeConverter<EndReasonMsg?, String> endReason =
      GeneratedColumn<String>(
        'end_reason',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<EndReasonMsg?>($TripsTable.$converterendReasonn);
  static const VerificationMeta _alarmAtMeta = const VerificationMeta(
    'alarmAt',
  );
  @override
  late final GeneratedColumn<int> alarmAt = GeneratedColumn<int>(
    'alarm_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AlarmReasonMsg?, String>
  alarmReason = GeneratedColumn<String>(
    'alarm_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<AlarmReasonMsg?>($TripsTable.$converteralarmReasonn);
  static const VerificationMeta _dismissedAtMeta = const VerificationMeta(
    'dismissedAt',
  );
  @override
  late final GeneratedColumn<int> dismissedAt = GeneratedColumn<int>(
    'dismissed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snoozeCountMeta = const VerificationMeta(
    'snoozeCount',
  );
  @override
  late final GeneratedColumn<int> snoozeCount = GeneratedColumn<int>(
    'snooze_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _travelledMMeta = const VerificationMeta(
    'travelledM',
  );
  @override
  late final GeneratedColumn<int> travelledM = GeneratedColumn<int>(
    'travelled_m',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<VehicleKindMsg?, String>
  vehicleGuess = GeneratedColumn<String>(
    'vehicle_guess',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<VehicleKindMsg?>($TripsTable.$convertervehicleGuessn);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    destinationName,
    destinationDetail,
    destinationKind,
    destLat,
    destLng,
    destSource,
    mode,
    distanceThresholdM,
    timeThresholdMin,
    preAlertEnabled,
    vehicleHint,
    simulated,
    startedAt,
    endedAt,
    result,
    endReason,
    alarmAt,
    alarmReason,
    dismissedAt,
    snoozeCount,
    travelledM,
    vehicleGuess,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trips';
  @override
  VerificationContext validateIntegrity(
    Insertable<TripRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('destination_name')) {
      context.handle(
        _destinationNameMeta,
        destinationName.isAcceptableOrUnknown(
          data['destination_name']!,
          _destinationNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_destinationNameMeta);
    }
    if (data.containsKey('destination_detail')) {
      context.handle(
        _destinationDetailMeta,
        destinationDetail.isAcceptableOrUnknown(
          data['destination_detail']!,
          _destinationDetailMeta,
        ),
      );
    }
    if (data.containsKey('dest_lat')) {
      context.handle(
        _destLatMeta,
        destLat.isAcceptableOrUnknown(data['dest_lat']!, _destLatMeta),
      );
    } else if (isInserting) {
      context.missing(_destLatMeta);
    }
    if (data.containsKey('dest_lng')) {
      context.handle(
        _destLngMeta,
        destLng.isAcceptableOrUnknown(data['dest_lng']!, _destLngMeta),
      );
    } else if (isInserting) {
      context.missing(_destLngMeta);
    }
    if (data.containsKey('distance_threshold_m')) {
      context.handle(
        _distanceThresholdMMeta,
        distanceThresholdM.isAcceptableOrUnknown(
          data['distance_threshold_m']!,
          _distanceThresholdMMeta,
        ),
      );
    }
    if (data.containsKey('time_threshold_min')) {
      context.handle(
        _timeThresholdMinMeta,
        timeThresholdMin.isAcceptableOrUnknown(
          data['time_threshold_min']!,
          _timeThresholdMinMeta,
        ),
      );
    }
    if (data.containsKey('pre_alert_enabled')) {
      context.handle(
        _preAlertEnabledMeta,
        preAlertEnabled.isAcceptableOrUnknown(
          data['pre_alert_enabled']!,
          _preAlertEnabledMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_preAlertEnabledMeta);
    }
    if (data.containsKey('simulated')) {
      context.handle(
        _simulatedMeta,
        simulated.isAcceptableOrUnknown(data['simulated']!, _simulatedMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('alarm_at')) {
      context.handle(
        _alarmAtMeta,
        alarmAt.isAcceptableOrUnknown(data['alarm_at']!, _alarmAtMeta),
      );
    }
    if (data.containsKey('dismissed_at')) {
      context.handle(
        _dismissedAtMeta,
        dismissedAt.isAcceptableOrUnknown(
          data['dismissed_at']!,
          _dismissedAtMeta,
        ),
      );
    }
    if (data.containsKey('snooze_count')) {
      context.handle(
        _snoozeCountMeta,
        snoozeCount.isAcceptableOrUnknown(
          data['snooze_count']!,
          _snoozeCountMeta,
        ),
      );
    }
    if (data.containsKey('travelled_m')) {
      context.handle(
        _travelledMMeta,
        travelledM.isAcceptableOrUnknown(data['travelled_m']!, _travelledMMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TripRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TripRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      destinationName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_name'],
      )!,
      destinationDetail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}destination_detail'],
      ),
      destinationKind: $TripsTable.$converterdestinationKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}destination_kind'],
        )!,
      ),
      destLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dest_lat'],
      )!,
      destLng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dest_lng'],
      )!,
      destSource: $TripsTable.$converterdestSource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}dest_source'],
        )!,
      ),
      mode: $TripsTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}mode'],
        )!,
      ),
      distanceThresholdM: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}distance_threshold_m'],
      ),
      timeThresholdMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_threshold_min'],
      ),
      preAlertEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pre_alert_enabled'],
      )!,
      vehicleHint: $TripsTable.$convertervehicleHint.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}vehicle_hint'],
        )!,
      ),
      simulated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}simulated'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at'],
      ),
      result: $TripsTable.$converterresultn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}result'],
        ),
      ),
      endReason: $TripsTable.$converterendReasonn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}end_reason'],
        ),
      ),
      alarmAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}alarm_at'],
      ),
      alarmReason: $TripsTable.$converteralarmReasonn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}alarm_reason'],
        ),
      ),
      dismissedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dismissed_at'],
      ),
      snoozeCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}snooze_count'],
      )!,
      travelledM: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}travelled_m'],
      ),
      vehicleGuess: $TripsTable.$convertervehicleGuessn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}vehicle_guess'],
        ),
      ),
    );
  }

  @override
  $TripsTable createAlias(String alias) {
    return $TripsTable(attachedDatabase, alias);
  }

  static TypeConverter<DestinationKind, String> $converterdestinationKind =
      const DestinationKindConverter();
  static TypeConverter<DestinationSource, String> $converterdestSource =
      const DestinationSourceConverter();
  static TypeConverter<AlarmModeMsg, String> $convertermode =
      const AlarmModeConverter();
  static TypeConverter<VehicleKindMsg, String> $convertervehicleHint =
      const VehicleKindConverter();
  static TypeConverter<TripOutcomeMsg, String> $converterresult =
      const TripOutcomeConverter();
  static TypeConverter<TripOutcomeMsg?, String?> $converterresultn =
      NullAwareTypeConverter.wrap($converterresult);
  static TypeConverter<EndReasonMsg, String> $converterendReason =
      const EndReasonConverter();
  static TypeConverter<EndReasonMsg?, String?> $converterendReasonn =
      NullAwareTypeConverter.wrap($converterendReason);
  static TypeConverter<AlarmReasonMsg, String> $converteralarmReason =
      const AlarmReasonConverter();
  static TypeConverter<AlarmReasonMsg?, String?> $converteralarmReasonn =
      NullAwareTypeConverter.wrap($converteralarmReason);
  static TypeConverter<VehicleKindMsg, String> $convertervehicleGuess =
      const VehicleKindConverter();
  static TypeConverter<VehicleKindMsg?, String?> $convertervehicleGuessn =
      NullAwareTypeConverter.wrap($convertervehicleGuess);
}

class TripRow extends DataClass implements Insertable<TripRow> {
  /// tripId sent in TripConfigMsg.
  final String id;
  final String destinationName;

  /// Province or address line, display only.
  final String? destinationDetail;
  final DestinationKind destinationKind;
  final double destLat;
  final double destLng;
  final DestinationSource destSource;
  final AlarmModeMsg mode;
  final int? distanceThresholdM;
  final int? timeThresholdMin;
  final bool preAlertEnabled;
  final VehicleKindMsg vehicleHint;
  final bool simulated;
  final int startedAt;
  final int? endedAt;
  final TripOutcomeMsg? result;
  final EndReasonMsg? endReason;
  final int? alarmAt;
  final AlarmReasonMsg? alarmReason;
  final int? dismissedAt;
  final int snoozeCount;
  final int? travelledM;
  final VehicleKindMsg? vehicleGuess;
  const TripRow({
    required this.id,
    required this.destinationName,
    this.destinationDetail,
    required this.destinationKind,
    required this.destLat,
    required this.destLng,
    required this.destSource,
    required this.mode,
    this.distanceThresholdM,
    this.timeThresholdMin,
    required this.preAlertEnabled,
    required this.vehicleHint,
    required this.simulated,
    required this.startedAt,
    this.endedAt,
    this.result,
    this.endReason,
    this.alarmAt,
    this.alarmReason,
    this.dismissedAt,
    required this.snoozeCount,
    this.travelledM,
    this.vehicleGuess,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['destination_name'] = Variable<String>(destinationName);
    if (!nullToAbsent || destinationDetail != null) {
      map['destination_detail'] = Variable<String>(destinationDetail);
    }
    {
      map['destination_kind'] = Variable<String>(
        $TripsTable.$converterdestinationKind.toSql(destinationKind),
      );
    }
    map['dest_lat'] = Variable<double>(destLat);
    map['dest_lng'] = Variable<double>(destLng);
    {
      map['dest_source'] = Variable<String>(
        $TripsTable.$converterdestSource.toSql(destSource),
      );
    }
    {
      map['mode'] = Variable<String>($TripsTable.$convertermode.toSql(mode));
    }
    if (!nullToAbsent || distanceThresholdM != null) {
      map['distance_threshold_m'] = Variable<int>(distanceThresholdM);
    }
    if (!nullToAbsent || timeThresholdMin != null) {
      map['time_threshold_min'] = Variable<int>(timeThresholdMin);
    }
    map['pre_alert_enabled'] = Variable<bool>(preAlertEnabled);
    {
      map['vehicle_hint'] = Variable<String>(
        $TripsTable.$convertervehicleHint.toSql(vehicleHint),
      );
    }
    map['simulated'] = Variable<bool>(simulated);
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<int>(endedAt);
    }
    if (!nullToAbsent || result != null) {
      map['result'] = Variable<String>(
        $TripsTable.$converterresultn.toSql(result),
      );
    }
    if (!nullToAbsent || endReason != null) {
      map['end_reason'] = Variable<String>(
        $TripsTable.$converterendReasonn.toSql(endReason),
      );
    }
    if (!nullToAbsent || alarmAt != null) {
      map['alarm_at'] = Variable<int>(alarmAt);
    }
    if (!nullToAbsent || alarmReason != null) {
      map['alarm_reason'] = Variable<String>(
        $TripsTable.$converteralarmReasonn.toSql(alarmReason),
      );
    }
    if (!nullToAbsent || dismissedAt != null) {
      map['dismissed_at'] = Variable<int>(dismissedAt);
    }
    map['snooze_count'] = Variable<int>(snoozeCount);
    if (!nullToAbsent || travelledM != null) {
      map['travelled_m'] = Variable<int>(travelledM);
    }
    if (!nullToAbsent || vehicleGuess != null) {
      map['vehicle_guess'] = Variable<String>(
        $TripsTable.$convertervehicleGuessn.toSql(vehicleGuess),
      );
    }
    return map;
  }

  TripsCompanion toCompanion(bool nullToAbsent) {
    return TripsCompanion(
      id: Value(id),
      destinationName: Value(destinationName),
      destinationDetail: destinationDetail == null && nullToAbsent
          ? const Value.absent()
          : Value(destinationDetail),
      destinationKind: Value(destinationKind),
      destLat: Value(destLat),
      destLng: Value(destLng),
      destSource: Value(destSource),
      mode: Value(mode),
      distanceThresholdM: distanceThresholdM == null && nullToAbsent
          ? const Value.absent()
          : Value(distanceThresholdM),
      timeThresholdMin: timeThresholdMin == null && nullToAbsent
          ? const Value.absent()
          : Value(timeThresholdMin),
      preAlertEnabled: Value(preAlertEnabled),
      vehicleHint: Value(vehicleHint),
      simulated: Value(simulated),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      result: result == null && nullToAbsent
          ? const Value.absent()
          : Value(result),
      endReason: endReason == null && nullToAbsent
          ? const Value.absent()
          : Value(endReason),
      alarmAt: alarmAt == null && nullToAbsent
          ? const Value.absent()
          : Value(alarmAt),
      alarmReason: alarmReason == null && nullToAbsent
          ? const Value.absent()
          : Value(alarmReason),
      dismissedAt: dismissedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(dismissedAt),
      snoozeCount: Value(snoozeCount),
      travelledM: travelledM == null && nullToAbsent
          ? const Value.absent()
          : Value(travelledM),
      vehicleGuess: vehicleGuess == null && nullToAbsent
          ? const Value.absent()
          : Value(vehicleGuess),
    );
  }

  factory TripRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TripRow(
      id: serializer.fromJson<String>(json['id']),
      destinationName: serializer.fromJson<String>(json['destinationName']),
      destinationDetail: serializer.fromJson<String?>(
        json['destinationDetail'],
      ),
      destinationKind: serializer.fromJson<DestinationKind>(
        json['destinationKind'],
      ),
      destLat: serializer.fromJson<double>(json['destLat']),
      destLng: serializer.fromJson<double>(json['destLng']),
      destSource: serializer.fromJson<DestinationSource>(json['destSource']),
      mode: serializer.fromJson<AlarmModeMsg>(json['mode']),
      distanceThresholdM: serializer.fromJson<int?>(json['distanceThresholdM']),
      timeThresholdMin: serializer.fromJson<int?>(json['timeThresholdMin']),
      preAlertEnabled: serializer.fromJson<bool>(json['preAlertEnabled']),
      vehicleHint: serializer.fromJson<VehicleKindMsg>(json['vehicleHint']),
      simulated: serializer.fromJson<bool>(json['simulated']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      endedAt: serializer.fromJson<int?>(json['endedAt']),
      result: serializer.fromJson<TripOutcomeMsg?>(json['result']),
      endReason: serializer.fromJson<EndReasonMsg?>(json['endReason']),
      alarmAt: serializer.fromJson<int?>(json['alarmAt']),
      alarmReason: serializer.fromJson<AlarmReasonMsg?>(json['alarmReason']),
      dismissedAt: serializer.fromJson<int?>(json['dismissedAt']),
      snoozeCount: serializer.fromJson<int>(json['snoozeCount']),
      travelledM: serializer.fromJson<int?>(json['travelledM']),
      vehicleGuess: serializer.fromJson<VehicleKindMsg?>(json['vehicleGuess']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'destinationName': serializer.toJson<String>(destinationName),
      'destinationDetail': serializer.toJson<String?>(destinationDetail),
      'destinationKind': serializer.toJson<DestinationKind>(destinationKind),
      'destLat': serializer.toJson<double>(destLat),
      'destLng': serializer.toJson<double>(destLng),
      'destSource': serializer.toJson<DestinationSource>(destSource),
      'mode': serializer.toJson<AlarmModeMsg>(mode),
      'distanceThresholdM': serializer.toJson<int?>(distanceThresholdM),
      'timeThresholdMin': serializer.toJson<int?>(timeThresholdMin),
      'preAlertEnabled': serializer.toJson<bool>(preAlertEnabled),
      'vehicleHint': serializer.toJson<VehicleKindMsg>(vehicleHint),
      'simulated': serializer.toJson<bool>(simulated),
      'startedAt': serializer.toJson<int>(startedAt),
      'endedAt': serializer.toJson<int?>(endedAt),
      'result': serializer.toJson<TripOutcomeMsg?>(result),
      'endReason': serializer.toJson<EndReasonMsg?>(endReason),
      'alarmAt': serializer.toJson<int?>(alarmAt),
      'alarmReason': serializer.toJson<AlarmReasonMsg?>(alarmReason),
      'dismissedAt': serializer.toJson<int?>(dismissedAt),
      'snoozeCount': serializer.toJson<int>(snoozeCount),
      'travelledM': serializer.toJson<int?>(travelledM),
      'vehicleGuess': serializer.toJson<VehicleKindMsg?>(vehicleGuess),
    };
  }

  TripRow copyWith({
    String? id,
    String? destinationName,
    Value<String?> destinationDetail = const Value.absent(),
    DestinationKind? destinationKind,
    double? destLat,
    double? destLng,
    DestinationSource? destSource,
    AlarmModeMsg? mode,
    Value<int?> distanceThresholdM = const Value.absent(),
    Value<int?> timeThresholdMin = const Value.absent(),
    bool? preAlertEnabled,
    VehicleKindMsg? vehicleHint,
    bool? simulated,
    int? startedAt,
    Value<int?> endedAt = const Value.absent(),
    Value<TripOutcomeMsg?> result = const Value.absent(),
    Value<EndReasonMsg?> endReason = const Value.absent(),
    Value<int?> alarmAt = const Value.absent(),
    Value<AlarmReasonMsg?> alarmReason = const Value.absent(),
    Value<int?> dismissedAt = const Value.absent(),
    int? snoozeCount,
    Value<int?> travelledM = const Value.absent(),
    Value<VehicleKindMsg?> vehicleGuess = const Value.absent(),
  }) => TripRow(
    id: id ?? this.id,
    destinationName: destinationName ?? this.destinationName,
    destinationDetail: destinationDetail.present
        ? destinationDetail.value
        : this.destinationDetail,
    destinationKind: destinationKind ?? this.destinationKind,
    destLat: destLat ?? this.destLat,
    destLng: destLng ?? this.destLng,
    destSource: destSource ?? this.destSource,
    mode: mode ?? this.mode,
    distanceThresholdM: distanceThresholdM.present
        ? distanceThresholdM.value
        : this.distanceThresholdM,
    timeThresholdMin: timeThresholdMin.present
        ? timeThresholdMin.value
        : this.timeThresholdMin,
    preAlertEnabled: preAlertEnabled ?? this.preAlertEnabled,
    vehicleHint: vehicleHint ?? this.vehicleHint,
    simulated: simulated ?? this.simulated,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    result: result.present ? result.value : this.result,
    endReason: endReason.present ? endReason.value : this.endReason,
    alarmAt: alarmAt.present ? alarmAt.value : this.alarmAt,
    alarmReason: alarmReason.present ? alarmReason.value : this.alarmReason,
    dismissedAt: dismissedAt.present ? dismissedAt.value : this.dismissedAt,
    snoozeCount: snoozeCount ?? this.snoozeCount,
    travelledM: travelledM.present ? travelledM.value : this.travelledM,
    vehicleGuess: vehicleGuess.present ? vehicleGuess.value : this.vehicleGuess,
  );
  TripRow copyWithCompanion(TripsCompanion data) {
    return TripRow(
      id: data.id.present ? data.id.value : this.id,
      destinationName: data.destinationName.present
          ? data.destinationName.value
          : this.destinationName,
      destinationDetail: data.destinationDetail.present
          ? data.destinationDetail.value
          : this.destinationDetail,
      destinationKind: data.destinationKind.present
          ? data.destinationKind.value
          : this.destinationKind,
      destLat: data.destLat.present ? data.destLat.value : this.destLat,
      destLng: data.destLng.present ? data.destLng.value : this.destLng,
      destSource: data.destSource.present
          ? data.destSource.value
          : this.destSource,
      mode: data.mode.present ? data.mode.value : this.mode,
      distanceThresholdM: data.distanceThresholdM.present
          ? data.distanceThresholdM.value
          : this.distanceThresholdM,
      timeThresholdMin: data.timeThresholdMin.present
          ? data.timeThresholdMin.value
          : this.timeThresholdMin,
      preAlertEnabled: data.preAlertEnabled.present
          ? data.preAlertEnabled.value
          : this.preAlertEnabled,
      vehicleHint: data.vehicleHint.present
          ? data.vehicleHint.value
          : this.vehicleHint,
      simulated: data.simulated.present ? data.simulated.value : this.simulated,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      result: data.result.present ? data.result.value : this.result,
      endReason: data.endReason.present ? data.endReason.value : this.endReason,
      alarmAt: data.alarmAt.present ? data.alarmAt.value : this.alarmAt,
      alarmReason: data.alarmReason.present
          ? data.alarmReason.value
          : this.alarmReason,
      dismissedAt: data.dismissedAt.present
          ? data.dismissedAt.value
          : this.dismissedAt,
      snoozeCount: data.snoozeCount.present
          ? data.snoozeCount.value
          : this.snoozeCount,
      travelledM: data.travelledM.present
          ? data.travelledM.value
          : this.travelledM,
      vehicleGuess: data.vehicleGuess.present
          ? data.vehicleGuess.value
          : this.vehicleGuess,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TripRow(')
          ..write('id: $id, ')
          ..write('destinationName: $destinationName, ')
          ..write('destinationDetail: $destinationDetail, ')
          ..write('destinationKind: $destinationKind, ')
          ..write('destLat: $destLat, ')
          ..write('destLng: $destLng, ')
          ..write('destSource: $destSource, ')
          ..write('mode: $mode, ')
          ..write('distanceThresholdM: $distanceThresholdM, ')
          ..write('timeThresholdMin: $timeThresholdMin, ')
          ..write('preAlertEnabled: $preAlertEnabled, ')
          ..write('vehicleHint: $vehicleHint, ')
          ..write('simulated: $simulated, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('result: $result, ')
          ..write('endReason: $endReason, ')
          ..write('alarmAt: $alarmAt, ')
          ..write('alarmReason: $alarmReason, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('snoozeCount: $snoozeCount, ')
          ..write('travelledM: $travelledM, ')
          ..write('vehicleGuess: $vehicleGuess')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    destinationName,
    destinationDetail,
    destinationKind,
    destLat,
    destLng,
    destSource,
    mode,
    distanceThresholdM,
    timeThresholdMin,
    preAlertEnabled,
    vehicleHint,
    simulated,
    startedAt,
    endedAt,
    result,
    endReason,
    alarmAt,
    alarmReason,
    dismissedAt,
    snoozeCount,
    travelledM,
    vehicleGuess,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TripRow &&
          other.id == this.id &&
          other.destinationName == this.destinationName &&
          other.destinationDetail == this.destinationDetail &&
          other.destinationKind == this.destinationKind &&
          other.destLat == this.destLat &&
          other.destLng == this.destLng &&
          other.destSource == this.destSource &&
          other.mode == this.mode &&
          other.distanceThresholdM == this.distanceThresholdM &&
          other.timeThresholdMin == this.timeThresholdMin &&
          other.preAlertEnabled == this.preAlertEnabled &&
          other.vehicleHint == this.vehicleHint &&
          other.simulated == this.simulated &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.result == this.result &&
          other.endReason == this.endReason &&
          other.alarmAt == this.alarmAt &&
          other.alarmReason == this.alarmReason &&
          other.dismissedAt == this.dismissedAt &&
          other.snoozeCount == this.snoozeCount &&
          other.travelledM == this.travelledM &&
          other.vehicleGuess == this.vehicleGuess);
}

class TripsCompanion extends UpdateCompanion<TripRow> {
  final Value<String> id;
  final Value<String> destinationName;
  final Value<String?> destinationDetail;
  final Value<DestinationKind> destinationKind;
  final Value<double> destLat;
  final Value<double> destLng;
  final Value<DestinationSource> destSource;
  final Value<AlarmModeMsg> mode;
  final Value<int?> distanceThresholdM;
  final Value<int?> timeThresholdMin;
  final Value<bool> preAlertEnabled;
  final Value<VehicleKindMsg> vehicleHint;
  final Value<bool> simulated;
  final Value<int> startedAt;
  final Value<int?> endedAt;
  final Value<TripOutcomeMsg?> result;
  final Value<EndReasonMsg?> endReason;
  final Value<int?> alarmAt;
  final Value<AlarmReasonMsg?> alarmReason;
  final Value<int?> dismissedAt;
  final Value<int> snoozeCount;
  final Value<int?> travelledM;
  final Value<VehicleKindMsg?> vehicleGuess;
  final Value<int> rowid;
  const TripsCompanion({
    this.id = const Value.absent(),
    this.destinationName = const Value.absent(),
    this.destinationDetail = const Value.absent(),
    this.destinationKind = const Value.absent(),
    this.destLat = const Value.absent(),
    this.destLng = const Value.absent(),
    this.destSource = const Value.absent(),
    this.mode = const Value.absent(),
    this.distanceThresholdM = const Value.absent(),
    this.timeThresholdMin = const Value.absent(),
    this.preAlertEnabled = const Value.absent(),
    this.vehicleHint = const Value.absent(),
    this.simulated = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.result = const Value.absent(),
    this.endReason = const Value.absent(),
    this.alarmAt = const Value.absent(),
    this.alarmReason = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.snoozeCount = const Value.absent(),
    this.travelledM = const Value.absent(),
    this.vehicleGuess = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TripsCompanion.insert({
    required String id,
    required String destinationName,
    this.destinationDetail = const Value.absent(),
    required DestinationKind destinationKind,
    required double destLat,
    required double destLng,
    required DestinationSource destSource,
    required AlarmModeMsg mode,
    this.distanceThresholdM = const Value.absent(),
    this.timeThresholdMin = const Value.absent(),
    required bool preAlertEnabled,
    required VehicleKindMsg vehicleHint,
    this.simulated = const Value.absent(),
    required int startedAt,
    this.endedAt = const Value.absent(),
    this.result = const Value.absent(),
    this.endReason = const Value.absent(),
    this.alarmAt = const Value.absent(),
    this.alarmReason = const Value.absent(),
    this.dismissedAt = const Value.absent(),
    this.snoozeCount = const Value.absent(),
    this.travelledM = const Value.absent(),
    this.vehicleGuess = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       destinationName = Value(destinationName),
       destinationKind = Value(destinationKind),
       destLat = Value(destLat),
       destLng = Value(destLng),
       destSource = Value(destSource),
       mode = Value(mode),
       preAlertEnabled = Value(preAlertEnabled),
       vehicleHint = Value(vehicleHint),
       startedAt = Value(startedAt);
  static Insertable<TripRow> custom({
    Expression<String>? id,
    Expression<String>? destinationName,
    Expression<String>? destinationDetail,
    Expression<String>? destinationKind,
    Expression<double>? destLat,
    Expression<double>? destLng,
    Expression<String>? destSource,
    Expression<String>? mode,
    Expression<int>? distanceThresholdM,
    Expression<int>? timeThresholdMin,
    Expression<bool>? preAlertEnabled,
    Expression<String>? vehicleHint,
    Expression<bool>? simulated,
    Expression<int>? startedAt,
    Expression<int>? endedAt,
    Expression<String>? result,
    Expression<String>? endReason,
    Expression<int>? alarmAt,
    Expression<String>? alarmReason,
    Expression<int>? dismissedAt,
    Expression<int>? snoozeCount,
    Expression<int>? travelledM,
    Expression<String>? vehicleGuess,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (destinationName != null) 'destination_name': destinationName,
      if (destinationDetail != null) 'destination_detail': destinationDetail,
      if (destinationKind != null) 'destination_kind': destinationKind,
      if (destLat != null) 'dest_lat': destLat,
      if (destLng != null) 'dest_lng': destLng,
      if (destSource != null) 'dest_source': destSource,
      if (mode != null) 'mode': mode,
      if (distanceThresholdM != null)
        'distance_threshold_m': distanceThresholdM,
      if (timeThresholdMin != null) 'time_threshold_min': timeThresholdMin,
      if (preAlertEnabled != null) 'pre_alert_enabled': preAlertEnabled,
      if (vehicleHint != null) 'vehicle_hint': vehicleHint,
      if (simulated != null) 'simulated': simulated,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (result != null) 'result': result,
      if (endReason != null) 'end_reason': endReason,
      if (alarmAt != null) 'alarm_at': alarmAt,
      if (alarmReason != null) 'alarm_reason': alarmReason,
      if (dismissedAt != null) 'dismissed_at': dismissedAt,
      if (snoozeCount != null) 'snooze_count': snoozeCount,
      if (travelledM != null) 'travelled_m': travelledM,
      if (vehicleGuess != null) 'vehicle_guess': vehicleGuess,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TripsCompanion copyWith({
    Value<String>? id,
    Value<String>? destinationName,
    Value<String?>? destinationDetail,
    Value<DestinationKind>? destinationKind,
    Value<double>? destLat,
    Value<double>? destLng,
    Value<DestinationSource>? destSource,
    Value<AlarmModeMsg>? mode,
    Value<int?>? distanceThresholdM,
    Value<int?>? timeThresholdMin,
    Value<bool>? preAlertEnabled,
    Value<VehicleKindMsg>? vehicleHint,
    Value<bool>? simulated,
    Value<int>? startedAt,
    Value<int?>? endedAt,
    Value<TripOutcomeMsg?>? result,
    Value<EndReasonMsg?>? endReason,
    Value<int?>? alarmAt,
    Value<AlarmReasonMsg?>? alarmReason,
    Value<int?>? dismissedAt,
    Value<int>? snoozeCount,
    Value<int?>? travelledM,
    Value<VehicleKindMsg?>? vehicleGuess,
    Value<int>? rowid,
  }) {
    return TripsCompanion(
      id: id ?? this.id,
      destinationName: destinationName ?? this.destinationName,
      destinationDetail: destinationDetail ?? this.destinationDetail,
      destinationKind: destinationKind ?? this.destinationKind,
      destLat: destLat ?? this.destLat,
      destLng: destLng ?? this.destLng,
      destSource: destSource ?? this.destSource,
      mode: mode ?? this.mode,
      distanceThresholdM: distanceThresholdM ?? this.distanceThresholdM,
      timeThresholdMin: timeThresholdMin ?? this.timeThresholdMin,
      preAlertEnabled: preAlertEnabled ?? this.preAlertEnabled,
      vehicleHint: vehicleHint ?? this.vehicleHint,
      simulated: simulated ?? this.simulated,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      result: result ?? this.result,
      endReason: endReason ?? this.endReason,
      alarmAt: alarmAt ?? this.alarmAt,
      alarmReason: alarmReason ?? this.alarmReason,
      dismissedAt: dismissedAt ?? this.dismissedAt,
      snoozeCount: snoozeCount ?? this.snoozeCount,
      travelledM: travelledM ?? this.travelledM,
      vehicleGuess: vehicleGuess ?? this.vehicleGuess,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (destinationName.present) {
      map['destination_name'] = Variable<String>(destinationName.value);
    }
    if (destinationDetail.present) {
      map['destination_detail'] = Variable<String>(destinationDetail.value);
    }
    if (destinationKind.present) {
      map['destination_kind'] = Variable<String>(
        $TripsTable.$converterdestinationKind.toSql(destinationKind.value),
      );
    }
    if (destLat.present) {
      map['dest_lat'] = Variable<double>(destLat.value);
    }
    if (destLng.present) {
      map['dest_lng'] = Variable<double>(destLng.value);
    }
    if (destSource.present) {
      map['dest_source'] = Variable<String>(
        $TripsTable.$converterdestSource.toSql(destSource.value),
      );
    }
    if (mode.present) {
      map['mode'] = Variable<String>(
        $TripsTable.$convertermode.toSql(mode.value),
      );
    }
    if (distanceThresholdM.present) {
      map['distance_threshold_m'] = Variable<int>(distanceThresholdM.value);
    }
    if (timeThresholdMin.present) {
      map['time_threshold_min'] = Variable<int>(timeThresholdMin.value);
    }
    if (preAlertEnabled.present) {
      map['pre_alert_enabled'] = Variable<bool>(preAlertEnabled.value);
    }
    if (vehicleHint.present) {
      map['vehicle_hint'] = Variable<String>(
        $TripsTable.$convertervehicleHint.toSql(vehicleHint.value),
      );
    }
    if (simulated.present) {
      map['simulated'] = Variable<bool>(simulated.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<int>(endedAt.value);
    }
    if (result.present) {
      map['result'] = Variable<String>(
        $TripsTable.$converterresultn.toSql(result.value),
      );
    }
    if (endReason.present) {
      map['end_reason'] = Variable<String>(
        $TripsTable.$converterendReasonn.toSql(endReason.value),
      );
    }
    if (alarmAt.present) {
      map['alarm_at'] = Variable<int>(alarmAt.value);
    }
    if (alarmReason.present) {
      map['alarm_reason'] = Variable<String>(
        $TripsTable.$converteralarmReasonn.toSql(alarmReason.value),
      );
    }
    if (dismissedAt.present) {
      map['dismissed_at'] = Variable<int>(dismissedAt.value);
    }
    if (snoozeCount.present) {
      map['snooze_count'] = Variable<int>(snoozeCount.value);
    }
    if (travelledM.present) {
      map['travelled_m'] = Variable<int>(travelledM.value);
    }
    if (vehicleGuess.present) {
      map['vehicle_guess'] = Variable<String>(
        $TripsTable.$convertervehicleGuessn.toSql(vehicleGuess.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TripsCompanion(')
          ..write('id: $id, ')
          ..write('destinationName: $destinationName, ')
          ..write('destinationDetail: $destinationDetail, ')
          ..write('destinationKind: $destinationKind, ')
          ..write('destLat: $destLat, ')
          ..write('destLng: $destLng, ')
          ..write('destSource: $destSource, ')
          ..write('mode: $mode, ')
          ..write('distanceThresholdM: $distanceThresholdM, ')
          ..write('timeThresholdMin: $timeThresholdMin, ')
          ..write('preAlertEnabled: $preAlertEnabled, ')
          ..write('vehicleHint: $vehicleHint, ')
          ..write('simulated: $simulated, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('result: $result, ')
          ..write('endReason: $endReason, ')
          ..write('alarmAt: $alarmAt, ')
          ..write('alarmReason: $alarmReason, ')
          ..write('dismissedAt: $dismissedAt, ')
          ..write('snoozeCount: $snoozeCount, ')
          ..write('travelledM: $travelledM, ')
          ..write('vehicleGuess: $vehicleGuess, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FavoriteRoutesTable extends FavoriteRoutes
    with TableInfo<$FavoriteRoutesTable, FavoriteRouteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FavoriteRoutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FavoriteIcon, String> icon =
      GeneratedColumn<String>(
        'icon',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FavoriteIcon>($FavoriteRoutesTable.$convertericon);
  static const VerificationMeta _destNameMeta = const VerificationMeta(
    'destName',
  );
  @override
  late final GeneratedColumn<String> destName = GeneratedColumn<String>(
    'dest_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destDetailMeta = const VerificationMeta(
    'destDetail',
  );
  @override
  late final GeneratedColumn<String> destDetail = GeneratedColumn<String>(
    'dest_detail',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DestinationKind, String>
  destKind = GeneratedColumn<String>(
    'dest_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<DestinationKind>($FavoriteRoutesTable.$converterdestKind);
  static const VerificationMeta _destLatMeta = const VerificationMeta(
    'destLat',
  );
  @override
  late final GeneratedColumn<double> destLat = GeneratedColumn<double>(
    'dest_lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _destLngMeta = const VerificationMeta(
    'destLng',
  );
  @override
  late final GeneratedColumn<double> destLng = GeneratedColumn<double>(
    'dest_lng',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<VehicleKindMsg?, String>
  vehicleHint = GeneratedColumn<String>(
    'vehicle_hint',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<VehicleKindMsg?>($FavoriteRoutesTable.$convertervehicleHintn);
  @override
  late final GeneratedColumnWithTypeConverter<AlarmModeMsg?, String> mode =
      GeneratedColumn<String>(
        'mode',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<AlarmModeMsg?>($FavoriteRoutesTable.$convertermoden);
  static const VerificationMeta _distanceThresholdMMeta =
      const VerificationMeta('distanceThresholdM');
  @override
  late final GeneratedColumn<int> distanceThresholdM = GeneratedColumn<int>(
    'distance_threshold_m',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeThresholdMinMeta = const VerificationMeta(
    'timeThresholdMin',
  );
  @override
  late final GeneratedColumn<int> timeThresholdMin = GeneratedColumn<int>(
    'time_threshold_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _smartTargetMinMeta = const VerificationMeta(
    'smartTargetMin',
  );
  @override
  late final GeneratedColumn<int> smartTargetMin = GeneratedColumn<int>(
    'smart_target_min',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _preAlertEnabledMeta = const VerificationMeta(
    'preAlertEnabled',
  );
  @override
  late final GeneratedColumn<bool> preAlertEnabled = GeneratedColumn<bool>(
    'pre_alert_enabled',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("pre_alert_enabled" IN (0, 1))',
    ),
  );
  static const VerificationMeta _alarmStyleMeta = const VerificationMeta(
    'alarmStyle',
  );
  @override
  late final GeneratedColumn<String> alarmStyle = GeneratedColumn<String>(
    'alarm_style',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dismissMethodMeta = const VerificationMeta(
    'dismissMethod',
  );
  @override
  late final GeneratedColumn<String> dismissMethod = GeneratedColumn<String>(
    'dismiss_method',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastUsedAtMeta = const VerificationMeta(
    'lastUsedAt',
  );
  @override
  late final GeneratedColumn<int> lastUsedAt = GeneratedColumn<int>(
    'last_used_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    position,
    label,
    icon,
    destName,
    destDetail,
    destKind,
    destLat,
    destLng,
    vehicleHint,
    mode,
    distanceThresholdM,
    timeThresholdMin,
    smartTargetMin,
    preAlertEnabled,
    alarmStyle,
    dismissMethod,
    createdAt,
    updatedAt,
    lastUsedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'favorite_routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<FavoriteRouteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('dest_name')) {
      context.handle(
        _destNameMeta,
        destName.isAcceptableOrUnknown(data['dest_name']!, _destNameMeta),
      );
    } else if (isInserting) {
      context.missing(_destNameMeta);
    }
    if (data.containsKey('dest_detail')) {
      context.handle(
        _destDetailMeta,
        destDetail.isAcceptableOrUnknown(data['dest_detail']!, _destDetailMeta),
      );
    }
    if (data.containsKey('dest_lat')) {
      context.handle(
        _destLatMeta,
        destLat.isAcceptableOrUnknown(data['dest_lat']!, _destLatMeta),
      );
    } else if (isInserting) {
      context.missing(_destLatMeta);
    }
    if (data.containsKey('dest_lng')) {
      context.handle(
        _destLngMeta,
        destLng.isAcceptableOrUnknown(data['dest_lng']!, _destLngMeta),
      );
    } else if (isInserting) {
      context.missing(_destLngMeta);
    }
    if (data.containsKey('distance_threshold_m')) {
      context.handle(
        _distanceThresholdMMeta,
        distanceThresholdM.isAcceptableOrUnknown(
          data['distance_threshold_m']!,
          _distanceThresholdMMeta,
        ),
      );
    }
    if (data.containsKey('time_threshold_min')) {
      context.handle(
        _timeThresholdMinMeta,
        timeThresholdMin.isAcceptableOrUnknown(
          data['time_threshold_min']!,
          _timeThresholdMinMeta,
        ),
      );
    }
    if (data.containsKey('smart_target_min')) {
      context.handle(
        _smartTargetMinMeta,
        smartTargetMin.isAcceptableOrUnknown(
          data['smart_target_min']!,
          _smartTargetMinMeta,
        ),
      );
    }
    if (data.containsKey('pre_alert_enabled')) {
      context.handle(
        _preAlertEnabledMeta,
        preAlertEnabled.isAcceptableOrUnknown(
          data['pre_alert_enabled']!,
          _preAlertEnabledMeta,
        ),
      );
    }
    if (data.containsKey('alarm_style')) {
      context.handle(
        _alarmStyleMeta,
        alarmStyle.isAcceptableOrUnknown(data['alarm_style']!, _alarmStyleMeta),
      );
    }
    if (data.containsKey('dismiss_method')) {
      context.handle(
        _dismissMethodMeta,
        dismissMethod.isAcceptableOrUnknown(
          data['dismiss_method']!,
          _dismissMethodMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
        _lastUsedAtMeta,
        lastUsedAt.isAcceptableOrUnknown(
          data['last_used_at']!,
          _lastUsedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FavoriteRouteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FavoriteRouteRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      icon: $FavoriteRoutesTable.$convertericon.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}icon'],
        )!,
      ),
      destName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dest_name'],
      )!,
      destDetail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dest_detail'],
      ),
      destKind: $FavoriteRoutesTable.$converterdestKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}dest_kind'],
        )!,
      ),
      destLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dest_lat'],
      )!,
      destLng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}dest_lng'],
      )!,
      vehicleHint: $FavoriteRoutesTable.$convertervehicleHintn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}vehicle_hint'],
        ),
      ),
      mode: $FavoriteRoutesTable.$convertermoden.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}mode'],
        ),
      ),
      distanceThresholdM: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}distance_threshold_m'],
      ),
      timeThresholdMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_threshold_min'],
      ),
      smartTargetMin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}smart_target_min'],
      ),
      preAlertEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}pre_alert_enabled'],
      ),
      alarmStyle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alarm_style'],
      ),
      dismissMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dismiss_method'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      lastUsedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_used_at'],
      ),
    );
  }

  @override
  $FavoriteRoutesTable createAlias(String alias) {
    return $FavoriteRoutesTable(attachedDatabase, alias);
  }

  static TypeConverter<FavoriteIcon, String> $convertericon =
      const FavoriteIconConverter();
  static TypeConverter<DestinationKind, String> $converterdestKind =
      const DestinationKindConverter();
  static TypeConverter<VehicleKindMsg, String> $convertervehicleHint =
      const VehicleKindConverter();
  static TypeConverter<VehicleKindMsg?, String?> $convertervehicleHintn =
      NullAwareTypeConverter.wrap($convertervehicleHint);
  static TypeConverter<AlarmModeMsg, String> $convertermode =
      const AlarmModeConverter();
  static TypeConverter<AlarmModeMsg?, String?> $convertermoden =
      NullAwareTypeConverter.wrap($convertermode);
}

class FavoriteRouteRow extends DataClass
    implements Insertable<FavoriteRouteRow> {
  final String id;

  /// 0-based display order, dense.
  final int position;
  final String? label;

  /// home | hometown | work | star.
  final FavoriteIcon icon;
  final String destName;
  final String? destDetail;
  final DestinationKind destKind;
  final double destLat;
  final double destLng;
  final VehicleKindMsg? vehicleHint;
  final AlarmModeMsg? mode;
  final int? distanceThresholdM;
  final int? timeThresholdMin;
  final int? smartTargetMin;
  final bool? preAlertEnabled;

  /// `AlarmStyle.name`; unknown → settings null on read.
  final String? alarmStyle;

  /// `DismissMethodMsg.name`; unknown → settings null on read.
  final String? dismissMethod;
  final int createdAt;
  final int updatedAt;
  final int? lastUsedAt;
  const FavoriteRouteRow({
    required this.id,
    required this.position,
    this.label,
    required this.icon,
    required this.destName,
    this.destDetail,
    required this.destKind,
    required this.destLat,
    required this.destLng,
    this.vehicleHint,
    this.mode,
    this.distanceThresholdM,
    this.timeThresholdMin,
    this.smartTargetMin,
    this.preAlertEnabled,
    this.alarmStyle,
    this.dismissMethod,
    required this.createdAt,
    required this.updatedAt,
    this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    {
      map['icon'] = Variable<String>(
        $FavoriteRoutesTable.$convertericon.toSql(icon),
      );
    }
    map['dest_name'] = Variable<String>(destName);
    if (!nullToAbsent || destDetail != null) {
      map['dest_detail'] = Variable<String>(destDetail);
    }
    {
      map['dest_kind'] = Variable<String>(
        $FavoriteRoutesTable.$converterdestKind.toSql(destKind),
      );
    }
    map['dest_lat'] = Variable<double>(destLat);
    map['dest_lng'] = Variable<double>(destLng);
    if (!nullToAbsent || vehicleHint != null) {
      map['vehicle_hint'] = Variable<String>(
        $FavoriteRoutesTable.$convertervehicleHintn.toSql(vehicleHint),
      );
    }
    if (!nullToAbsent || mode != null) {
      map['mode'] = Variable<String>(
        $FavoriteRoutesTable.$convertermoden.toSql(mode),
      );
    }
    if (!nullToAbsent || distanceThresholdM != null) {
      map['distance_threshold_m'] = Variable<int>(distanceThresholdM);
    }
    if (!nullToAbsent || timeThresholdMin != null) {
      map['time_threshold_min'] = Variable<int>(timeThresholdMin);
    }
    if (!nullToAbsent || smartTargetMin != null) {
      map['smart_target_min'] = Variable<int>(smartTargetMin);
    }
    if (!nullToAbsent || preAlertEnabled != null) {
      map['pre_alert_enabled'] = Variable<bool>(preAlertEnabled);
    }
    if (!nullToAbsent || alarmStyle != null) {
      map['alarm_style'] = Variable<String>(alarmStyle);
    }
    if (!nullToAbsent || dismissMethod != null) {
      map['dismiss_method'] = Variable<String>(dismissMethod);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || lastUsedAt != null) {
      map['last_used_at'] = Variable<int>(lastUsedAt);
    }
    return map;
  }

  FavoriteRoutesCompanion toCompanion(bool nullToAbsent) {
    return FavoriteRoutesCompanion(
      id: Value(id),
      position: Value(position),
      label: label == null && nullToAbsent
          ? const Value.absent()
          : Value(label),
      icon: Value(icon),
      destName: Value(destName),
      destDetail: destDetail == null && nullToAbsent
          ? const Value.absent()
          : Value(destDetail),
      destKind: Value(destKind),
      destLat: Value(destLat),
      destLng: Value(destLng),
      vehicleHint: vehicleHint == null && nullToAbsent
          ? const Value.absent()
          : Value(vehicleHint),
      mode: mode == null && nullToAbsent ? const Value.absent() : Value(mode),
      distanceThresholdM: distanceThresholdM == null && nullToAbsent
          ? const Value.absent()
          : Value(distanceThresholdM),
      timeThresholdMin: timeThresholdMin == null && nullToAbsent
          ? const Value.absent()
          : Value(timeThresholdMin),
      smartTargetMin: smartTargetMin == null && nullToAbsent
          ? const Value.absent()
          : Value(smartTargetMin),
      preAlertEnabled: preAlertEnabled == null && nullToAbsent
          ? const Value.absent()
          : Value(preAlertEnabled),
      alarmStyle: alarmStyle == null && nullToAbsent
          ? const Value.absent()
          : Value(alarmStyle),
      dismissMethod: dismissMethod == null && nullToAbsent
          ? const Value.absent()
          : Value(dismissMethod),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      lastUsedAt: lastUsedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastUsedAt),
    );
  }

  factory FavoriteRouteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FavoriteRouteRow(
      id: serializer.fromJson<String>(json['id']),
      position: serializer.fromJson<int>(json['position']),
      label: serializer.fromJson<String?>(json['label']),
      icon: serializer.fromJson<FavoriteIcon>(json['icon']),
      destName: serializer.fromJson<String>(json['destName']),
      destDetail: serializer.fromJson<String?>(json['destDetail']),
      destKind: serializer.fromJson<DestinationKind>(json['destKind']),
      destLat: serializer.fromJson<double>(json['destLat']),
      destLng: serializer.fromJson<double>(json['destLng']),
      vehicleHint: serializer.fromJson<VehicleKindMsg?>(json['vehicleHint']),
      mode: serializer.fromJson<AlarmModeMsg?>(json['mode']),
      distanceThresholdM: serializer.fromJson<int?>(json['distanceThresholdM']),
      timeThresholdMin: serializer.fromJson<int?>(json['timeThresholdMin']),
      smartTargetMin: serializer.fromJson<int?>(json['smartTargetMin']),
      preAlertEnabled: serializer.fromJson<bool?>(json['preAlertEnabled']),
      alarmStyle: serializer.fromJson<String?>(json['alarmStyle']),
      dismissMethod: serializer.fromJson<String?>(json['dismissMethod']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      lastUsedAt: serializer.fromJson<int?>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'position': serializer.toJson<int>(position),
      'label': serializer.toJson<String?>(label),
      'icon': serializer.toJson<FavoriteIcon>(icon),
      'destName': serializer.toJson<String>(destName),
      'destDetail': serializer.toJson<String?>(destDetail),
      'destKind': serializer.toJson<DestinationKind>(destKind),
      'destLat': serializer.toJson<double>(destLat),
      'destLng': serializer.toJson<double>(destLng),
      'vehicleHint': serializer.toJson<VehicleKindMsg?>(vehicleHint),
      'mode': serializer.toJson<AlarmModeMsg?>(mode),
      'distanceThresholdM': serializer.toJson<int?>(distanceThresholdM),
      'timeThresholdMin': serializer.toJson<int?>(timeThresholdMin),
      'smartTargetMin': serializer.toJson<int?>(smartTargetMin),
      'preAlertEnabled': serializer.toJson<bool?>(preAlertEnabled),
      'alarmStyle': serializer.toJson<String?>(alarmStyle),
      'dismissMethod': serializer.toJson<String?>(dismissMethod),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'lastUsedAt': serializer.toJson<int?>(lastUsedAt),
    };
  }

  FavoriteRouteRow copyWith({
    String? id,
    int? position,
    Value<String?> label = const Value.absent(),
    FavoriteIcon? icon,
    String? destName,
    Value<String?> destDetail = const Value.absent(),
    DestinationKind? destKind,
    double? destLat,
    double? destLng,
    Value<VehicleKindMsg?> vehicleHint = const Value.absent(),
    Value<AlarmModeMsg?> mode = const Value.absent(),
    Value<int?> distanceThresholdM = const Value.absent(),
    Value<int?> timeThresholdMin = const Value.absent(),
    Value<int?> smartTargetMin = const Value.absent(),
    Value<bool?> preAlertEnabled = const Value.absent(),
    Value<String?> alarmStyle = const Value.absent(),
    Value<String?> dismissMethod = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> lastUsedAt = const Value.absent(),
  }) => FavoriteRouteRow(
    id: id ?? this.id,
    position: position ?? this.position,
    label: label.present ? label.value : this.label,
    icon: icon ?? this.icon,
    destName: destName ?? this.destName,
    destDetail: destDetail.present ? destDetail.value : this.destDetail,
    destKind: destKind ?? this.destKind,
    destLat: destLat ?? this.destLat,
    destLng: destLng ?? this.destLng,
    vehicleHint: vehicleHint.present ? vehicleHint.value : this.vehicleHint,
    mode: mode.present ? mode.value : this.mode,
    distanceThresholdM: distanceThresholdM.present
        ? distanceThresholdM.value
        : this.distanceThresholdM,
    timeThresholdMin: timeThresholdMin.present
        ? timeThresholdMin.value
        : this.timeThresholdMin,
    smartTargetMin: smartTargetMin.present
        ? smartTargetMin.value
        : this.smartTargetMin,
    preAlertEnabled: preAlertEnabled.present
        ? preAlertEnabled.value
        : this.preAlertEnabled,
    alarmStyle: alarmStyle.present ? alarmStyle.value : this.alarmStyle,
    dismissMethod: dismissMethod.present
        ? dismissMethod.value
        : this.dismissMethod,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    lastUsedAt: lastUsedAt.present ? lastUsedAt.value : this.lastUsedAt,
  );
  FavoriteRouteRow copyWithCompanion(FavoriteRoutesCompanion data) {
    return FavoriteRouteRow(
      id: data.id.present ? data.id.value : this.id,
      position: data.position.present ? data.position.value : this.position,
      label: data.label.present ? data.label.value : this.label,
      icon: data.icon.present ? data.icon.value : this.icon,
      destName: data.destName.present ? data.destName.value : this.destName,
      destDetail: data.destDetail.present
          ? data.destDetail.value
          : this.destDetail,
      destKind: data.destKind.present ? data.destKind.value : this.destKind,
      destLat: data.destLat.present ? data.destLat.value : this.destLat,
      destLng: data.destLng.present ? data.destLng.value : this.destLng,
      vehicleHint: data.vehicleHint.present
          ? data.vehicleHint.value
          : this.vehicleHint,
      mode: data.mode.present ? data.mode.value : this.mode,
      distanceThresholdM: data.distanceThresholdM.present
          ? data.distanceThresholdM.value
          : this.distanceThresholdM,
      timeThresholdMin: data.timeThresholdMin.present
          ? data.timeThresholdMin.value
          : this.timeThresholdMin,
      smartTargetMin: data.smartTargetMin.present
          ? data.smartTargetMin.value
          : this.smartTargetMin,
      preAlertEnabled: data.preAlertEnabled.present
          ? data.preAlertEnabled.value
          : this.preAlertEnabled,
      alarmStyle: data.alarmStyle.present
          ? data.alarmStyle.value
          : this.alarmStyle,
      dismissMethod: data.dismissMethod.present
          ? data.dismissMethod.value
          : this.dismissMethod,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteRouteRow(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('label: $label, ')
          ..write('icon: $icon, ')
          ..write('destName: $destName, ')
          ..write('destDetail: $destDetail, ')
          ..write('destKind: $destKind, ')
          ..write('destLat: $destLat, ')
          ..write('destLng: $destLng, ')
          ..write('vehicleHint: $vehicleHint, ')
          ..write('mode: $mode, ')
          ..write('distanceThresholdM: $distanceThresholdM, ')
          ..write('timeThresholdMin: $timeThresholdMin, ')
          ..write('smartTargetMin: $smartTargetMin, ')
          ..write('preAlertEnabled: $preAlertEnabled, ')
          ..write('alarmStyle: $alarmStyle, ')
          ..write('dismissMethod: $dismissMethod, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    position,
    label,
    icon,
    destName,
    destDetail,
    destKind,
    destLat,
    destLng,
    vehicleHint,
    mode,
    distanceThresholdM,
    timeThresholdMin,
    smartTargetMin,
    preAlertEnabled,
    alarmStyle,
    dismissMethod,
    createdAt,
    updatedAt,
    lastUsedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FavoriteRouteRow &&
          other.id == this.id &&
          other.position == this.position &&
          other.label == this.label &&
          other.icon == this.icon &&
          other.destName == this.destName &&
          other.destDetail == this.destDetail &&
          other.destKind == this.destKind &&
          other.destLat == this.destLat &&
          other.destLng == this.destLng &&
          other.vehicleHint == this.vehicleHint &&
          other.mode == this.mode &&
          other.distanceThresholdM == this.distanceThresholdM &&
          other.timeThresholdMin == this.timeThresholdMin &&
          other.smartTargetMin == this.smartTargetMin &&
          other.preAlertEnabled == this.preAlertEnabled &&
          other.alarmStyle == this.alarmStyle &&
          other.dismissMethod == this.dismissMethod &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.lastUsedAt == this.lastUsedAt);
}

class FavoriteRoutesCompanion extends UpdateCompanion<FavoriteRouteRow> {
  final Value<String> id;
  final Value<int> position;
  final Value<String?> label;
  final Value<FavoriteIcon> icon;
  final Value<String> destName;
  final Value<String?> destDetail;
  final Value<DestinationKind> destKind;
  final Value<double> destLat;
  final Value<double> destLng;
  final Value<VehicleKindMsg?> vehicleHint;
  final Value<AlarmModeMsg?> mode;
  final Value<int?> distanceThresholdM;
  final Value<int?> timeThresholdMin;
  final Value<int?> smartTargetMin;
  final Value<bool?> preAlertEnabled;
  final Value<String?> alarmStyle;
  final Value<String?> dismissMethod;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> lastUsedAt;
  final Value<int> rowid;
  const FavoriteRoutesCompanion({
    this.id = const Value.absent(),
    this.position = const Value.absent(),
    this.label = const Value.absent(),
    this.icon = const Value.absent(),
    this.destName = const Value.absent(),
    this.destDetail = const Value.absent(),
    this.destKind = const Value.absent(),
    this.destLat = const Value.absent(),
    this.destLng = const Value.absent(),
    this.vehicleHint = const Value.absent(),
    this.mode = const Value.absent(),
    this.distanceThresholdM = const Value.absent(),
    this.timeThresholdMin = const Value.absent(),
    this.smartTargetMin = const Value.absent(),
    this.preAlertEnabled = const Value.absent(),
    this.alarmStyle = const Value.absent(),
    this.dismissMethod = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FavoriteRoutesCompanion.insert({
    required String id,
    required int position,
    this.label = const Value.absent(),
    required FavoriteIcon icon,
    required String destName,
    this.destDetail = const Value.absent(),
    required DestinationKind destKind,
    required double destLat,
    required double destLng,
    this.vehicleHint = const Value.absent(),
    this.mode = const Value.absent(),
    this.distanceThresholdM = const Value.absent(),
    this.timeThresholdMin = const Value.absent(),
    this.smartTargetMin = const Value.absent(),
    this.preAlertEnabled = const Value.absent(),
    this.alarmStyle = const Value.absent(),
    this.dismissMethod = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       position = Value(position),
       icon = Value(icon),
       destName = Value(destName),
       destKind = Value(destKind),
       destLat = Value(destLat),
       destLng = Value(destLng),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<FavoriteRouteRow> custom({
    Expression<String>? id,
    Expression<int>? position,
    Expression<String>? label,
    Expression<String>? icon,
    Expression<String>? destName,
    Expression<String>? destDetail,
    Expression<String>? destKind,
    Expression<double>? destLat,
    Expression<double>? destLng,
    Expression<String>? vehicleHint,
    Expression<String>? mode,
    Expression<int>? distanceThresholdM,
    Expression<int>? timeThresholdMin,
    Expression<int>? smartTargetMin,
    Expression<bool>? preAlertEnabled,
    Expression<String>? alarmStyle,
    Expression<String>? dismissMethod,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? lastUsedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (position != null) 'position': position,
      if (label != null) 'label': label,
      if (icon != null) 'icon': icon,
      if (destName != null) 'dest_name': destName,
      if (destDetail != null) 'dest_detail': destDetail,
      if (destKind != null) 'dest_kind': destKind,
      if (destLat != null) 'dest_lat': destLat,
      if (destLng != null) 'dest_lng': destLng,
      if (vehicleHint != null) 'vehicle_hint': vehicleHint,
      if (mode != null) 'mode': mode,
      if (distanceThresholdM != null)
        'distance_threshold_m': distanceThresholdM,
      if (timeThresholdMin != null) 'time_threshold_min': timeThresholdMin,
      if (smartTargetMin != null) 'smart_target_min': smartTargetMin,
      if (preAlertEnabled != null) 'pre_alert_enabled': preAlertEnabled,
      if (alarmStyle != null) 'alarm_style': alarmStyle,
      if (dismissMethod != null) 'dismiss_method': dismissMethod,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FavoriteRoutesCompanion copyWith({
    Value<String>? id,
    Value<int>? position,
    Value<String?>? label,
    Value<FavoriteIcon>? icon,
    Value<String>? destName,
    Value<String?>? destDetail,
    Value<DestinationKind>? destKind,
    Value<double>? destLat,
    Value<double>? destLng,
    Value<VehicleKindMsg?>? vehicleHint,
    Value<AlarmModeMsg?>? mode,
    Value<int?>? distanceThresholdM,
    Value<int?>? timeThresholdMin,
    Value<int?>? smartTargetMin,
    Value<bool?>? preAlertEnabled,
    Value<String?>? alarmStyle,
    Value<String?>? dismissMethod,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? lastUsedAt,
    Value<int>? rowid,
  }) {
    return FavoriteRoutesCompanion(
      id: id ?? this.id,
      position: position ?? this.position,
      label: label ?? this.label,
      icon: icon ?? this.icon,
      destName: destName ?? this.destName,
      destDetail: destDetail ?? this.destDetail,
      destKind: destKind ?? this.destKind,
      destLat: destLat ?? this.destLat,
      destLng: destLng ?? this.destLng,
      vehicleHint: vehicleHint ?? this.vehicleHint,
      mode: mode ?? this.mode,
      distanceThresholdM: distanceThresholdM ?? this.distanceThresholdM,
      timeThresholdMin: timeThresholdMin ?? this.timeThresholdMin,
      smartTargetMin: smartTargetMin ?? this.smartTargetMin,
      preAlertEnabled: preAlertEnabled ?? this.preAlertEnabled,
      alarmStyle: alarmStyle ?? this.alarmStyle,
      dismissMethod: dismissMethod ?? this.dismissMethod,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(
        $FavoriteRoutesTable.$convertericon.toSql(icon.value),
      );
    }
    if (destName.present) {
      map['dest_name'] = Variable<String>(destName.value);
    }
    if (destDetail.present) {
      map['dest_detail'] = Variable<String>(destDetail.value);
    }
    if (destKind.present) {
      map['dest_kind'] = Variable<String>(
        $FavoriteRoutesTable.$converterdestKind.toSql(destKind.value),
      );
    }
    if (destLat.present) {
      map['dest_lat'] = Variable<double>(destLat.value);
    }
    if (destLng.present) {
      map['dest_lng'] = Variable<double>(destLng.value);
    }
    if (vehicleHint.present) {
      map['vehicle_hint'] = Variable<String>(
        $FavoriteRoutesTable.$convertervehicleHintn.toSql(vehicleHint.value),
      );
    }
    if (mode.present) {
      map['mode'] = Variable<String>(
        $FavoriteRoutesTable.$convertermoden.toSql(mode.value),
      );
    }
    if (distanceThresholdM.present) {
      map['distance_threshold_m'] = Variable<int>(distanceThresholdM.value);
    }
    if (timeThresholdMin.present) {
      map['time_threshold_min'] = Variable<int>(timeThresholdMin.value);
    }
    if (smartTargetMin.present) {
      map['smart_target_min'] = Variable<int>(smartTargetMin.value);
    }
    if (preAlertEnabled.present) {
      map['pre_alert_enabled'] = Variable<bool>(preAlertEnabled.value);
    }
    if (alarmStyle.present) {
      map['alarm_style'] = Variable<String>(alarmStyle.value);
    }
    if (dismissMethod.present) {
      map['dismiss_method'] = Variable<String>(dismissMethod.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<int>(lastUsedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FavoriteRoutesCompanion(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('label: $label, ')
          ..write('icon: $icon, ')
          ..write('destName: $destName, ')
          ..write('destDetail: $destDetail, ')
          ..write('destKind: $destKind, ')
          ..write('destLat: $destLat, ')
          ..write('destLng: $destLng, ')
          ..write('vehicleHint: $vehicleHint, ')
          ..write('mode: $mode, ')
          ..write('distanceThresholdM: $distanceThresholdM, ')
          ..write('timeThresholdMin: $timeThresholdMin, ')
          ..write('smartTargetMin: $smartTargetMin, ')
          ..write('preAlertEnabled: $preAlertEnabled, ')
          ..write('alarmStyle: $alarmStyle, ')
          ..write('dismissMethod: $dismissMethod, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $TripsTable trips = $TripsTable(this);
  late final $FavoriteRoutesTable favoriteRoutes = $FavoriteRoutesTable(this);
  late final Index tripsStartedAt = Index(
    'trips_started_at',
    'CREATE INDEX trips_started_at ON trips (started_at)',
  );
  late final Index favoriteRoutesPosition = Index(
    'favorite_routes_position',
    'CREATE INDEX favorite_routes_position ON favorite_routes (position)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    trips,
    favoriteRoutes,
    tripsStartedAt,
    favoriteRoutesPosition,
  ];
}

typedef $$TripsTableCreateCompanionBuilder = TripsCompanion Function({
  required String id,
  required String destinationName,
  Value<String?> destinationDetail,
  required DestinationKind destinationKind,
  required double destLat,
  required double destLng,
  required DestinationSource destSource,
  required AlarmModeMsg mode,
  Value<int?> distanceThresholdM,
  Value<int?> timeThresholdMin,
  required bool preAlertEnabled,
  required VehicleKindMsg vehicleHint,
  Value<bool> simulated,
  required int startedAt,
  Value<int?> endedAt,
  Value<TripOutcomeMsg?> result,
  Value<EndReasonMsg?> endReason,
  Value<int?> alarmAt,
  Value<AlarmReasonMsg?> alarmReason,
  Value<int?> dismissedAt,
  Value<int> snoozeCount,
  Value<int?> travelledM,
  Value<VehicleKindMsg?> vehicleGuess,
  Value<int> rowid,
});
typedef $$TripsTableUpdateCompanionBuilder = TripsCompanion Function({
  Value<String> id,
  Value<String> destinationName,
  Value<String?> destinationDetail,
  Value<DestinationKind> destinationKind,
  Value<double> destLat,
  Value<double> destLng,
  Value<DestinationSource> destSource,
  Value<AlarmModeMsg> mode,
  Value<int?> distanceThresholdM,
  Value<int?> timeThresholdMin,
  Value<bool> preAlertEnabled,
  Value<VehicleKindMsg> vehicleHint,
  Value<bool> simulated,
  Value<int> startedAt,
  Value<int?> endedAt,
  Value<TripOutcomeMsg?> result,
  Value<EndReasonMsg?> endReason,
  Value<int?> alarmAt,
  Value<AlarmReasonMsg?> alarmReason,
  Value<int?> dismissedAt,
  Value<int> snoozeCount,
  Value<int?> travelledM,
  Value<VehicleKindMsg?> vehicleGuess,
  Value<int> rowid,
});

class $$TripsTableFilterComposer extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationName => $composableBuilder(
    column: $table.destinationName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destinationDetail => $composableBuilder(
    column: $table.destinationDetail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DestinationKind, DestinationKind, String>
  get destinationKind => $composableBuilder(
    column: $table.destinationKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get destLat => $composableBuilder(
    column: $table.destLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get destLng => $composableBuilder(
    column: $table.destLng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DestinationSource, DestinationSource, String>
  get destSource => $composableBuilder(
    column: $table.destSource,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<AlarmModeMsg, AlarmModeMsg, String> get mode =>
      $composableBuilder(
        column: $table.mode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get distanceThresholdM => $composableBuilder(
    column: $table.distanceThresholdM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeThresholdMin => $composableBuilder(
    column: $table.timeThresholdMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get preAlertEnabled => $composableBuilder(
    column: $table.preAlertEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VehicleKindMsg, VehicleKindMsg, String>
  get vehicleHint => $composableBuilder(
    column: $table.vehicleHint,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get simulated => $composableBuilder(
    column: $table.simulated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TripOutcomeMsg?, TripOutcomeMsg, String>
  get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<EndReasonMsg?, EndReasonMsg, String>
  get endReason => $composableBuilder(
    column: $table.endReason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get alarmAt => $composableBuilder(
    column: $table.alarmAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AlarmReasonMsg?, AlarmReasonMsg, String>
  get alarmReason => $composableBuilder(
    column: $table.alarmReason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get snoozeCount => $composableBuilder(
    column: $table.snoozeCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get travelledM => $composableBuilder(
    column: $table.travelledM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VehicleKindMsg?, VehicleKindMsg, String>
  get vehicleGuess => $composableBuilder(
    column: $table.vehicleGuess,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$TripsTableOrderingComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationName => $composableBuilder(
    column: $table.destinationName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationDetail => $composableBuilder(
    column: $table.destinationDetail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destinationKind => $composableBuilder(
    column: $table.destinationKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get destLat => $composableBuilder(
    column: $table.destLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get destLng => $composableBuilder(
    column: $table.destLng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destSource => $composableBuilder(
    column: $table.destSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get distanceThresholdM => $composableBuilder(
    column: $table.distanceThresholdM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeThresholdMin => $composableBuilder(
    column: $table.timeThresholdMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get preAlertEnabled => $composableBuilder(
    column: $table.preAlertEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehicleHint => $composableBuilder(
    column: $table.vehicleHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get simulated => $composableBuilder(
    column: $table.simulated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endReason => $composableBuilder(
    column: $table.endReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get alarmAt => $composableBuilder(
    column: $table.alarmAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alarmReason => $composableBuilder(
    column: $table.alarmReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get snoozeCount => $composableBuilder(
    column: $table.snoozeCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get travelledM => $composableBuilder(
    column: $table.travelledM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehicleGuess => $composableBuilder(
    column: $table.vehicleGuess,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TripsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TripsTable> {
  $$TripsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get destinationName => $composableBuilder(
    column: $table.destinationName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get destinationDetail => $composableBuilder(
    column: $table.destinationDetail,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DestinationKind, String>
  get destinationKind => $composableBuilder(
    column: $table.destinationKind,
    builder: (column) => column,
  );

  GeneratedColumn<double> get destLat =>
      $composableBuilder(column: $table.destLat, builder: (column) => column);

  GeneratedColumn<double> get destLng =>
      $composableBuilder(column: $table.destLng, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DestinationSource, String> get destSource =>
      $composableBuilder(
        column: $table.destSource,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<AlarmModeMsg, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get distanceThresholdM => $composableBuilder(
    column: $table.distanceThresholdM,
    builder: (column) => column,
  );

  GeneratedColumn<int> get timeThresholdMin => $composableBuilder(
    column: $table.timeThresholdMin,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get preAlertEnabled => $composableBuilder(
    column: $table.preAlertEnabled,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<VehicleKindMsg, String> get vehicleHint =>
      $composableBuilder(
        column: $table.vehicleHint,
        builder: (column) => column,
      );

  GeneratedColumn<bool> get simulated =>
      $composableBuilder(column: $table.simulated, builder: (column) => column);

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TripOutcomeMsg?, String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumnWithTypeConverter<EndReasonMsg?, String> get endReason =>
      $composableBuilder(column: $table.endReason, builder: (column) => column);

  GeneratedColumn<int> get alarmAt =>
      $composableBuilder(column: $table.alarmAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AlarmReasonMsg?, String> get alarmReason =>
      $composableBuilder(
        column: $table.alarmReason,
        builder: (column) => column,
      );

  GeneratedColumn<int> get dismissedAt => $composableBuilder(
    column: $table.dismissedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get snoozeCount => $composableBuilder(
    column: $table.snoozeCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get travelledM => $composableBuilder(
    column: $table.travelledM,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<VehicleKindMsg?, String> get vehicleGuess =>
      $composableBuilder(
        column: $table.vehicleGuess,
        builder: (column) => column,
      );
}

class $$TripsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TripsTable,
          TripRow,
          $$TripsTableFilterComposer,
          $$TripsTableOrderingComposer,
          $$TripsTableAnnotationComposer,
          $$TripsTableCreateCompanionBuilder,
          $$TripsTableUpdateCompanionBuilder,
          (TripRow, BaseReferences<_$AppDatabase, $TripsTable, TripRow>),
          TripRow,
          PrefetchHooks Function()
        > {
  $$TripsTableTableManager(_$AppDatabase db, $TripsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TripsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TripsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TripsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> destinationName = const Value.absent(),
                Value<String?> destinationDetail = const Value.absent(),
                Value<DestinationKind> destinationKind = const Value.absent(),
                Value<double> destLat = const Value.absent(),
                Value<double> destLng = const Value.absent(),
                Value<DestinationSource> destSource = const Value.absent(),
                Value<AlarmModeMsg> mode = const Value.absent(),
                Value<int?> distanceThresholdM = const Value.absent(),
                Value<int?> timeThresholdMin = const Value.absent(),
                Value<bool> preAlertEnabled = const Value.absent(),
                Value<VehicleKindMsg> vehicleHint = const Value.absent(),
                Value<bool> simulated = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<int?> endedAt = const Value.absent(),
                Value<TripOutcomeMsg?> result = const Value.absent(),
                Value<EndReasonMsg?> endReason = const Value.absent(),
                Value<int?> alarmAt = const Value.absent(),
                Value<AlarmReasonMsg?> alarmReason = const Value.absent(),
                Value<int?> dismissedAt = const Value.absent(),
                Value<int> snoozeCount = const Value.absent(),
                Value<int?> travelledM = const Value.absent(),
                Value<VehicleKindMsg?> vehicleGuess = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion(
                id: id,
                destinationName: destinationName,
                destinationDetail: destinationDetail,
                destinationKind: destinationKind,
                destLat: destLat,
                destLng: destLng,
                destSource: destSource,
                mode: mode,
                distanceThresholdM: distanceThresholdM,
                timeThresholdMin: timeThresholdMin,
                preAlertEnabled: preAlertEnabled,
                vehicleHint: vehicleHint,
                simulated: simulated,
                startedAt: startedAt,
                endedAt: endedAt,
                result: result,
                endReason: endReason,
                alarmAt: alarmAt,
                alarmReason: alarmReason,
                dismissedAt: dismissedAt,
                snoozeCount: snoozeCount,
                travelledM: travelledM,
                vehicleGuess: vehicleGuess,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String destinationName,
                Value<String?> destinationDetail = const Value.absent(),
                required DestinationKind destinationKind,
                required double destLat,
                required double destLng,
                required DestinationSource destSource,
                required AlarmModeMsg mode,
                Value<int?> distanceThresholdM = const Value.absent(),
                Value<int?> timeThresholdMin = const Value.absent(),
                required bool preAlertEnabled,
                required VehicleKindMsg vehicleHint,
                Value<bool> simulated = const Value.absent(),
                required int startedAt,
                Value<int?> endedAt = const Value.absent(),
                Value<TripOutcomeMsg?> result = const Value.absent(),
                Value<EndReasonMsg?> endReason = const Value.absent(),
                Value<int?> alarmAt = const Value.absent(),
                Value<AlarmReasonMsg?> alarmReason = const Value.absent(),
                Value<int?> dismissedAt = const Value.absent(),
                Value<int> snoozeCount = const Value.absent(),
                Value<int?> travelledM = const Value.absent(),
                Value<VehicleKindMsg?> vehicleGuess = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TripsCompanion.insert(
                id: id,
                destinationName: destinationName,
                destinationDetail: destinationDetail,
                destinationKind: destinationKind,
                destLat: destLat,
                destLng: destLng,
                destSource: destSource,
                mode: mode,
                distanceThresholdM: distanceThresholdM,
                timeThresholdMin: timeThresholdMin,
                preAlertEnabled: preAlertEnabled,
                vehicleHint: vehicleHint,
                simulated: simulated,
                startedAt: startedAt,
                endedAt: endedAt,
                result: result,
                endReason: endReason,
                alarmAt: alarmAt,
                alarmReason: alarmReason,
                dismissedAt: dismissedAt,
                snoozeCount: snoozeCount,
                travelledM: travelledM,
                vehicleGuess: vehicleGuess,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TripsTable, TripRow>(table),
                  BaseReferences<_$AppDatabase, $TripsTable, TripRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TripsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TripsTable,
      TripRow,
      $$TripsTableFilterComposer,
      $$TripsTableOrderingComposer,
      $$TripsTableAnnotationComposer,
      $$TripsTableCreateCompanionBuilder,
      $$TripsTableUpdateCompanionBuilder,
      (TripRow, BaseReferences<_$AppDatabase, $TripsTable, TripRow>),
      TripRow,
      PrefetchHooks Function()
    >;
typedef $$FavoriteRoutesTableCreateCompanionBuilder =
    FavoriteRoutesCompanion Function({
      required String id,
      required int position,
      Value<String?> label,
      required FavoriteIcon icon,
      required String destName,
      Value<String?> destDetail,
      required DestinationKind destKind,
      required double destLat,
      required double destLng,
      Value<VehicleKindMsg?> vehicleHint,
      Value<AlarmModeMsg?> mode,
      Value<int?> distanceThresholdM,
      Value<int?> timeThresholdMin,
      Value<int?> smartTargetMin,
      Value<bool?> preAlertEnabled,
      Value<String?> alarmStyle,
      Value<String?> dismissMethod,
      required int createdAt,
      required int updatedAt,
      Value<int?> lastUsedAt,
      Value<int> rowid,
    });
typedef $$FavoriteRoutesTableUpdateCompanionBuilder =
    FavoriteRoutesCompanion Function({
      Value<String> id,
      Value<int> position,
      Value<String?> label,
      Value<FavoriteIcon> icon,
      Value<String> destName,
      Value<String?> destDetail,
      Value<DestinationKind> destKind,
      Value<double> destLat,
      Value<double> destLng,
      Value<VehicleKindMsg?> vehicleHint,
      Value<AlarmModeMsg?> mode,
      Value<int?> distanceThresholdM,
      Value<int?> timeThresholdMin,
      Value<int?> smartTargetMin,
      Value<bool?> preAlertEnabled,
      Value<String?> alarmStyle,
      Value<String?> dismissMethod,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> lastUsedAt,
      Value<int> rowid,
    });

class $$FavoriteRoutesTableFilterComposer
    extends Composer<_$AppDatabase, $FavoriteRoutesTable> {
  $$FavoriteRoutesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<FavoriteIcon, FavoriteIcon, String> get icon =>
      $composableBuilder(
        column: $table.icon,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get destName => $composableBuilder(
    column: $table.destName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get destDetail => $composableBuilder(
    column: $table.destDetail,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DestinationKind, DestinationKind, String>
  get destKind => $composableBuilder(
    column: $table.destKind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get destLat => $composableBuilder(
    column: $table.destLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get destLng => $composableBuilder(
    column: $table.destLng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<VehicleKindMsg?, VehicleKindMsg, String>
  get vehicleHint => $composableBuilder(
    column: $table.vehicleHint,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<AlarmModeMsg?, AlarmModeMsg, String>
  get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get distanceThresholdM => $composableBuilder(
    column: $table.distanceThresholdM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get timeThresholdMin => $composableBuilder(
    column: $table.timeThresholdMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get smartTargetMin => $composableBuilder(
    column: $table.smartTargetMin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get preAlertEnabled => $composableBuilder(
    column: $table.preAlertEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alarmStyle => $composableBuilder(
    column: $table.alarmStyle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dismissMethod => $composableBuilder(
    column: $table.dismissMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FavoriteRoutesTableOrderingComposer
    extends Composer<_$AppDatabase, $FavoriteRoutesTable> {
  $$FavoriteRoutesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destName => $composableBuilder(
    column: $table.destName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destDetail => $composableBuilder(
    column: $table.destDetail,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get destKind => $composableBuilder(
    column: $table.destKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get destLat => $composableBuilder(
    column: $table.destLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get destLng => $composableBuilder(
    column: $table.destLng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get vehicleHint => $composableBuilder(
    column: $table.vehicleHint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get distanceThresholdM => $composableBuilder(
    column: $table.distanceThresholdM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get timeThresholdMin => $composableBuilder(
    column: $table.timeThresholdMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get smartTargetMin => $composableBuilder(
    column: $table.smartTargetMin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get preAlertEnabled => $composableBuilder(
    column: $table.preAlertEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alarmStyle => $composableBuilder(
    column: $table.alarmStyle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dismissMethod => $composableBuilder(
    column: $table.dismissMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FavoriteRoutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $FavoriteRoutesTable> {
  $$FavoriteRoutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumnWithTypeConverter<FavoriteIcon, String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get destName =>
      $composableBuilder(column: $table.destName, builder: (column) => column);

  GeneratedColumn<String> get destDetail => $composableBuilder(
    column: $table.destDetail,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DestinationKind, String> get destKind =>
      $composableBuilder(column: $table.destKind, builder: (column) => column);

  GeneratedColumn<double> get destLat =>
      $composableBuilder(column: $table.destLat, builder: (column) => column);

  GeneratedColumn<double> get destLng =>
      $composableBuilder(column: $table.destLng, builder: (column) => column);

  GeneratedColumnWithTypeConverter<VehicleKindMsg?, String> get vehicleHint =>
      $composableBuilder(
        column: $table.vehicleHint,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<AlarmModeMsg?, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get distanceThresholdM => $composableBuilder(
    column: $table.distanceThresholdM,
    builder: (column) => column,
  );

  GeneratedColumn<int> get timeThresholdMin => $composableBuilder(
    column: $table.timeThresholdMin,
    builder: (column) => column,
  );

  GeneratedColumn<int> get smartTargetMin => $composableBuilder(
    column: $table.smartTargetMin,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get preAlertEnabled => $composableBuilder(
    column: $table.preAlertEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get alarmStyle => $composableBuilder(
    column: $table.alarmStyle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dismissMethod => $composableBuilder(
    column: $table.dismissMethod,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => column,
  );
}

class $$FavoriteRoutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FavoriteRoutesTable,
          FavoriteRouteRow,
          $$FavoriteRoutesTableFilterComposer,
          $$FavoriteRoutesTableOrderingComposer,
          $$FavoriteRoutesTableAnnotationComposer,
          $$FavoriteRoutesTableCreateCompanionBuilder,
          $$FavoriteRoutesTableUpdateCompanionBuilder,
          (
            FavoriteRouteRow,
            BaseReferences<
              _$AppDatabase,
              $FavoriteRoutesTable,
              FavoriteRouteRow
            >,
          ),
          FavoriteRouteRow,
          PrefetchHooks Function()
        > {
  $$FavoriteRoutesTableTableManager(
    _$AppDatabase db,
    $FavoriteRoutesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FavoriteRoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FavoriteRoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FavoriteRoutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<FavoriteIcon> icon = const Value.absent(),
                Value<String> destName = const Value.absent(),
                Value<String?> destDetail = const Value.absent(),
                Value<DestinationKind> destKind = const Value.absent(),
                Value<double> destLat = const Value.absent(),
                Value<double> destLng = const Value.absent(),
                Value<VehicleKindMsg?> vehicleHint = const Value.absent(),
                Value<AlarmModeMsg?> mode = const Value.absent(),
                Value<int?> distanceThresholdM = const Value.absent(),
                Value<int?> timeThresholdMin = const Value.absent(),
                Value<int?> smartTargetMin = const Value.absent(),
                Value<bool?> preAlertEnabled = const Value.absent(),
                Value<String?> alarmStyle = const Value.absent(),
                Value<String?> dismissMethod = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoriteRoutesCompanion(
                id: id,
                position: position,
                label: label,
                icon: icon,
                destName: destName,
                destDetail: destDetail,
                destKind: destKind,
                destLat: destLat,
                destLng: destLng,
                vehicleHint: vehicleHint,
                mode: mode,
                distanceThresholdM: distanceThresholdM,
                timeThresholdMin: timeThresholdMin,
                smartTargetMin: smartTargetMin,
                preAlertEnabled: preAlertEnabled,
                alarmStyle: alarmStyle,
                dismissMethod: dismissMethod,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int position,
                Value<String?> label = const Value.absent(),
                required FavoriteIcon icon,
                required String destName,
                Value<String?> destDetail = const Value.absent(),
                required DestinationKind destKind,
                required double destLat,
                required double destLng,
                Value<VehicleKindMsg?> vehicleHint = const Value.absent(),
                Value<AlarmModeMsg?> mode = const Value.absent(),
                Value<int?> distanceThresholdM = const Value.absent(),
                Value<int?> timeThresholdMin = const Value.absent(),
                Value<int?> smartTargetMin = const Value.absent(),
                Value<bool?> preAlertEnabled = const Value.absent(),
                Value<String?> alarmStyle = const Value.absent(),
                Value<String?> dismissMethod = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FavoriteRoutesCompanion.insert(
                id: id,
                position: position,
                label: label,
                icon: icon,
                destName: destName,
                destDetail: destDetail,
                destKind: destKind,
                destLat: destLat,
                destLng: destLng,
                vehicleHint: vehicleHint,
                mode: mode,
                distanceThresholdM: distanceThresholdM,
                timeThresholdMin: timeThresholdMin,
                smartTargetMin: smartTargetMin,
                preAlertEnabled: preAlertEnabled,
                alarmStyle: alarmStyle,
                dismissMethod: dismissMethod,
                createdAt: createdAt,
                updatedAt: updatedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FavoriteRoutesTable, FavoriteRouteRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FavoriteRoutesTable,
                    FavoriteRouteRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FavoriteRoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FavoriteRoutesTable,
      FavoriteRouteRow,
      $$FavoriteRoutesTableFilterComposer,
      $$FavoriteRoutesTableOrderingComposer,
      $$FavoriteRoutesTableAnnotationComposer,
      $$FavoriteRoutesTableCreateCompanionBuilder,
      $$FavoriteRoutesTableUpdateCompanionBuilder,
      (
        FavoriteRouteRow,
        BaseReferences<_$AppDatabase, $FavoriteRoutesTable, FavoriteRouteRow>,
      ),
      FavoriteRouteRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$TripsTableTableManager get trips =>
      $$TripsTableTableManager(_db, _db.trips);
  $$FavoriteRoutesTableTableManager get favoriteRoutes =>
      $$FavoriteRoutesTableTableManager(_db, _db.favoriteRoutes);
}
