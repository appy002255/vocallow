// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $AppMetaTable extends AppMeta with TableInfo<$AppMetaTable, AppMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_meta';
  @override
  VerificationContext validateIntegrity(Insertable<AppMetaData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  AppMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppMetaData(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $AppMetaTable createAlias(String alias) {
    return $AppMetaTable(attachedDatabase, alias);
  }
}

class AppMetaData extends DataClass implements Insertable<AppMetaData> {
  final String key;
  final String value;
  final int updatedAt;
  const AppMetaData(
      {required this.key, required this.value, required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  AppMetaCompanion toCompanion(bool nullToAbsent) {
    return AppMetaCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory AppMetaData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppMetaData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  AppMetaData copyWith({String? key, String? value, int? updatedAt}) =>
      AppMetaData(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  AppMetaData copyWithCompanion(AppMetaCompanion data) {
    return AppMetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppMetaData(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppMetaData &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class AppMetaCompanion extends UpdateCompanion<AppMetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const AppMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppMetaCompanion.insert({
    required String key,
    required String value,
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value),
        updatedAt = Value(updatedAt);
  static Insertable<AppMetaData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppMetaCompanion copyWith(
      {Value<String>? key,
      Value<String>? value,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return AppMetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WordsTable extends Words with TableInfo<$WordsTable, Word> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _wordKeyMeta =
      const VerificationMeta('wordKey');
  @override
  late final GeneratedColumn<String> wordKey = GeneratedColumn<String>(
      'word_key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _rawHeadwordMeta =
      const VerificationMeta('rawHeadword');
  @override
  late final GeneratedColumn<String> rawHeadword = GeneratedColumn<String>(
      'raw_headword', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _wordMeta = const VerificationMeta('word');
  @override
  late final GeneratedColumn<String> word = GeneratedColumn<String>(
      'word', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _wordLowerMeta =
      const VerificationMeta('wordLower');
  @override
  late final GeneratedColumn<String> wordLower = GeneratedColumn<String>(
      'word_lower', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _posMeta = const VerificationMeta('pos');
  @override
  late final GeneratedColumn<String> pos = GeneratedColumn<String>(
      'pos', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _zhMeaningMeta =
      const VerificationMeta('zhMeaning');
  @override
  late final GeneratedColumn<String> zhMeaning = GeneratedColumn<String>(
      'zh_meaning', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _enDefinitionMeta =
      const VerificationMeta('enDefinition');
  @override
  late final GeneratedColumn<String> enDefinition = GeneratedColumn<String>(
      'en_definition', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _ipaMeta = const VerificationMeta('ipa');
  @override
  late final GeneratedColumn<String> ipa = GeneratedColumn<String>(
      'ipa', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _kkPhoneticMeta =
      const VerificationMeta('kkPhonetic');
  @override
  late final GeneratedColumn<String> kkPhonetic = GeneratedColumn<String>(
      'kk_phonetic', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _ttsTextMeta =
      const VerificationMeta('ttsText');
  @override
  late final GeneratedColumn<String> ttsText = GeneratedColumn<String>(
      'tts_text', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _gsatLevelMeta =
      const VerificationMeta('gsatLevel');
  @override
  late final GeneratedColumn<int> gsatLevel = GeneratedColumn<int>(
      'gsat_level', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _appendixCategoryMeta =
      const VerificationMeta('appendixCategory');
  @override
  late final GeneratedColumn<String> appendixCategory = GeneratedColumn<String>(
      'appendix_category', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _variantsJsonMeta =
      const VerificationMeta('variantsJson');
  @override
  late final GeneratedColumn<String> variantsJson = GeneratedColumn<String>(
      'variants_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _derivedFormsJsonMeta =
      const VerificationMeta('derivedFormsJson');
  @override
  late final GeneratedColumn<String> derivedFormsJson = GeneratedColumn<String>(
      'derived_forms_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _inflectionsJsonMeta =
      const VerificationMeta('inflectionsJson');
  @override
  late final GeneratedColumn<String> inflectionsJson = GeneratedColumn<String>(
      'inflections_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _exampleEnMeta =
      const VerificationMeta('exampleEn');
  @override
  late final GeneratedColumn<String> exampleEn = GeneratedColumn<String>(
      'example_en', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _exampleZhMeta =
      const VerificationMeta('exampleZh');
  @override
  late final GeneratedColumn<String> exampleZh = GeneratedColumn<String>(
      'example_zh', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _rootBreakdownMeta =
      const VerificationMeta('rootBreakdown');
  @override
  late final GeneratedColumn<String> rootBreakdown = GeneratedColumn<String>(
      'root_breakdown', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _synonymsJsonMeta =
      const VerificationMeta('synonymsJson');
  @override
  late final GeneratedColumn<String> synonymsJson = GeneratedColumn<String>(
      'synonyms_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _audioUrlMeta =
      const VerificationMeta('audioUrl');
  @override
  late final GeneratedColumn<String> audioUrl = GeneratedColumn<String>(
      'audio_url', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _frequencyRankMeta =
      const VerificationMeta('frequencyRank');
  @override
  late final GeneratedColumn<int> frequencyRank = GeneratedColumn<int>(
      'frequency_rank', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(99999));
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('bundled'));
  static const VerificationMeta _isActiveMeta =
      const VerificationMeta('isActive');
  @override
  late final GeneratedColumn<int> isActive = GeneratedColumn<int>(
      'is_active', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        wordKey,
        rawHeadword,
        word,
        wordLower,
        pos,
        zhMeaning,
        enDefinition,
        ipa,
        kkPhonetic,
        ttsText,
        gsatLevel,
        appendixCategory,
        variantsJson,
        derivedFormsJson,
        inflectionsJson,
        exampleEn,
        exampleZh,
        rootBreakdown,
        synonymsJson,
        notes,
        audioUrl,
        frequencyRank,
        source,
        isActive,
        createdAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'words';
  @override
  VerificationContext validateIntegrity(Insertable<Word> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('word_key')) {
      context.handle(_wordKeyMeta,
          wordKey.isAcceptableOrUnknown(data['word_key']!, _wordKeyMeta));
    } else if (isInserting) {
      context.missing(_wordKeyMeta);
    }
    if (data.containsKey('raw_headword')) {
      context.handle(
          _rawHeadwordMeta,
          rawHeadword.isAcceptableOrUnknown(
              data['raw_headword']!, _rawHeadwordMeta));
    } else if (isInserting) {
      context.missing(_rawHeadwordMeta);
    }
    if (data.containsKey('word')) {
      context.handle(
          _wordMeta, word.isAcceptableOrUnknown(data['word']!, _wordMeta));
    } else if (isInserting) {
      context.missing(_wordMeta);
    }
    if (data.containsKey('word_lower')) {
      context.handle(_wordLowerMeta,
          wordLower.isAcceptableOrUnknown(data['word_lower']!, _wordLowerMeta));
    } else if (isInserting) {
      context.missing(_wordLowerMeta);
    }
    if (data.containsKey('pos')) {
      context.handle(
          _posMeta, pos.isAcceptableOrUnknown(data['pos']!, _posMeta));
    } else if (isInserting) {
      context.missing(_posMeta);
    }
    if (data.containsKey('zh_meaning')) {
      context.handle(_zhMeaningMeta,
          zhMeaning.isAcceptableOrUnknown(data['zh_meaning']!, _zhMeaningMeta));
    } else if (isInserting) {
      context.missing(_zhMeaningMeta);
    }
    if (data.containsKey('en_definition')) {
      context.handle(
          _enDefinitionMeta,
          enDefinition.isAcceptableOrUnknown(
              data['en_definition']!, _enDefinitionMeta));
    }
    if (data.containsKey('ipa')) {
      context.handle(
          _ipaMeta, ipa.isAcceptableOrUnknown(data['ipa']!, _ipaMeta));
    }
    if (data.containsKey('kk_phonetic')) {
      context.handle(
          _kkPhoneticMeta,
          kkPhonetic.isAcceptableOrUnknown(
              data['kk_phonetic']!, _kkPhoneticMeta));
    }
    if (data.containsKey('tts_text')) {
      context.handle(_ttsTextMeta,
          ttsText.isAcceptableOrUnknown(data['tts_text']!, _ttsTextMeta));
    }
    if (data.containsKey('gsat_level')) {
      context.handle(_gsatLevelMeta,
          gsatLevel.isAcceptableOrUnknown(data['gsat_level']!, _gsatLevelMeta));
    }
    if (data.containsKey('appendix_category')) {
      context.handle(
          _appendixCategoryMeta,
          appendixCategory.isAcceptableOrUnknown(
              data['appendix_category']!, _appendixCategoryMeta));
    }
    if (data.containsKey('variants_json')) {
      context.handle(
          _variantsJsonMeta,
          variantsJson.isAcceptableOrUnknown(
              data['variants_json']!, _variantsJsonMeta));
    }
    if (data.containsKey('derived_forms_json')) {
      context.handle(
          _derivedFormsJsonMeta,
          derivedFormsJson.isAcceptableOrUnknown(
              data['derived_forms_json']!, _derivedFormsJsonMeta));
    }
    if (data.containsKey('inflections_json')) {
      context.handle(
          _inflectionsJsonMeta,
          inflectionsJson.isAcceptableOrUnknown(
              data['inflections_json']!, _inflectionsJsonMeta));
    }
    if (data.containsKey('example_en')) {
      context.handle(_exampleEnMeta,
          exampleEn.isAcceptableOrUnknown(data['example_en']!, _exampleEnMeta));
    }
    if (data.containsKey('example_zh')) {
      context.handle(_exampleZhMeta,
          exampleZh.isAcceptableOrUnknown(data['example_zh']!, _exampleZhMeta));
    }
    if (data.containsKey('root_breakdown')) {
      context.handle(
          _rootBreakdownMeta,
          rootBreakdown.isAcceptableOrUnknown(
              data['root_breakdown']!, _rootBreakdownMeta));
    }
    if (data.containsKey('synonyms_json')) {
      context.handle(
          _synonymsJsonMeta,
          synonymsJson.isAcceptableOrUnknown(
              data['synonyms_json']!, _synonymsJsonMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('audio_url')) {
      context.handle(_audioUrlMeta,
          audioUrl.isAcceptableOrUnknown(data['audio_url']!, _audioUrlMeta));
    }
    if (data.containsKey('frequency_rank')) {
      context.handle(
          _frequencyRankMeta,
          frequencyRank.isAcceptableOrUnknown(
              data['frequency_rank']!, _frequencyRankMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('is_active')) {
      context.handle(_isActiveMeta,
          isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Word map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Word(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      wordKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_key'])!,
      rawHeadword: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw_headword'])!,
      word: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word'])!,
      wordLower: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_lower'])!,
      pos: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}pos'])!,
      zhMeaning: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}zh_meaning'])!,
      enDefinition: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}en_definition']),
      ipa: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ipa']),
      kkPhonetic: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kk_phonetic']),
      ttsText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}tts_text']),
      gsatLevel: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}gsat_level'])!,
      appendixCategory: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}appendix_category']),
      variantsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}variants_json'])!,
      derivedFormsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}derived_forms_json'])!,
      inflectionsJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}inflections_json'])!,
      exampleEn: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}example_en']),
      exampleZh: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}example_zh']),
      rootBreakdown: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}root_breakdown']),
      synonymsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}synonyms_json'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      audioUrl: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}audio_url']),
      frequencyRank: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}frequency_rank'])!,
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      isActive: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_active'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $WordsTable createAlias(String alias) {
    return $WordsTable(attachedDatabase, alias);
  }
}

class Word extends DataClass implements Insertable<Word> {
  final int id;
  final String wordKey;
  final String rawHeadword;
  final String word;
  final String wordLower;
  final String pos;
  final String zhMeaning;
  final String? enDefinition;
  final String? ipa;
  final String? kkPhonetic;
  final String? ttsText;
  final int gsatLevel;
  final String? appendixCategory;
  final String variantsJson;
  final String derivedFormsJson;
  final String inflectionsJson;
  final String? exampleEn;
  final String? exampleZh;
  final String? rootBreakdown;
  final String synonymsJson;
  final String? notes;
  final String? audioUrl;
  final int frequencyRank;
  final String source;
  final int isActive;
  final int createdAt;
  final int updatedAt;
  const Word(
      {required this.id,
      required this.wordKey,
      required this.rawHeadword,
      required this.word,
      required this.wordLower,
      required this.pos,
      required this.zhMeaning,
      this.enDefinition,
      this.ipa,
      this.kkPhonetic,
      this.ttsText,
      required this.gsatLevel,
      this.appendixCategory,
      required this.variantsJson,
      required this.derivedFormsJson,
      required this.inflectionsJson,
      this.exampleEn,
      this.exampleZh,
      this.rootBreakdown,
      required this.synonymsJson,
      this.notes,
      this.audioUrl,
      required this.frequencyRank,
      required this.source,
      required this.isActive,
      required this.createdAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['word_key'] = Variable<String>(wordKey);
    map['raw_headword'] = Variable<String>(rawHeadword);
    map['word'] = Variable<String>(word);
    map['word_lower'] = Variable<String>(wordLower);
    map['pos'] = Variable<String>(pos);
    map['zh_meaning'] = Variable<String>(zhMeaning);
    if (!nullToAbsent || enDefinition != null) {
      map['en_definition'] = Variable<String>(enDefinition);
    }
    if (!nullToAbsent || ipa != null) {
      map['ipa'] = Variable<String>(ipa);
    }
    if (!nullToAbsent || kkPhonetic != null) {
      map['kk_phonetic'] = Variable<String>(kkPhonetic);
    }
    if (!nullToAbsent || ttsText != null) {
      map['tts_text'] = Variable<String>(ttsText);
    }
    map['gsat_level'] = Variable<int>(gsatLevel);
    if (!nullToAbsent || appendixCategory != null) {
      map['appendix_category'] = Variable<String>(appendixCategory);
    }
    map['variants_json'] = Variable<String>(variantsJson);
    map['derived_forms_json'] = Variable<String>(derivedFormsJson);
    map['inflections_json'] = Variable<String>(inflectionsJson);
    if (!nullToAbsent || exampleEn != null) {
      map['example_en'] = Variable<String>(exampleEn);
    }
    if (!nullToAbsent || exampleZh != null) {
      map['example_zh'] = Variable<String>(exampleZh);
    }
    if (!nullToAbsent || rootBreakdown != null) {
      map['root_breakdown'] = Variable<String>(rootBreakdown);
    }
    map['synonyms_json'] = Variable<String>(synonymsJson);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || audioUrl != null) {
      map['audio_url'] = Variable<String>(audioUrl);
    }
    map['frequency_rank'] = Variable<int>(frequencyRank);
    map['source'] = Variable<String>(source);
    map['is_active'] = Variable<int>(isActive);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  WordsCompanion toCompanion(bool nullToAbsent) {
    return WordsCompanion(
      id: Value(id),
      wordKey: Value(wordKey),
      rawHeadword: Value(rawHeadword),
      word: Value(word),
      wordLower: Value(wordLower),
      pos: Value(pos),
      zhMeaning: Value(zhMeaning),
      enDefinition: enDefinition == null && nullToAbsent
          ? const Value.absent()
          : Value(enDefinition),
      ipa: ipa == null && nullToAbsent ? const Value.absent() : Value(ipa),
      kkPhonetic: kkPhonetic == null && nullToAbsent
          ? const Value.absent()
          : Value(kkPhonetic),
      ttsText: ttsText == null && nullToAbsent
          ? const Value.absent()
          : Value(ttsText),
      gsatLevel: Value(gsatLevel),
      appendixCategory: appendixCategory == null && nullToAbsent
          ? const Value.absent()
          : Value(appendixCategory),
      variantsJson: Value(variantsJson),
      derivedFormsJson: Value(derivedFormsJson),
      inflectionsJson: Value(inflectionsJson),
      exampleEn: exampleEn == null && nullToAbsent
          ? const Value.absent()
          : Value(exampleEn),
      exampleZh: exampleZh == null && nullToAbsent
          ? const Value.absent()
          : Value(exampleZh),
      rootBreakdown: rootBreakdown == null && nullToAbsent
          ? const Value.absent()
          : Value(rootBreakdown),
      synonymsJson: Value(synonymsJson),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      audioUrl: audioUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(audioUrl),
      frequencyRank: Value(frequencyRank),
      source: Value(source),
      isActive: Value(isActive),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Word.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Word(
      id: serializer.fromJson<int>(json['id']),
      wordKey: serializer.fromJson<String>(json['wordKey']),
      rawHeadword: serializer.fromJson<String>(json['rawHeadword']),
      word: serializer.fromJson<String>(json['word']),
      wordLower: serializer.fromJson<String>(json['wordLower']),
      pos: serializer.fromJson<String>(json['pos']),
      zhMeaning: serializer.fromJson<String>(json['zhMeaning']),
      enDefinition: serializer.fromJson<String?>(json['enDefinition']),
      ipa: serializer.fromJson<String?>(json['ipa']),
      kkPhonetic: serializer.fromJson<String?>(json['kkPhonetic']),
      ttsText: serializer.fromJson<String?>(json['ttsText']),
      gsatLevel: serializer.fromJson<int>(json['gsatLevel']),
      appendixCategory: serializer.fromJson<String?>(json['appendixCategory']),
      variantsJson: serializer.fromJson<String>(json['variantsJson']),
      derivedFormsJson: serializer.fromJson<String>(json['derivedFormsJson']),
      inflectionsJson: serializer.fromJson<String>(json['inflectionsJson']),
      exampleEn: serializer.fromJson<String?>(json['exampleEn']),
      exampleZh: serializer.fromJson<String?>(json['exampleZh']),
      rootBreakdown: serializer.fromJson<String?>(json['rootBreakdown']),
      synonymsJson: serializer.fromJson<String>(json['synonymsJson']),
      notes: serializer.fromJson<String?>(json['notes']),
      audioUrl: serializer.fromJson<String?>(json['audioUrl']),
      frequencyRank: serializer.fromJson<int>(json['frequencyRank']),
      source: serializer.fromJson<String>(json['source']),
      isActive: serializer.fromJson<int>(json['isActive']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'wordKey': serializer.toJson<String>(wordKey),
      'rawHeadword': serializer.toJson<String>(rawHeadword),
      'word': serializer.toJson<String>(word),
      'wordLower': serializer.toJson<String>(wordLower),
      'pos': serializer.toJson<String>(pos),
      'zhMeaning': serializer.toJson<String>(zhMeaning),
      'enDefinition': serializer.toJson<String?>(enDefinition),
      'ipa': serializer.toJson<String?>(ipa),
      'kkPhonetic': serializer.toJson<String?>(kkPhonetic),
      'ttsText': serializer.toJson<String?>(ttsText),
      'gsatLevel': serializer.toJson<int>(gsatLevel),
      'appendixCategory': serializer.toJson<String?>(appendixCategory),
      'variantsJson': serializer.toJson<String>(variantsJson),
      'derivedFormsJson': serializer.toJson<String>(derivedFormsJson),
      'inflectionsJson': serializer.toJson<String>(inflectionsJson),
      'exampleEn': serializer.toJson<String?>(exampleEn),
      'exampleZh': serializer.toJson<String?>(exampleZh),
      'rootBreakdown': serializer.toJson<String?>(rootBreakdown),
      'synonymsJson': serializer.toJson<String>(synonymsJson),
      'notes': serializer.toJson<String?>(notes),
      'audioUrl': serializer.toJson<String?>(audioUrl),
      'frequencyRank': serializer.toJson<int>(frequencyRank),
      'source': serializer.toJson<String>(source),
      'isActive': serializer.toJson<int>(isActive),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  Word copyWith(
          {int? id,
          String? wordKey,
          String? rawHeadword,
          String? word,
          String? wordLower,
          String? pos,
          String? zhMeaning,
          Value<String?> enDefinition = const Value.absent(),
          Value<String?> ipa = const Value.absent(),
          Value<String?> kkPhonetic = const Value.absent(),
          Value<String?> ttsText = const Value.absent(),
          int? gsatLevel,
          Value<String?> appendixCategory = const Value.absent(),
          String? variantsJson,
          String? derivedFormsJson,
          String? inflectionsJson,
          Value<String?> exampleEn = const Value.absent(),
          Value<String?> exampleZh = const Value.absent(),
          Value<String?> rootBreakdown = const Value.absent(),
          String? synonymsJson,
          Value<String?> notes = const Value.absent(),
          Value<String?> audioUrl = const Value.absent(),
          int? frequencyRank,
          String? source,
          int? isActive,
          int? createdAt,
          int? updatedAt}) =>
      Word(
        id: id ?? this.id,
        wordKey: wordKey ?? this.wordKey,
        rawHeadword: rawHeadword ?? this.rawHeadword,
        word: word ?? this.word,
        wordLower: wordLower ?? this.wordLower,
        pos: pos ?? this.pos,
        zhMeaning: zhMeaning ?? this.zhMeaning,
        enDefinition:
            enDefinition.present ? enDefinition.value : this.enDefinition,
        ipa: ipa.present ? ipa.value : this.ipa,
        kkPhonetic: kkPhonetic.present ? kkPhonetic.value : this.kkPhonetic,
        ttsText: ttsText.present ? ttsText.value : this.ttsText,
        gsatLevel: gsatLevel ?? this.gsatLevel,
        appendixCategory: appendixCategory.present
            ? appendixCategory.value
            : this.appendixCategory,
        variantsJson: variantsJson ?? this.variantsJson,
        derivedFormsJson: derivedFormsJson ?? this.derivedFormsJson,
        inflectionsJson: inflectionsJson ?? this.inflectionsJson,
        exampleEn: exampleEn.present ? exampleEn.value : this.exampleEn,
        exampleZh: exampleZh.present ? exampleZh.value : this.exampleZh,
        rootBreakdown:
            rootBreakdown.present ? rootBreakdown.value : this.rootBreakdown,
        synonymsJson: synonymsJson ?? this.synonymsJson,
        notes: notes.present ? notes.value : this.notes,
        audioUrl: audioUrl.present ? audioUrl.value : this.audioUrl,
        frequencyRank: frequencyRank ?? this.frequencyRank,
        source: source ?? this.source,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  Word copyWithCompanion(WordsCompanion data) {
    return Word(
      id: data.id.present ? data.id.value : this.id,
      wordKey: data.wordKey.present ? data.wordKey.value : this.wordKey,
      rawHeadword:
          data.rawHeadword.present ? data.rawHeadword.value : this.rawHeadword,
      word: data.word.present ? data.word.value : this.word,
      wordLower: data.wordLower.present ? data.wordLower.value : this.wordLower,
      pos: data.pos.present ? data.pos.value : this.pos,
      zhMeaning: data.zhMeaning.present ? data.zhMeaning.value : this.zhMeaning,
      enDefinition: data.enDefinition.present
          ? data.enDefinition.value
          : this.enDefinition,
      ipa: data.ipa.present ? data.ipa.value : this.ipa,
      kkPhonetic:
          data.kkPhonetic.present ? data.kkPhonetic.value : this.kkPhonetic,
      ttsText: data.ttsText.present ? data.ttsText.value : this.ttsText,
      gsatLevel: data.gsatLevel.present ? data.gsatLevel.value : this.gsatLevel,
      appendixCategory: data.appendixCategory.present
          ? data.appendixCategory.value
          : this.appendixCategory,
      variantsJson: data.variantsJson.present
          ? data.variantsJson.value
          : this.variantsJson,
      derivedFormsJson: data.derivedFormsJson.present
          ? data.derivedFormsJson.value
          : this.derivedFormsJson,
      inflectionsJson: data.inflectionsJson.present
          ? data.inflectionsJson.value
          : this.inflectionsJson,
      exampleEn: data.exampleEn.present ? data.exampleEn.value : this.exampleEn,
      exampleZh: data.exampleZh.present ? data.exampleZh.value : this.exampleZh,
      rootBreakdown: data.rootBreakdown.present
          ? data.rootBreakdown.value
          : this.rootBreakdown,
      synonymsJson: data.synonymsJson.present
          ? data.synonymsJson.value
          : this.synonymsJson,
      notes: data.notes.present ? data.notes.value : this.notes,
      audioUrl: data.audioUrl.present ? data.audioUrl.value : this.audioUrl,
      frequencyRank: data.frequencyRank.present
          ? data.frequencyRank.value
          : this.frequencyRank,
      source: data.source.present ? data.source.value : this.source,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Word(')
          ..write('id: $id, ')
          ..write('wordKey: $wordKey, ')
          ..write('rawHeadword: $rawHeadword, ')
          ..write('word: $word, ')
          ..write('wordLower: $wordLower, ')
          ..write('pos: $pos, ')
          ..write('zhMeaning: $zhMeaning, ')
          ..write('enDefinition: $enDefinition, ')
          ..write('ipa: $ipa, ')
          ..write('kkPhonetic: $kkPhonetic, ')
          ..write('ttsText: $ttsText, ')
          ..write('gsatLevel: $gsatLevel, ')
          ..write('appendixCategory: $appendixCategory, ')
          ..write('variantsJson: $variantsJson, ')
          ..write('derivedFormsJson: $derivedFormsJson, ')
          ..write('inflectionsJson: $inflectionsJson, ')
          ..write('exampleEn: $exampleEn, ')
          ..write('exampleZh: $exampleZh, ')
          ..write('rootBreakdown: $rootBreakdown, ')
          ..write('synonymsJson: $synonymsJson, ')
          ..write('notes: $notes, ')
          ..write('audioUrl: $audioUrl, ')
          ..write('frequencyRank: $frequencyRank, ')
          ..write('source: $source, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        wordKey,
        rawHeadword,
        word,
        wordLower,
        pos,
        zhMeaning,
        enDefinition,
        ipa,
        kkPhonetic,
        ttsText,
        gsatLevel,
        appendixCategory,
        variantsJson,
        derivedFormsJson,
        inflectionsJson,
        exampleEn,
        exampleZh,
        rootBreakdown,
        synonymsJson,
        notes,
        audioUrl,
        frequencyRank,
        source,
        isActive,
        createdAt,
        updatedAt
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Word &&
          other.id == this.id &&
          other.wordKey == this.wordKey &&
          other.rawHeadword == this.rawHeadword &&
          other.word == this.word &&
          other.wordLower == this.wordLower &&
          other.pos == this.pos &&
          other.zhMeaning == this.zhMeaning &&
          other.enDefinition == this.enDefinition &&
          other.ipa == this.ipa &&
          other.kkPhonetic == this.kkPhonetic &&
          other.ttsText == this.ttsText &&
          other.gsatLevel == this.gsatLevel &&
          other.appendixCategory == this.appendixCategory &&
          other.variantsJson == this.variantsJson &&
          other.derivedFormsJson == this.derivedFormsJson &&
          other.inflectionsJson == this.inflectionsJson &&
          other.exampleEn == this.exampleEn &&
          other.exampleZh == this.exampleZh &&
          other.rootBreakdown == this.rootBreakdown &&
          other.synonymsJson == this.synonymsJson &&
          other.notes == this.notes &&
          other.audioUrl == this.audioUrl &&
          other.frequencyRank == this.frequencyRank &&
          other.source == this.source &&
          other.isActive == this.isActive &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class WordsCompanion extends UpdateCompanion<Word> {
  final Value<int> id;
  final Value<String> wordKey;
  final Value<String> rawHeadword;
  final Value<String> word;
  final Value<String> wordLower;
  final Value<String> pos;
  final Value<String> zhMeaning;
  final Value<String?> enDefinition;
  final Value<String?> ipa;
  final Value<String?> kkPhonetic;
  final Value<String?> ttsText;
  final Value<int> gsatLevel;
  final Value<String?> appendixCategory;
  final Value<String> variantsJson;
  final Value<String> derivedFormsJson;
  final Value<String> inflectionsJson;
  final Value<String?> exampleEn;
  final Value<String?> exampleZh;
  final Value<String?> rootBreakdown;
  final Value<String> synonymsJson;
  final Value<String?> notes;
  final Value<String?> audioUrl;
  final Value<int> frequencyRank;
  final Value<String> source;
  final Value<int> isActive;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  const WordsCompanion({
    this.id = const Value.absent(),
    this.wordKey = const Value.absent(),
    this.rawHeadword = const Value.absent(),
    this.word = const Value.absent(),
    this.wordLower = const Value.absent(),
    this.pos = const Value.absent(),
    this.zhMeaning = const Value.absent(),
    this.enDefinition = const Value.absent(),
    this.ipa = const Value.absent(),
    this.kkPhonetic = const Value.absent(),
    this.ttsText = const Value.absent(),
    this.gsatLevel = const Value.absent(),
    this.appendixCategory = const Value.absent(),
    this.variantsJson = const Value.absent(),
    this.derivedFormsJson = const Value.absent(),
    this.inflectionsJson = const Value.absent(),
    this.exampleEn = const Value.absent(),
    this.exampleZh = const Value.absent(),
    this.rootBreakdown = const Value.absent(),
    this.synonymsJson = const Value.absent(),
    this.notes = const Value.absent(),
    this.audioUrl = const Value.absent(),
    this.frequencyRank = const Value.absent(),
    this.source = const Value.absent(),
    this.isActive = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  WordsCompanion.insert({
    this.id = const Value.absent(),
    required String wordKey,
    required String rawHeadword,
    required String word,
    required String wordLower,
    required String pos,
    required String zhMeaning,
    this.enDefinition = const Value.absent(),
    this.ipa = const Value.absent(),
    this.kkPhonetic = const Value.absent(),
    this.ttsText = const Value.absent(),
    this.gsatLevel = const Value.absent(),
    this.appendixCategory = const Value.absent(),
    this.variantsJson = const Value.absent(),
    this.derivedFormsJson = const Value.absent(),
    this.inflectionsJson = const Value.absent(),
    this.exampleEn = const Value.absent(),
    this.exampleZh = const Value.absent(),
    this.rootBreakdown = const Value.absent(),
    this.synonymsJson = const Value.absent(),
    this.notes = const Value.absent(),
    this.audioUrl = const Value.absent(),
    this.frequencyRank = const Value.absent(),
    this.source = const Value.absent(),
    this.isActive = const Value.absent(),
    required int createdAt,
    required int updatedAt,
  })  : wordKey = Value(wordKey),
        rawHeadword = Value(rawHeadword),
        word = Value(word),
        wordLower = Value(wordLower),
        pos = Value(pos),
        zhMeaning = Value(zhMeaning),
        createdAt = Value(createdAt),
        updatedAt = Value(updatedAt);
  static Insertable<Word> custom({
    Expression<int>? id,
    Expression<String>? wordKey,
    Expression<String>? rawHeadword,
    Expression<String>? word,
    Expression<String>? wordLower,
    Expression<String>? pos,
    Expression<String>? zhMeaning,
    Expression<String>? enDefinition,
    Expression<String>? ipa,
    Expression<String>? kkPhonetic,
    Expression<String>? ttsText,
    Expression<int>? gsatLevel,
    Expression<String>? appendixCategory,
    Expression<String>? variantsJson,
    Expression<String>? derivedFormsJson,
    Expression<String>? inflectionsJson,
    Expression<String>? exampleEn,
    Expression<String>? exampleZh,
    Expression<String>? rootBreakdown,
    Expression<String>? synonymsJson,
    Expression<String>? notes,
    Expression<String>? audioUrl,
    Expression<int>? frequencyRank,
    Expression<String>? source,
    Expression<int>? isActive,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordKey != null) 'word_key': wordKey,
      if (rawHeadword != null) 'raw_headword': rawHeadword,
      if (word != null) 'word': word,
      if (wordLower != null) 'word_lower': wordLower,
      if (pos != null) 'pos': pos,
      if (zhMeaning != null) 'zh_meaning': zhMeaning,
      if (enDefinition != null) 'en_definition': enDefinition,
      if (ipa != null) 'ipa': ipa,
      if (kkPhonetic != null) 'kk_phonetic': kkPhonetic,
      if (ttsText != null) 'tts_text': ttsText,
      if (gsatLevel != null) 'gsat_level': gsatLevel,
      if (appendixCategory != null) 'appendix_category': appendixCategory,
      if (variantsJson != null) 'variants_json': variantsJson,
      if (derivedFormsJson != null) 'derived_forms_json': derivedFormsJson,
      if (inflectionsJson != null) 'inflections_json': inflectionsJson,
      if (exampleEn != null) 'example_en': exampleEn,
      if (exampleZh != null) 'example_zh': exampleZh,
      if (rootBreakdown != null) 'root_breakdown': rootBreakdown,
      if (synonymsJson != null) 'synonyms_json': synonymsJson,
      if (notes != null) 'notes': notes,
      if (audioUrl != null) 'audio_url': audioUrl,
      if (frequencyRank != null) 'frequency_rank': frequencyRank,
      if (source != null) 'source': source,
      if (isActive != null) 'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  WordsCompanion copyWith(
      {Value<int>? id,
      Value<String>? wordKey,
      Value<String>? rawHeadword,
      Value<String>? word,
      Value<String>? wordLower,
      Value<String>? pos,
      Value<String>? zhMeaning,
      Value<String?>? enDefinition,
      Value<String?>? ipa,
      Value<String?>? kkPhonetic,
      Value<String?>? ttsText,
      Value<int>? gsatLevel,
      Value<String?>? appendixCategory,
      Value<String>? variantsJson,
      Value<String>? derivedFormsJson,
      Value<String>? inflectionsJson,
      Value<String?>? exampleEn,
      Value<String?>? exampleZh,
      Value<String?>? rootBreakdown,
      Value<String>? synonymsJson,
      Value<String?>? notes,
      Value<String?>? audioUrl,
      Value<int>? frequencyRank,
      Value<String>? source,
      Value<int>? isActive,
      Value<int>? createdAt,
      Value<int>? updatedAt}) {
    return WordsCompanion(
      id: id ?? this.id,
      wordKey: wordKey ?? this.wordKey,
      rawHeadword: rawHeadword ?? this.rawHeadword,
      word: word ?? this.word,
      wordLower: wordLower ?? this.wordLower,
      pos: pos ?? this.pos,
      zhMeaning: zhMeaning ?? this.zhMeaning,
      enDefinition: enDefinition ?? this.enDefinition,
      ipa: ipa ?? this.ipa,
      kkPhonetic: kkPhonetic ?? this.kkPhonetic,
      ttsText: ttsText ?? this.ttsText,
      gsatLevel: gsatLevel ?? this.gsatLevel,
      appendixCategory: appendixCategory ?? this.appendixCategory,
      variantsJson: variantsJson ?? this.variantsJson,
      derivedFormsJson: derivedFormsJson ?? this.derivedFormsJson,
      inflectionsJson: inflectionsJson ?? this.inflectionsJson,
      exampleEn: exampleEn ?? this.exampleEn,
      exampleZh: exampleZh ?? this.exampleZh,
      rootBreakdown: rootBreakdown ?? this.rootBreakdown,
      synonymsJson: synonymsJson ?? this.synonymsJson,
      notes: notes ?? this.notes,
      audioUrl: audioUrl ?? this.audioUrl,
      frequencyRank: frequencyRank ?? this.frequencyRank,
      source: source ?? this.source,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (wordKey.present) {
      map['word_key'] = Variable<String>(wordKey.value);
    }
    if (rawHeadword.present) {
      map['raw_headword'] = Variable<String>(rawHeadword.value);
    }
    if (word.present) {
      map['word'] = Variable<String>(word.value);
    }
    if (wordLower.present) {
      map['word_lower'] = Variable<String>(wordLower.value);
    }
    if (pos.present) {
      map['pos'] = Variable<String>(pos.value);
    }
    if (zhMeaning.present) {
      map['zh_meaning'] = Variable<String>(zhMeaning.value);
    }
    if (enDefinition.present) {
      map['en_definition'] = Variable<String>(enDefinition.value);
    }
    if (ipa.present) {
      map['ipa'] = Variable<String>(ipa.value);
    }
    if (kkPhonetic.present) {
      map['kk_phonetic'] = Variable<String>(kkPhonetic.value);
    }
    if (ttsText.present) {
      map['tts_text'] = Variable<String>(ttsText.value);
    }
    if (gsatLevel.present) {
      map['gsat_level'] = Variable<int>(gsatLevel.value);
    }
    if (appendixCategory.present) {
      map['appendix_category'] = Variable<String>(appendixCategory.value);
    }
    if (variantsJson.present) {
      map['variants_json'] = Variable<String>(variantsJson.value);
    }
    if (derivedFormsJson.present) {
      map['derived_forms_json'] = Variable<String>(derivedFormsJson.value);
    }
    if (inflectionsJson.present) {
      map['inflections_json'] = Variable<String>(inflectionsJson.value);
    }
    if (exampleEn.present) {
      map['example_en'] = Variable<String>(exampleEn.value);
    }
    if (exampleZh.present) {
      map['example_zh'] = Variable<String>(exampleZh.value);
    }
    if (rootBreakdown.present) {
      map['root_breakdown'] = Variable<String>(rootBreakdown.value);
    }
    if (synonymsJson.present) {
      map['synonyms_json'] = Variable<String>(synonymsJson.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (audioUrl.present) {
      map['audio_url'] = Variable<String>(audioUrl.value);
    }
    if (frequencyRank.present) {
      map['frequency_rank'] = Variable<int>(frequencyRank.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<int>(isActive.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordsCompanion(')
          ..write('id: $id, ')
          ..write('wordKey: $wordKey, ')
          ..write('rawHeadword: $rawHeadword, ')
          ..write('word: $word, ')
          ..write('wordLower: $wordLower, ')
          ..write('pos: $pos, ')
          ..write('zhMeaning: $zhMeaning, ')
          ..write('enDefinition: $enDefinition, ')
          ..write('ipa: $ipa, ')
          ..write('kkPhonetic: $kkPhonetic, ')
          ..write('ttsText: $ttsText, ')
          ..write('gsatLevel: $gsatLevel, ')
          ..write('appendixCategory: $appendixCategory, ')
          ..write('variantsJson: $variantsJson, ')
          ..write('derivedFormsJson: $derivedFormsJson, ')
          ..write('inflectionsJson: $inflectionsJson, ')
          ..write('exampleEn: $exampleEn, ')
          ..write('exampleZh: $exampleZh, ')
          ..write('rootBreakdown: $rootBreakdown, ')
          ..write('synonymsJson: $synonymsJson, ')
          ..write('notes: $notes, ')
          ..write('audioUrl: $audioUrl, ')
          ..write('frequencyRank: $frequencyRank, ')
          ..write('source: $source, ')
          ..write('isActive: $isActive, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $MorphemesTable extends Morphemes
    with TableInfo<$MorphemesTable, Morpheme> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MorphemesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _morphemeKeyMeta =
      const VerificationMeta('morphemeKey');
  @override
  late final GeneratedColumn<String> morphemeKey = GeneratedColumn<String>(
      'morpheme_key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _canonicalFormMeta =
      const VerificationMeta('canonicalForm');
  @override
  late final GeneratedColumn<String> canonicalForm = GeneratedColumn<String>(
      'canonical_form', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _variantsJsonMeta =
      const VerificationMeta('variantsJson');
  @override
  late final GeneratedColumn<String> variantsJson = GeneratedColumn<String>(
      'variants_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _meaningZhMeta =
      const VerificationMeta('meaningZh');
  @override
  late final GeneratedColumn<String> meaningZh = GeneratedColumn<String>(
      'meaning_zh', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _meaningEnMeta =
      const VerificationMeta('meaningEn');
  @override
  late final GeneratedColumn<String> meaningEn = GeneratedColumn<String>(
      'meaning_en', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
      'origin', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _memoryTipMeta =
      const VerificationMeta('memoryTip');
  @override
  late final GeneratedColumn<String> memoryTip = GeneratedColumn<String>(
      'memory_tip', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _wordCountMeta =
      const VerificationMeta('wordCount');
  @override
  late final GeneratedColumn<int> wordCount = GeneratedColumn<int>(
      'word_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        morphemeKey,
        type,
        canonicalForm,
        variantsJson,
        meaningZh,
        meaningEn,
        origin,
        memoryTip,
        wordCount
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'morphemes';
  @override
  VerificationContext validateIntegrity(Insertable<Morpheme> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('morpheme_key')) {
      context.handle(
          _morphemeKeyMeta,
          morphemeKey.isAcceptableOrUnknown(
              data['morpheme_key']!, _morphemeKeyMeta));
    } else if (isInserting) {
      context.missing(_morphemeKeyMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('canonical_form')) {
      context.handle(
          _canonicalFormMeta,
          canonicalForm.isAcceptableOrUnknown(
              data['canonical_form']!, _canonicalFormMeta));
    } else if (isInserting) {
      context.missing(_canonicalFormMeta);
    }
    if (data.containsKey('variants_json')) {
      context.handle(
          _variantsJsonMeta,
          variantsJson.isAcceptableOrUnknown(
              data['variants_json']!, _variantsJsonMeta));
    }
    if (data.containsKey('meaning_zh')) {
      context.handle(_meaningZhMeta,
          meaningZh.isAcceptableOrUnknown(data['meaning_zh']!, _meaningZhMeta));
    } else if (isInserting) {
      context.missing(_meaningZhMeta);
    }
    if (data.containsKey('meaning_en')) {
      context.handle(_meaningEnMeta,
          meaningEn.isAcceptableOrUnknown(data['meaning_en']!, _meaningEnMeta));
    }
    if (data.containsKey('origin')) {
      context.handle(_originMeta,
          origin.isAcceptableOrUnknown(data['origin']!, _originMeta));
    }
    if (data.containsKey('memory_tip')) {
      context.handle(_memoryTipMeta,
          memoryTip.isAcceptableOrUnknown(data['memory_tip']!, _memoryTipMeta));
    }
    if (data.containsKey('word_count')) {
      context.handle(_wordCountMeta,
          wordCount.isAcceptableOrUnknown(data['word_count']!, _wordCountMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Morpheme map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Morpheme(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      morphemeKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}morpheme_key'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      canonicalForm: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}canonical_form'])!,
      variantsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}variants_json'])!,
      meaningZh: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}meaning_zh'])!,
      meaningEn: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}meaning_en']),
      origin: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}origin']),
      memoryTip: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}memory_tip']),
      wordCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}word_count'])!,
    );
  }

  @override
  $MorphemesTable createAlias(String alias) {
    return $MorphemesTable(attachedDatabase, alias);
  }
}

class Morpheme extends DataClass implements Insertable<Morpheme> {
  final int id;
  final String morphemeKey;
  final String type;
  final String canonicalForm;
  final String variantsJson;
  final String meaningZh;
  final String? meaningEn;
  final String? origin;
  final String? memoryTip;
  final int wordCount;
  const Morpheme(
      {required this.id,
      required this.morphemeKey,
      required this.type,
      required this.canonicalForm,
      required this.variantsJson,
      required this.meaningZh,
      this.meaningEn,
      this.origin,
      this.memoryTip,
      required this.wordCount});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['morpheme_key'] = Variable<String>(morphemeKey);
    map['type'] = Variable<String>(type);
    map['canonical_form'] = Variable<String>(canonicalForm);
    map['variants_json'] = Variable<String>(variantsJson);
    map['meaning_zh'] = Variable<String>(meaningZh);
    if (!nullToAbsent || meaningEn != null) {
      map['meaning_en'] = Variable<String>(meaningEn);
    }
    if (!nullToAbsent || origin != null) {
      map['origin'] = Variable<String>(origin);
    }
    if (!nullToAbsent || memoryTip != null) {
      map['memory_tip'] = Variable<String>(memoryTip);
    }
    map['word_count'] = Variable<int>(wordCount);
    return map;
  }

  MorphemesCompanion toCompanion(bool nullToAbsent) {
    return MorphemesCompanion(
      id: Value(id),
      morphemeKey: Value(morphemeKey),
      type: Value(type),
      canonicalForm: Value(canonicalForm),
      variantsJson: Value(variantsJson),
      meaningZh: Value(meaningZh),
      meaningEn: meaningEn == null && nullToAbsent
          ? const Value.absent()
          : Value(meaningEn),
      origin:
          origin == null && nullToAbsent ? const Value.absent() : Value(origin),
      memoryTip: memoryTip == null && nullToAbsent
          ? const Value.absent()
          : Value(memoryTip),
      wordCount: Value(wordCount),
    );
  }

  factory Morpheme.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Morpheme(
      id: serializer.fromJson<int>(json['id']),
      morphemeKey: serializer.fromJson<String>(json['morphemeKey']),
      type: serializer.fromJson<String>(json['type']),
      canonicalForm: serializer.fromJson<String>(json['canonicalForm']),
      variantsJson: serializer.fromJson<String>(json['variantsJson']),
      meaningZh: serializer.fromJson<String>(json['meaningZh']),
      meaningEn: serializer.fromJson<String?>(json['meaningEn']),
      origin: serializer.fromJson<String?>(json['origin']),
      memoryTip: serializer.fromJson<String?>(json['memoryTip']),
      wordCount: serializer.fromJson<int>(json['wordCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'morphemeKey': serializer.toJson<String>(morphemeKey),
      'type': serializer.toJson<String>(type),
      'canonicalForm': serializer.toJson<String>(canonicalForm),
      'variantsJson': serializer.toJson<String>(variantsJson),
      'meaningZh': serializer.toJson<String>(meaningZh),
      'meaningEn': serializer.toJson<String?>(meaningEn),
      'origin': serializer.toJson<String?>(origin),
      'memoryTip': serializer.toJson<String?>(memoryTip),
      'wordCount': serializer.toJson<int>(wordCount),
    };
  }

  Morpheme copyWith(
          {int? id,
          String? morphemeKey,
          String? type,
          String? canonicalForm,
          String? variantsJson,
          String? meaningZh,
          Value<String?> meaningEn = const Value.absent(),
          Value<String?> origin = const Value.absent(),
          Value<String?> memoryTip = const Value.absent(),
          int? wordCount}) =>
      Morpheme(
        id: id ?? this.id,
        morphemeKey: morphemeKey ?? this.morphemeKey,
        type: type ?? this.type,
        canonicalForm: canonicalForm ?? this.canonicalForm,
        variantsJson: variantsJson ?? this.variantsJson,
        meaningZh: meaningZh ?? this.meaningZh,
        meaningEn: meaningEn.present ? meaningEn.value : this.meaningEn,
        origin: origin.present ? origin.value : this.origin,
        memoryTip: memoryTip.present ? memoryTip.value : this.memoryTip,
        wordCount: wordCount ?? this.wordCount,
      );
  Morpheme copyWithCompanion(MorphemesCompanion data) {
    return Morpheme(
      id: data.id.present ? data.id.value : this.id,
      morphemeKey:
          data.morphemeKey.present ? data.morphemeKey.value : this.morphemeKey,
      type: data.type.present ? data.type.value : this.type,
      canonicalForm: data.canonicalForm.present
          ? data.canonicalForm.value
          : this.canonicalForm,
      variantsJson: data.variantsJson.present
          ? data.variantsJson.value
          : this.variantsJson,
      meaningZh: data.meaningZh.present ? data.meaningZh.value : this.meaningZh,
      meaningEn: data.meaningEn.present ? data.meaningEn.value : this.meaningEn,
      origin: data.origin.present ? data.origin.value : this.origin,
      memoryTip: data.memoryTip.present ? data.memoryTip.value : this.memoryTip,
      wordCount: data.wordCount.present ? data.wordCount.value : this.wordCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Morpheme(')
          ..write('id: $id, ')
          ..write('morphemeKey: $morphemeKey, ')
          ..write('type: $type, ')
          ..write('canonicalForm: $canonicalForm, ')
          ..write('variantsJson: $variantsJson, ')
          ..write('meaningZh: $meaningZh, ')
          ..write('meaningEn: $meaningEn, ')
          ..write('origin: $origin, ')
          ..write('memoryTip: $memoryTip, ')
          ..write('wordCount: $wordCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, morphemeKey, type, canonicalForm,
      variantsJson, meaningZh, meaningEn, origin, memoryTip, wordCount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Morpheme &&
          other.id == this.id &&
          other.morphemeKey == this.morphemeKey &&
          other.type == this.type &&
          other.canonicalForm == this.canonicalForm &&
          other.variantsJson == this.variantsJson &&
          other.meaningZh == this.meaningZh &&
          other.meaningEn == this.meaningEn &&
          other.origin == this.origin &&
          other.memoryTip == this.memoryTip &&
          other.wordCount == this.wordCount);
}

class MorphemesCompanion extends UpdateCompanion<Morpheme> {
  final Value<int> id;
  final Value<String> morphemeKey;
  final Value<String> type;
  final Value<String> canonicalForm;
  final Value<String> variantsJson;
  final Value<String> meaningZh;
  final Value<String?> meaningEn;
  final Value<String?> origin;
  final Value<String?> memoryTip;
  final Value<int> wordCount;
  const MorphemesCompanion({
    this.id = const Value.absent(),
    this.morphemeKey = const Value.absent(),
    this.type = const Value.absent(),
    this.canonicalForm = const Value.absent(),
    this.variantsJson = const Value.absent(),
    this.meaningZh = const Value.absent(),
    this.meaningEn = const Value.absent(),
    this.origin = const Value.absent(),
    this.memoryTip = const Value.absent(),
    this.wordCount = const Value.absent(),
  });
  MorphemesCompanion.insert({
    this.id = const Value.absent(),
    required String morphemeKey,
    required String type,
    required String canonicalForm,
    this.variantsJson = const Value.absent(),
    required String meaningZh,
    this.meaningEn = const Value.absent(),
    this.origin = const Value.absent(),
    this.memoryTip = const Value.absent(),
    this.wordCount = const Value.absent(),
  })  : morphemeKey = Value(morphemeKey),
        type = Value(type),
        canonicalForm = Value(canonicalForm),
        meaningZh = Value(meaningZh);
  static Insertable<Morpheme> custom({
    Expression<int>? id,
    Expression<String>? morphemeKey,
    Expression<String>? type,
    Expression<String>? canonicalForm,
    Expression<String>? variantsJson,
    Expression<String>? meaningZh,
    Expression<String>? meaningEn,
    Expression<String>? origin,
    Expression<String>? memoryTip,
    Expression<int>? wordCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (morphemeKey != null) 'morpheme_key': morphemeKey,
      if (type != null) 'type': type,
      if (canonicalForm != null) 'canonical_form': canonicalForm,
      if (variantsJson != null) 'variants_json': variantsJson,
      if (meaningZh != null) 'meaning_zh': meaningZh,
      if (meaningEn != null) 'meaning_en': meaningEn,
      if (origin != null) 'origin': origin,
      if (memoryTip != null) 'memory_tip': memoryTip,
      if (wordCount != null) 'word_count': wordCount,
    });
  }

  MorphemesCompanion copyWith(
      {Value<int>? id,
      Value<String>? morphemeKey,
      Value<String>? type,
      Value<String>? canonicalForm,
      Value<String>? variantsJson,
      Value<String>? meaningZh,
      Value<String?>? meaningEn,
      Value<String?>? origin,
      Value<String?>? memoryTip,
      Value<int>? wordCount}) {
    return MorphemesCompanion(
      id: id ?? this.id,
      morphemeKey: morphemeKey ?? this.morphemeKey,
      type: type ?? this.type,
      canonicalForm: canonicalForm ?? this.canonicalForm,
      variantsJson: variantsJson ?? this.variantsJson,
      meaningZh: meaningZh ?? this.meaningZh,
      meaningEn: meaningEn ?? this.meaningEn,
      origin: origin ?? this.origin,
      memoryTip: memoryTip ?? this.memoryTip,
      wordCount: wordCount ?? this.wordCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (morphemeKey.present) {
      map['morpheme_key'] = Variable<String>(morphemeKey.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (canonicalForm.present) {
      map['canonical_form'] = Variable<String>(canonicalForm.value);
    }
    if (variantsJson.present) {
      map['variants_json'] = Variable<String>(variantsJson.value);
    }
    if (meaningZh.present) {
      map['meaning_zh'] = Variable<String>(meaningZh.value);
    }
    if (meaningEn.present) {
      map['meaning_en'] = Variable<String>(meaningEn.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (memoryTip.present) {
      map['memory_tip'] = Variable<String>(memoryTip.value);
    }
    if (wordCount.present) {
      map['word_count'] = Variable<int>(wordCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MorphemesCompanion(')
          ..write('id: $id, ')
          ..write('morphemeKey: $morphemeKey, ')
          ..write('type: $type, ')
          ..write('canonicalForm: $canonicalForm, ')
          ..write('variantsJson: $variantsJson, ')
          ..write('meaningZh: $meaningZh, ')
          ..write('meaningEn: $meaningEn, ')
          ..write('origin: $origin, ')
          ..write('memoryTip: $memoryTip, ')
          ..write('wordCount: $wordCount')
          ..write(')'))
        .toString();
  }
}

class $WordMorphemesTable extends WordMorphemes
    with TableInfo<$WordMorphemesTable, WordMorpheme> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordMorphemesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _wordIdMeta = const VerificationMeta('wordId');
  @override
  late final GeneratedColumn<int> wordId = GeneratedColumn<int>(
      'word_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES words (id) ON DELETE CASCADE'));
  static const VerificationMeta _morphemeIdMeta =
      const VerificationMeta('morphemeId');
  @override
  late final GeneratedColumn<int> morphemeId = GeneratedColumn<int>(
      'morpheme_id', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES morphemes (id) ON DELETE CASCADE'));
  static const VerificationMeta _orderIndexMeta =
      const VerificationMeta('orderIndex');
  @override
  late final GeneratedColumn<int> orderIndex = GeneratedColumn<int>(
      'order_index', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _matchedSurfaceMeta =
      const VerificationMeta('matchedSurface');
  @override
  late final GeneratedColumn<String> matchedSurface = GeneratedColumn<String>(
      'matched_surface', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _spanStartMeta =
      const VerificationMeta('spanStart');
  @override
  late final GeneratedColumn<int> spanStart = GeneratedColumn<int>(
      'span_start', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _spanEndMeta =
      const VerificationMeta('spanEnd');
  @override
  late final GeneratedColumn<int> spanEnd = GeneratedColumn<int>(
      'span_end', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns =>
      [wordId, morphemeId, orderIndex, matchedSurface, spanStart, spanEnd];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'word_morphemes';
  @override
  VerificationContext validateIntegrity(Insertable<WordMorpheme> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('word_id')) {
      context.handle(_wordIdMeta,
          wordId.isAcceptableOrUnknown(data['word_id']!, _wordIdMeta));
    } else if (isInserting) {
      context.missing(_wordIdMeta);
    }
    if (data.containsKey('morpheme_id')) {
      context.handle(
          _morphemeIdMeta,
          morphemeId.isAcceptableOrUnknown(
              data['morpheme_id']!, _morphemeIdMeta));
    } else if (isInserting) {
      context.missing(_morphemeIdMeta);
    }
    if (data.containsKey('order_index')) {
      context.handle(
          _orderIndexMeta,
          orderIndex.isAcceptableOrUnknown(
              data['order_index']!, _orderIndexMeta));
    } else if (isInserting) {
      context.missing(_orderIndexMeta);
    }
    if (data.containsKey('matched_surface')) {
      context.handle(
          _matchedSurfaceMeta,
          matchedSurface.isAcceptableOrUnknown(
              data['matched_surface']!, _matchedSurfaceMeta));
    } else if (isInserting) {
      context.missing(_matchedSurfaceMeta);
    }
    if (data.containsKey('span_start')) {
      context.handle(_spanStartMeta,
          spanStart.isAcceptableOrUnknown(data['span_start']!, _spanStartMeta));
    }
    if (data.containsKey('span_end')) {
      context.handle(_spanEndMeta,
          spanEnd.isAcceptableOrUnknown(data['span_end']!, _spanEndMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {wordId, morphemeId, orderIndex};
  @override
  WordMorpheme map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordMorpheme(
      wordId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}word_id'])!,
      morphemeId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}morpheme_id'])!,
      orderIndex: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}order_index'])!,
      matchedSurface: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}matched_surface'])!,
      spanStart: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}span_start']),
      spanEnd: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}span_end']),
    );
  }

  @override
  $WordMorphemesTable createAlias(String alias) {
    return $WordMorphemesTable(attachedDatabase, alias);
  }
}

class WordMorpheme extends DataClass implements Insertable<WordMorpheme> {
  final int wordId;
  final int morphemeId;
  final int orderIndex;
  final String matchedSurface;
  final int? spanStart;
  final int? spanEnd;
  const WordMorpheme(
      {required this.wordId,
      required this.morphemeId,
      required this.orderIndex,
      required this.matchedSurface,
      this.spanStart,
      this.spanEnd});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['word_id'] = Variable<int>(wordId);
    map['morpheme_id'] = Variable<int>(morphemeId);
    map['order_index'] = Variable<int>(orderIndex);
    map['matched_surface'] = Variable<String>(matchedSurface);
    if (!nullToAbsent || spanStart != null) {
      map['span_start'] = Variable<int>(spanStart);
    }
    if (!nullToAbsent || spanEnd != null) {
      map['span_end'] = Variable<int>(spanEnd);
    }
    return map;
  }

  WordMorphemesCompanion toCompanion(bool nullToAbsent) {
    return WordMorphemesCompanion(
      wordId: Value(wordId),
      morphemeId: Value(morphemeId),
      orderIndex: Value(orderIndex),
      matchedSurface: Value(matchedSurface),
      spanStart: spanStart == null && nullToAbsent
          ? const Value.absent()
          : Value(spanStart),
      spanEnd: spanEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(spanEnd),
    );
  }

  factory WordMorpheme.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordMorpheme(
      wordId: serializer.fromJson<int>(json['wordId']),
      morphemeId: serializer.fromJson<int>(json['morphemeId']),
      orderIndex: serializer.fromJson<int>(json['orderIndex']),
      matchedSurface: serializer.fromJson<String>(json['matchedSurface']),
      spanStart: serializer.fromJson<int?>(json['spanStart']),
      spanEnd: serializer.fromJson<int?>(json['spanEnd']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'wordId': serializer.toJson<int>(wordId),
      'morphemeId': serializer.toJson<int>(morphemeId),
      'orderIndex': serializer.toJson<int>(orderIndex),
      'matchedSurface': serializer.toJson<String>(matchedSurface),
      'spanStart': serializer.toJson<int?>(spanStart),
      'spanEnd': serializer.toJson<int?>(spanEnd),
    };
  }

  WordMorpheme copyWith(
          {int? wordId,
          int? morphemeId,
          int? orderIndex,
          String? matchedSurface,
          Value<int?> spanStart = const Value.absent(),
          Value<int?> spanEnd = const Value.absent()}) =>
      WordMorpheme(
        wordId: wordId ?? this.wordId,
        morphemeId: morphemeId ?? this.morphemeId,
        orderIndex: orderIndex ?? this.orderIndex,
        matchedSurface: matchedSurface ?? this.matchedSurface,
        spanStart: spanStart.present ? spanStart.value : this.spanStart,
        spanEnd: spanEnd.present ? spanEnd.value : this.spanEnd,
      );
  WordMorpheme copyWithCompanion(WordMorphemesCompanion data) {
    return WordMorpheme(
      wordId: data.wordId.present ? data.wordId.value : this.wordId,
      morphemeId:
          data.morphemeId.present ? data.morphemeId.value : this.morphemeId,
      orderIndex:
          data.orderIndex.present ? data.orderIndex.value : this.orderIndex,
      matchedSurface: data.matchedSurface.present
          ? data.matchedSurface.value
          : this.matchedSurface,
      spanStart: data.spanStart.present ? data.spanStart.value : this.spanStart,
      spanEnd: data.spanEnd.present ? data.spanEnd.value : this.spanEnd,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordMorpheme(')
          ..write('wordId: $wordId, ')
          ..write('morphemeId: $morphemeId, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('matchedSurface: $matchedSurface, ')
          ..write('spanStart: $spanStart, ')
          ..write('spanEnd: $spanEnd')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      wordId, morphemeId, orderIndex, matchedSurface, spanStart, spanEnd);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordMorpheme &&
          other.wordId == this.wordId &&
          other.morphemeId == this.morphemeId &&
          other.orderIndex == this.orderIndex &&
          other.matchedSurface == this.matchedSurface &&
          other.spanStart == this.spanStart &&
          other.spanEnd == this.spanEnd);
}

class WordMorphemesCompanion extends UpdateCompanion<WordMorpheme> {
  final Value<int> wordId;
  final Value<int> morphemeId;
  final Value<int> orderIndex;
  final Value<String> matchedSurface;
  final Value<int?> spanStart;
  final Value<int?> spanEnd;
  final Value<int> rowid;
  const WordMorphemesCompanion({
    this.wordId = const Value.absent(),
    this.morphemeId = const Value.absent(),
    this.orderIndex = const Value.absent(),
    this.matchedSurface = const Value.absent(),
    this.spanStart = const Value.absent(),
    this.spanEnd = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WordMorphemesCompanion.insert({
    required int wordId,
    required int morphemeId,
    required int orderIndex,
    required String matchedSurface,
    this.spanStart = const Value.absent(),
    this.spanEnd = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : wordId = Value(wordId),
        morphemeId = Value(morphemeId),
        orderIndex = Value(orderIndex),
        matchedSurface = Value(matchedSurface);
  static Insertable<WordMorpheme> custom({
    Expression<int>? wordId,
    Expression<int>? morphemeId,
    Expression<int>? orderIndex,
    Expression<String>? matchedSurface,
    Expression<int>? spanStart,
    Expression<int>? spanEnd,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (wordId != null) 'word_id': wordId,
      if (morphemeId != null) 'morpheme_id': morphemeId,
      if (orderIndex != null) 'order_index': orderIndex,
      if (matchedSurface != null) 'matched_surface': matchedSurface,
      if (spanStart != null) 'span_start': spanStart,
      if (spanEnd != null) 'span_end': spanEnd,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WordMorphemesCompanion copyWith(
      {Value<int>? wordId,
      Value<int>? morphemeId,
      Value<int>? orderIndex,
      Value<String>? matchedSurface,
      Value<int?>? spanStart,
      Value<int?>? spanEnd,
      Value<int>? rowid}) {
    return WordMorphemesCompanion(
      wordId: wordId ?? this.wordId,
      morphemeId: morphemeId ?? this.morphemeId,
      orderIndex: orderIndex ?? this.orderIndex,
      matchedSurface: matchedSurface ?? this.matchedSurface,
      spanStart: spanStart ?? this.spanStart,
      spanEnd: spanEnd ?? this.spanEnd,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (wordId.present) {
      map['word_id'] = Variable<int>(wordId.value);
    }
    if (morphemeId.present) {
      map['morpheme_id'] = Variable<int>(morphemeId.value);
    }
    if (orderIndex.present) {
      map['order_index'] = Variable<int>(orderIndex.value);
    }
    if (matchedSurface.present) {
      map['matched_surface'] = Variable<String>(matchedSurface.value);
    }
    if (spanStart.present) {
      map['span_start'] = Variable<int>(spanStart.value);
    }
    if (spanEnd.present) {
      map['span_end'] = Variable<int>(spanEnd.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordMorphemesCompanion(')
          ..write('wordId: $wordId, ')
          ..write('morphemeId: $morphemeId, ')
          ..write('orderIndex: $orderIndex, ')
          ..write('matchedSurface: $matchedSurface, ')
          ..write('spanStart: $spanStart, ')
          ..write('spanEnd: $spanEnd, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserWordProgressTable extends UserWordProgress
    with TableInfo<$UserWordProgressTable, UserWordProgressData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserWordProgressTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _wordKeyMeta =
      const VerificationMeta('wordKey');
  @override
  late final GeneratedColumn<String> wordKey = GeneratedColumn<String>(
      'word_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('new'));
  static const VerificationMeta _isStarredMeta =
      const VerificationMeta('isStarred');
  @override
  late final GeneratedColumn<int> isStarred = GeneratedColumn<int>(
      'is_starred', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _knownCountMeta =
      const VerificationMeta('knownCount');
  @override
  late final GeneratedColumn<int> knownCount = GeneratedColumn<int>(
      'known_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _unknownCountMeta =
      const VerificationMeta('unknownCount');
  @override
  late final GeneratedColumn<int> unknownCount = GeneratedColumn<int>(
      'unknown_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _consecutiveKnownMeta =
      const VerificationMeta('consecutiveKnown');
  @override
  late final GeneratedColumn<int> consecutiveKnown = GeneratedColumn<int>(
      'consecutive_known', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _fsrsStateMeta =
      const VerificationMeta('fsrsState');
  @override
  late final GeneratedColumn<int> fsrsState = GeneratedColumn<int>(
      'fsrs_state', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _fsrsStepMeta =
      const VerificationMeta('fsrsStep');
  @override
  late final GeneratedColumn<int> fsrsStep = GeneratedColumn<int>(
      'fsrs_step', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _stabilityMeta =
      const VerificationMeta('stability');
  @override
  late final GeneratedColumn<double> stability = GeneratedColumn<double>(
      'stability', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _difficultyMeta =
      const VerificationMeta('difficulty');
  @override
  late final GeneratedColumn<double> difficulty = GeneratedColumn<double>(
      'difficulty', aliasedName, true,
      type: DriftSqlType.double, requiredDuringInsert: false);
  static const VerificationMeta _elapsedDaysMeta =
      const VerificationMeta('elapsedDays');
  @override
  late final GeneratedColumn<int> elapsedDays = GeneratedColumn<int>(
      'elapsed_days', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _scheduledDaysMeta =
      const VerificationMeta('scheduledDays');
  @override
  late final GeneratedColumn<int> scheduledDays = GeneratedColumn<int>(
      'scheduled_days', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
      'reps', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lapsesMeta = const VerificationMeta('lapses');
  @override
  late final GeneratedColumn<int> lapses = GeneratedColumn<int>(
      'lapses', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<int> dueAt = GeneratedColumn<int>(
      'due_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _lastReviewedAtMeta =
      const VerificationMeta('lastReviewedAt');
  @override
  late final GeneratedColumn<int> lastReviewedAt = GeneratedColumn<int>(
      'last_reviewed_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _learnedAtMeta =
      const VerificationMeta('learnedAt');
  @override
  late final GeneratedColumn<int> learnedAt = GeneratedColumn<int>(
      'learned_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _starredAtMeta =
      const VerificationMeta('starredAt');
  @override
  late final GeneratedColumn<int> starredAt = GeneratedColumn<int>(
      'starred_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        wordKey,
        status,
        isStarred,
        knownCount,
        unknownCount,
        consecutiveKnown,
        fsrsState,
        fsrsStep,
        stability,
        difficulty,
        elapsedDays,
        scheduledDays,
        reps,
        lapses,
        dueAt,
        lastReviewedAt,
        learnedAt,
        starredAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_word_progress';
  @override
  VerificationContext validateIntegrity(
      Insertable<UserWordProgressData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('word_key')) {
      context.handle(_wordKeyMeta,
          wordKey.isAcceptableOrUnknown(data['word_key']!, _wordKeyMeta));
    } else if (isInserting) {
      context.missing(_wordKeyMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('is_starred')) {
      context.handle(_isStarredMeta,
          isStarred.isAcceptableOrUnknown(data['is_starred']!, _isStarredMeta));
    }
    if (data.containsKey('known_count')) {
      context.handle(
          _knownCountMeta,
          knownCount.isAcceptableOrUnknown(
              data['known_count']!, _knownCountMeta));
    }
    if (data.containsKey('unknown_count')) {
      context.handle(
          _unknownCountMeta,
          unknownCount.isAcceptableOrUnknown(
              data['unknown_count']!, _unknownCountMeta));
    }
    if (data.containsKey('consecutive_known')) {
      context.handle(
          _consecutiveKnownMeta,
          consecutiveKnown.isAcceptableOrUnknown(
              data['consecutive_known']!, _consecutiveKnownMeta));
    }
    if (data.containsKey('fsrs_state')) {
      context.handle(_fsrsStateMeta,
          fsrsState.isAcceptableOrUnknown(data['fsrs_state']!, _fsrsStateMeta));
    }
    if (data.containsKey('fsrs_step')) {
      context.handle(_fsrsStepMeta,
          fsrsStep.isAcceptableOrUnknown(data['fsrs_step']!, _fsrsStepMeta));
    }
    if (data.containsKey('stability')) {
      context.handle(_stabilityMeta,
          stability.isAcceptableOrUnknown(data['stability']!, _stabilityMeta));
    }
    if (data.containsKey('difficulty')) {
      context.handle(
          _difficultyMeta,
          difficulty.isAcceptableOrUnknown(
              data['difficulty']!, _difficultyMeta));
    }
    if (data.containsKey('elapsed_days')) {
      context.handle(
          _elapsedDaysMeta,
          elapsedDays.isAcceptableOrUnknown(
              data['elapsed_days']!, _elapsedDaysMeta));
    }
    if (data.containsKey('scheduled_days')) {
      context.handle(
          _scheduledDaysMeta,
          scheduledDays.isAcceptableOrUnknown(
              data['scheduled_days']!, _scheduledDaysMeta));
    }
    if (data.containsKey('reps')) {
      context.handle(
          _repsMeta, reps.isAcceptableOrUnknown(data['reps']!, _repsMeta));
    }
    if (data.containsKey('lapses')) {
      context.handle(_lapsesMeta,
          lapses.isAcceptableOrUnknown(data['lapses']!, _lapsesMeta));
    }
    if (data.containsKey('due_at')) {
      context.handle(
          _dueAtMeta, dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta));
    }
    if (data.containsKey('last_reviewed_at')) {
      context.handle(
          _lastReviewedAtMeta,
          lastReviewedAt.isAcceptableOrUnknown(
              data['last_reviewed_at']!, _lastReviewedAtMeta));
    }
    if (data.containsKey('learned_at')) {
      context.handle(_learnedAtMeta,
          learnedAt.isAcceptableOrUnknown(data['learned_at']!, _learnedAtMeta));
    }
    if (data.containsKey('starred_at')) {
      context.handle(_starredAtMeta,
          starredAt.isAcceptableOrUnknown(data['starred_at']!, _starredAtMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {wordKey};
  @override
  UserWordProgressData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserWordProgressData(
      wordKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_key'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      isStarred: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}is_starred'])!,
      knownCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}known_count'])!,
      unknownCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}unknown_count'])!,
      consecutiveKnown: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}consecutive_known'])!,
      fsrsState: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fsrs_state'])!,
      fsrsStep: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fsrs_step']),
      stability: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}stability']),
      difficulty: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}difficulty']),
      elapsedDays: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}elapsed_days'])!,
      scheduledDays: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}scheduled_days'])!,
      reps: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}reps'])!,
      lapses: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}lapses'])!,
      dueAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}due_at']),
      lastReviewedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}last_reviewed_at']),
      learnedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}learned_at']),
      starredAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}starred_at']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $UserWordProgressTable createAlias(String alias) {
    return $UserWordProgressTable(attachedDatabase, alias);
  }
}

class UserWordProgressData extends DataClass
    implements Insertable<UserWordProgressData> {
  final String wordKey;
  final String status;
  final int isStarred;
  final int knownCount;
  final int unknownCount;
  final int consecutiveKnown;
  final int fsrsState;
  final int? fsrsStep;
  final double? stability;
  final double? difficulty;
  final int elapsedDays;
  final int scheduledDays;
  final int reps;
  final int lapses;
  final int? dueAt;
  final int? lastReviewedAt;
  final int? learnedAt;
  final int? starredAt;
  final int updatedAt;
  const UserWordProgressData(
      {required this.wordKey,
      required this.status,
      required this.isStarred,
      required this.knownCount,
      required this.unknownCount,
      required this.consecutiveKnown,
      required this.fsrsState,
      this.fsrsStep,
      this.stability,
      this.difficulty,
      required this.elapsedDays,
      required this.scheduledDays,
      required this.reps,
      required this.lapses,
      this.dueAt,
      this.lastReviewedAt,
      this.learnedAt,
      this.starredAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['word_key'] = Variable<String>(wordKey);
    map['status'] = Variable<String>(status);
    map['is_starred'] = Variable<int>(isStarred);
    map['known_count'] = Variable<int>(knownCount);
    map['unknown_count'] = Variable<int>(unknownCount);
    map['consecutive_known'] = Variable<int>(consecutiveKnown);
    map['fsrs_state'] = Variable<int>(fsrsState);
    if (!nullToAbsent || fsrsStep != null) {
      map['fsrs_step'] = Variable<int>(fsrsStep);
    }
    if (!nullToAbsent || stability != null) {
      map['stability'] = Variable<double>(stability);
    }
    if (!nullToAbsent || difficulty != null) {
      map['difficulty'] = Variable<double>(difficulty);
    }
    map['elapsed_days'] = Variable<int>(elapsedDays);
    map['scheduled_days'] = Variable<int>(scheduledDays);
    map['reps'] = Variable<int>(reps);
    map['lapses'] = Variable<int>(lapses);
    if (!nullToAbsent || dueAt != null) {
      map['due_at'] = Variable<int>(dueAt);
    }
    if (!nullToAbsent || lastReviewedAt != null) {
      map['last_reviewed_at'] = Variable<int>(lastReviewedAt);
    }
    if (!nullToAbsent || learnedAt != null) {
      map['learned_at'] = Variable<int>(learnedAt);
    }
    if (!nullToAbsent || starredAt != null) {
      map['starred_at'] = Variable<int>(starredAt);
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  UserWordProgressCompanion toCompanion(bool nullToAbsent) {
    return UserWordProgressCompanion(
      wordKey: Value(wordKey),
      status: Value(status),
      isStarred: Value(isStarred),
      knownCount: Value(knownCount),
      unknownCount: Value(unknownCount),
      consecutiveKnown: Value(consecutiveKnown),
      fsrsState: Value(fsrsState),
      fsrsStep: fsrsStep == null && nullToAbsent
          ? const Value.absent()
          : Value(fsrsStep),
      stability: stability == null && nullToAbsent
          ? const Value.absent()
          : Value(stability),
      difficulty: difficulty == null && nullToAbsent
          ? const Value.absent()
          : Value(difficulty),
      elapsedDays: Value(elapsedDays),
      scheduledDays: Value(scheduledDays),
      reps: Value(reps),
      lapses: Value(lapses),
      dueAt:
          dueAt == null && nullToAbsent ? const Value.absent() : Value(dueAt),
      lastReviewedAt: lastReviewedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReviewedAt),
      learnedAt: learnedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(learnedAt),
      starredAt: starredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(starredAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserWordProgressData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserWordProgressData(
      wordKey: serializer.fromJson<String>(json['wordKey']),
      status: serializer.fromJson<String>(json['status']),
      isStarred: serializer.fromJson<int>(json['isStarred']),
      knownCount: serializer.fromJson<int>(json['knownCount']),
      unknownCount: serializer.fromJson<int>(json['unknownCount']),
      consecutiveKnown: serializer.fromJson<int>(json['consecutiveKnown']),
      fsrsState: serializer.fromJson<int>(json['fsrsState']),
      fsrsStep: serializer.fromJson<int?>(json['fsrsStep']),
      stability: serializer.fromJson<double?>(json['stability']),
      difficulty: serializer.fromJson<double?>(json['difficulty']),
      elapsedDays: serializer.fromJson<int>(json['elapsedDays']),
      scheduledDays: serializer.fromJson<int>(json['scheduledDays']),
      reps: serializer.fromJson<int>(json['reps']),
      lapses: serializer.fromJson<int>(json['lapses']),
      dueAt: serializer.fromJson<int?>(json['dueAt']),
      lastReviewedAt: serializer.fromJson<int?>(json['lastReviewedAt']),
      learnedAt: serializer.fromJson<int?>(json['learnedAt']),
      starredAt: serializer.fromJson<int?>(json['starredAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'wordKey': serializer.toJson<String>(wordKey),
      'status': serializer.toJson<String>(status),
      'isStarred': serializer.toJson<int>(isStarred),
      'knownCount': serializer.toJson<int>(knownCount),
      'unknownCount': serializer.toJson<int>(unknownCount),
      'consecutiveKnown': serializer.toJson<int>(consecutiveKnown),
      'fsrsState': serializer.toJson<int>(fsrsState),
      'fsrsStep': serializer.toJson<int?>(fsrsStep),
      'stability': serializer.toJson<double?>(stability),
      'difficulty': serializer.toJson<double?>(difficulty),
      'elapsedDays': serializer.toJson<int>(elapsedDays),
      'scheduledDays': serializer.toJson<int>(scheduledDays),
      'reps': serializer.toJson<int>(reps),
      'lapses': serializer.toJson<int>(lapses),
      'dueAt': serializer.toJson<int?>(dueAt),
      'lastReviewedAt': serializer.toJson<int?>(lastReviewedAt),
      'learnedAt': serializer.toJson<int?>(learnedAt),
      'starredAt': serializer.toJson<int?>(starredAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  UserWordProgressData copyWith(
          {String? wordKey,
          String? status,
          int? isStarred,
          int? knownCount,
          int? unknownCount,
          int? consecutiveKnown,
          int? fsrsState,
          Value<int?> fsrsStep = const Value.absent(),
          Value<double?> stability = const Value.absent(),
          Value<double?> difficulty = const Value.absent(),
          int? elapsedDays,
          int? scheduledDays,
          int? reps,
          int? lapses,
          Value<int?> dueAt = const Value.absent(),
          Value<int?> lastReviewedAt = const Value.absent(),
          Value<int?> learnedAt = const Value.absent(),
          Value<int?> starredAt = const Value.absent(),
          int? updatedAt}) =>
      UserWordProgressData(
        wordKey: wordKey ?? this.wordKey,
        status: status ?? this.status,
        isStarred: isStarred ?? this.isStarred,
        knownCount: knownCount ?? this.knownCount,
        unknownCount: unknownCount ?? this.unknownCount,
        consecutiveKnown: consecutiveKnown ?? this.consecutiveKnown,
        fsrsState: fsrsState ?? this.fsrsState,
        fsrsStep: fsrsStep.present ? fsrsStep.value : this.fsrsStep,
        stability: stability.present ? stability.value : this.stability,
        difficulty: difficulty.present ? difficulty.value : this.difficulty,
        elapsedDays: elapsedDays ?? this.elapsedDays,
        scheduledDays: scheduledDays ?? this.scheduledDays,
        reps: reps ?? this.reps,
        lapses: lapses ?? this.lapses,
        dueAt: dueAt.present ? dueAt.value : this.dueAt,
        lastReviewedAt:
            lastReviewedAt.present ? lastReviewedAt.value : this.lastReviewedAt,
        learnedAt: learnedAt.present ? learnedAt.value : this.learnedAt,
        starredAt: starredAt.present ? starredAt.value : this.starredAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  UserWordProgressData copyWithCompanion(UserWordProgressCompanion data) {
    return UserWordProgressData(
      wordKey: data.wordKey.present ? data.wordKey.value : this.wordKey,
      status: data.status.present ? data.status.value : this.status,
      isStarred: data.isStarred.present ? data.isStarred.value : this.isStarred,
      knownCount:
          data.knownCount.present ? data.knownCount.value : this.knownCount,
      unknownCount: data.unknownCount.present
          ? data.unknownCount.value
          : this.unknownCount,
      consecutiveKnown: data.consecutiveKnown.present
          ? data.consecutiveKnown.value
          : this.consecutiveKnown,
      fsrsState: data.fsrsState.present ? data.fsrsState.value : this.fsrsState,
      fsrsStep: data.fsrsStep.present ? data.fsrsStep.value : this.fsrsStep,
      stability: data.stability.present ? data.stability.value : this.stability,
      difficulty:
          data.difficulty.present ? data.difficulty.value : this.difficulty,
      elapsedDays:
          data.elapsedDays.present ? data.elapsedDays.value : this.elapsedDays,
      scheduledDays: data.scheduledDays.present
          ? data.scheduledDays.value
          : this.scheduledDays,
      reps: data.reps.present ? data.reps.value : this.reps,
      lapses: data.lapses.present ? data.lapses.value : this.lapses,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      lastReviewedAt: data.lastReviewedAt.present
          ? data.lastReviewedAt.value
          : this.lastReviewedAt,
      learnedAt: data.learnedAt.present ? data.learnedAt.value : this.learnedAt,
      starredAt: data.starredAt.present ? data.starredAt.value : this.starredAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserWordProgressData(')
          ..write('wordKey: $wordKey, ')
          ..write('status: $status, ')
          ..write('isStarred: $isStarred, ')
          ..write('knownCount: $knownCount, ')
          ..write('unknownCount: $unknownCount, ')
          ..write('consecutiveKnown: $consecutiveKnown, ')
          ..write('fsrsState: $fsrsState, ')
          ..write('fsrsStep: $fsrsStep, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('elapsedDays: $elapsedDays, ')
          ..write('scheduledDays: $scheduledDays, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('dueAt: $dueAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('learnedAt: $learnedAt, ')
          ..write('starredAt: $starredAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      wordKey,
      status,
      isStarred,
      knownCount,
      unknownCount,
      consecutiveKnown,
      fsrsState,
      fsrsStep,
      stability,
      difficulty,
      elapsedDays,
      scheduledDays,
      reps,
      lapses,
      dueAt,
      lastReviewedAt,
      learnedAt,
      starredAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserWordProgressData &&
          other.wordKey == this.wordKey &&
          other.status == this.status &&
          other.isStarred == this.isStarred &&
          other.knownCount == this.knownCount &&
          other.unknownCount == this.unknownCount &&
          other.consecutiveKnown == this.consecutiveKnown &&
          other.fsrsState == this.fsrsState &&
          other.fsrsStep == this.fsrsStep &&
          other.stability == this.stability &&
          other.difficulty == this.difficulty &&
          other.elapsedDays == this.elapsedDays &&
          other.scheduledDays == this.scheduledDays &&
          other.reps == this.reps &&
          other.lapses == this.lapses &&
          other.dueAt == this.dueAt &&
          other.lastReviewedAt == this.lastReviewedAt &&
          other.learnedAt == this.learnedAt &&
          other.starredAt == this.starredAt &&
          other.updatedAt == this.updatedAt);
}

class UserWordProgressCompanion extends UpdateCompanion<UserWordProgressData> {
  final Value<String> wordKey;
  final Value<String> status;
  final Value<int> isStarred;
  final Value<int> knownCount;
  final Value<int> unknownCount;
  final Value<int> consecutiveKnown;
  final Value<int> fsrsState;
  final Value<int?> fsrsStep;
  final Value<double?> stability;
  final Value<double?> difficulty;
  final Value<int> elapsedDays;
  final Value<int> scheduledDays;
  final Value<int> reps;
  final Value<int> lapses;
  final Value<int?> dueAt;
  final Value<int?> lastReviewedAt;
  final Value<int?> learnedAt;
  final Value<int?> starredAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const UserWordProgressCompanion({
    this.wordKey = const Value.absent(),
    this.status = const Value.absent(),
    this.isStarred = const Value.absent(),
    this.knownCount = const Value.absent(),
    this.unknownCount = const Value.absent(),
    this.consecutiveKnown = const Value.absent(),
    this.fsrsState = const Value.absent(),
    this.fsrsStep = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.elapsedDays = const Value.absent(),
    this.scheduledDays = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.lastReviewedAt = const Value.absent(),
    this.learnedAt = const Value.absent(),
    this.starredAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserWordProgressCompanion.insert({
    required String wordKey,
    this.status = const Value.absent(),
    this.isStarred = const Value.absent(),
    this.knownCount = const Value.absent(),
    this.unknownCount = const Value.absent(),
    this.consecutiveKnown = const Value.absent(),
    this.fsrsState = const Value.absent(),
    this.fsrsStep = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.elapsedDays = const Value.absent(),
    this.scheduledDays = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.lastReviewedAt = const Value.absent(),
    this.learnedAt = const Value.absent(),
    this.starredAt = const Value.absent(),
    required int updatedAt,
    this.rowid = const Value.absent(),
  })  : wordKey = Value(wordKey),
        updatedAt = Value(updatedAt);
  static Insertable<UserWordProgressData> custom({
    Expression<String>? wordKey,
    Expression<String>? status,
    Expression<int>? isStarred,
    Expression<int>? knownCount,
    Expression<int>? unknownCount,
    Expression<int>? consecutiveKnown,
    Expression<int>? fsrsState,
    Expression<int>? fsrsStep,
    Expression<double>? stability,
    Expression<double>? difficulty,
    Expression<int>? elapsedDays,
    Expression<int>? scheduledDays,
    Expression<int>? reps,
    Expression<int>? lapses,
    Expression<int>? dueAt,
    Expression<int>? lastReviewedAt,
    Expression<int>? learnedAt,
    Expression<int>? starredAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (wordKey != null) 'word_key': wordKey,
      if (status != null) 'status': status,
      if (isStarred != null) 'is_starred': isStarred,
      if (knownCount != null) 'known_count': knownCount,
      if (unknownCount != null) 'unknown_count': unknownCount,
      if (consecutiveKnown != null) 'consecutive_known': consecutiveKnown,
      if (fsrsState != null) 'fsrs_state': fsrsState,
      if (fsrsStep != null) 'fsrs_step': fsrsStep,
      if (stability != null) 'stability': stability,
      if (difficulty != null) 'difficulty': difficulty,
      if (elapsedDays != null) 'elapsed_days': elapsedDays,
      if (scheduledDays != null) 'scheduled_days': scheduledDays,
      if (reps != null) 'reps': reps,
      if (lapses != null) 'lapses': lapses,
      if (dueAt != null) 'due_at': dueAt,
      if (lastReviewedAt != null) 'last_reviewed_at': lastReviewedAt,
      if (learnedAt != null) 'learned_at': learnedAt,
      if (starredAt != null) 'starred_at': starredAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserWordProgressCompanion copyWith(
      {Value<String>? wordKey,
      Value<String>? status,
      Value<int>? isStarred,
      Value<int>? knownCount,
      Value<int>? unknownCount,
      Value<int>? consecutiveKnown,
      Value<int>? fsrsState,
      Value<int?>? fsrsStep,
      Value<double?>? stability,
      Value<double?>? difficulty,
      Value<int>? elapsedDays,
      Value<int>? scheduledDays,
      Value<int>? reps,
      Value<int>? lapses,
      Value<int?>? dueAt,
      Value<int?>? lastReviewedAt,
      Value<int?>? learnedAt,
      Value<int?>? starredAt,
      Value<int>? updatedAt,
      Value<int>? rowid}) {
    return UserWordProgressCompanion(
      wordKey: wordKey ?? this.wordKey,
      status: status ?? this.status,
      isStarred: isStarred ?? this.isStarred,
      knownCount: knownCount ?? this.knownCount,
      unknownCount: unknownCount ?? this.unknownCount,
      consecutiveKnown: consecutiveKnown ?? this.consecutiveKnown,
      fsrsState: fsrsState ?? this.fsrsState,
      fsrsStep: fsrsStep ?? this.fsrsStep,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      elapsedDays: elapsedDays ?? this.elapsedDays,
      scheduledDays: scheduledDays ?? this.scheduledDays,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      dueAt: dueAt ?? this.dueAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      learnedAt: learnedAt ?? this.learnedAt,
      starredAt: starredAt ?? this.starredAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (wordKey.present) {
      map['word_key'] = Variable<String>(wordKey.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isStarred.present) {
      map['is_starred'] = Variable<int>(isStarred.value);
    }
    if (knownCount.present) {
      map['known_count'] = Variable<int>(knownCount.value);
    }
    if (unknownCount.present) {
      map['unknown_count'] = Variable<int>(unknownCount.value);
    }
    if (consecutiveKnown.present) {
      map['consecutive_known'] = Variable<int>(consecutiveKnown.value);
    }
    if (fsrsState.present) {
      map['fsrs_state'] = Variable<int>(fsrsState.value);
    }
    if (fsrsStep.present) {
      map['fsrs_step'] = Variable<int>(fsrsStep.value);
    }
    if (stability.present) {
      map['stability'] = Variable<double>(stability.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<double>(difficulty.value);
    }
    if (elapsedDays.present) {
      map['elapsed_days'] = Variable<int>(elapsedDays.value);
    }
    if (scheduledDays.present) {
      map['scheduled_days'] = Variable<int>(scheduledDays.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (lapses.present) {
      map['lapses'] = Variable<int>(lapses.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<int>(dueAt.value);
    }
    if (lastReviewedAt.present) {
      map['last_reviewed_at'] = Variable<int>(lastReviewedAt.value);
    }
    if (learnedAt.present) {
      map['learned_at'] = Variable<int>(learnedAt.value);
    }
    if (starredAt.present) {
      map['starred_at'] = Variable<int>(starredAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserWordProgressCompanion(')
          ..write('wordKey: $wordKey, ')
          ..write('status: $status, ')
          ..write('isStarred: $isStarred, ')
          ..write('knownCount: $knownCount, ')
          ..write('unknownCount: $unknownCount, ')
          ..write('consecutiveKnown: $consecutiveKnown, ')
          ..write('fsrsState: $fsrsState, ')
          ..write('fsrsStep: $fsrsStep, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('elapsedDays: $elapsedDays, ')
          ..write('scheduledDays: $scheduledDays, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('dueAt: $dueAt, ')
          ..write('lastReviewedAt: $lastReviewedAt, ')
          ..write('learnedAt: $learnedAt, ')
          ..write('starredAt: $starredAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StudySessionsTable extends StudySessions
    with TableInfo<$StudySessionsTable, StudySession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StudySessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _deckTypeMeta =
      const VerificationMeta('deckType');
  @override
  late final GeneratedColumn<String> deckType = GeneratedColumn<String>(
      'deck_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _deckFilterJsonMeta =
      const VerificationMeta('deckFilterJson');
  @override
  late final GeneratedColumn<String> deckFilterJson = GeneratedColumn<String>(
      'deck_filter_json', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('{}'));
  static const VerificationMeta _startedAtMeta =
      const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
      'started_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _endedAtMeta =
      const VerificationMeta('endedAt');
  @override
  late final GeneratedColumn<int> endedAt = GeneratedColumn<int>(
      'ended_at', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _totalCardsMeta =
      const VerificationMeta('totalCards');
  @override
  late final GeneratedColumn<int> totalCards = GeneratedColumn<int>(
      'total_cards', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _knownSwipesMeta =
      const VerificationMeta('knownSwipes');
  @override
  late final GeneratedColumn<int> knownSwipes = GeneratedColumn<int>(
      'known_swipes', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _unknownSwipesMeta =
      const VerificationMeta('unknownSwipes');
  @override
  late final GeneratedColumn<int> unknownSwipes = GeneratedColumn<int>(
      'unknown_swipes', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _requeuedMasteredMeta =
      const VerificationMeta('requeuedMastered');
  @override
  late final GeneratedColumn<int> requeuedMastered = GeneratedColumn<int>(
      'requeued_mastered', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _durationMsMeta =
      const VerificationMeta('durationMs');
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
      'duration_ms', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        deckType,
        deckFilterJson,
        startedAt,
        endedAt,
        totalCards,
        knownSwipes,
        unknownSwipes,
        requeuedMastered,
        durationMs
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'study_sessions';
  @override
  VerificationContext validateIntegrity(Insertable<StudySession> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('deck_type')) {
      context.handle(_deckTypeMeta,
          deckType.isAcceptableOrUnknown(data['deck_type']!, _deckTypeMeta));
    } else if (isInserting) {
      context.missing(_deckTypeMeta);
    }
    if (data.containsKey('deck_filter_json')) {
      context.handle(
          _deckFilterJsonMeta,
          deckFilterJson.isAcceptableOrUnknown(
              data['deck_filter_json']!, _deckFilterJsonMeta));
    }
    if (data.containsKey('started_at')) {
      context.handle(_startedAtMeta,
          startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta));
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(_endedAtMeta,
          endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta));
    }
    if (data.containsKey('total_cards')) {
      context.handle(
          _totalCardsMeta,
          totalCards.isAcceptableOrUnknown(
              data['total_cards']!, _totalCardsMeta));
    }
    if (data.containsKey('known_swipes')) {
      context.handle(
          _knownSwipesMeta,
          knownSwipes.isAcceptableOrUnknown(
              data['known_swipes']!, _knownSwipesMeta));
    }
    if (data.containsKey('unknown_swipes')) {
      context.handle(
          _unknownSwipesMeta,
          unknownSwipes.isAcceptableOrUnknown(
              data['unknown_swipes']!, _unknownSwipesMeta));
    }
    if (data.containsKey('requeued_mastered')) {
      context.handle(
          _requeuedMasteredMeta,
          requeuedMastered.isAcceptableOrUnknown(
              data['requeued_mastered']!, _requeuedMasteredMeta));
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
          _durationMsMeta,
          durationMs.isAcceptableOrUnknown(
              data['duration_ms']!, _durationMsMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StudySession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StudySession(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      deckType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}deck_type'])!,
      deckFilterJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}deck_filter_json'])!,
      startedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}started_at'])!,
      endedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}ended_at']),
      totalCards: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_cards'])!,
      knownSwipes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}known_swipes'])!,
      unknownSwipes: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}unknown_swipes'])!,
      requeuedMastered: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}requeued_mastered'])!,
      durationMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}duration_ms'])!,
    );
  }

  @override
  $StudySessionsTable createAlias(String alias) {
    return $StudySessionsTable(attachedDatabase, alias);
  }
}

class StudySession extends DataClass implements Insertable<StudySession> {
  final String id;
  final String deckType;
  final String deckFilterJson;
  final int startedAt;
  final int? endedAt;
  final int totalCards;
  final int knownSwipes;
  final int unknownSwipes;
  final int requeuedMastered;
  final int durationMs;
  const StudySession(
      {required this.id,
      required this.deckType,
      required this.deckFilterJson,
      required this.startedAt,
      this.endedAt,
      required this.totalCards,
      required this.knownSwipes,
      required this.unknownSwipes,
      required this.requeuedMastered,
      required this.durationMs});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['deck_type'] = Variable<String>(deckType);
    map['deck_filter_json'] = Variable<String>(deckFilterJson);
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<int>(endedAt);
    }
    map['total_cards'] = Variable<int>(totalCards);
    map['known_swipes'] = Variable<int>(knownSwipes);
    map['unknown_swipes'] = Variable<int>(unknownSwipes);
    map['requeued_mastered'] = Variable<int>(requeuedMastered);
    map['duration_ms'] = Variable<int>(durationMs);
    return map;
  }

  StudySessionsCompanion toCompanion(bool nullToAbsent) {
    return StudySessionsCompanion(
      id: Value(id),
      deckType: Value(deckType),
      deckFilterJson: Value(deckFilterJson),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      totalCards: Value(totalCards),
      knownSwipes: Value(knownSwipes),
      unknownSwipes: Value(unknownSwipes),
      requeuedMastered: Value(requeuedMastered),
      durationMs: Value(durationMs),
    );
  }

  factory StudySession.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StudySession(
      id: serializer.fromJson<String>(json['id']),
      deckType: serializer.fromJson<String>(json['deckType']),
      deckFilterJson: serializer.fromJson<String>(json['deckFilterJson']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      endedAt: serializer.fromJson<int?>(json['endedAt']),
      totalCards: serializer.fromJson<int>(json['totalCards']),
      knownSwipes: serializer.fromJson<int>(json['knownSwipes']),
      unknownSwipes: serializer.fromJson<int>(json['unknownSwipes']),
      requeuedMastered: serializer.fromJson<int>(json['requeuedMastered']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'deckType': serializer.toJson<String>(deckType),
      'deckFilterJson': serializer.toJson<String>(deckFilterJson),
      'startedAt': serializer.toJson<int>(startedAt),
      'endedAt': serializer.toJson<int?>(endedAt),
      'totalCards': serializer.toJson<int>(totalCards),
      'knownSwipes': serializer.toJson<int>(knownSwipes),
      'unknownSwipes': serializer.toJson<int>(unknownSwipes),
      'requeuedMastered': serializer.toJson<int>(requeuedMastered),
      'durationMs': serializer.toJson<int>(durationMs),
    };
  }

  StudySession copyWith(
          {String? id,
          String? deckType,
          String? deckFilterJson,
          int? startedAt,
          Value<int?> endedAt = const Value.absent(),
          int? totalCards,
          int? knownSwipes,
          int? unknownSwipes,
          int? requeuedMastered,
          int? durationMs}) =>
      StudySession(
        id: id ?? this.id,
        deckType: deckType ?? this.deckType,
        deckFilterJson: deckFilterJson ?? this.deckFilterJson,
        startedAt: startedAt ?? this.startedAt,
        endedAt: endedAt.present ? endedAt.value : this.endedAt,
        totalCards: totalCards ?? this.totalCards,
        knownSwipes: knownSwipes ?? this.knownSwipes,
        unknownSwipes: unknownSwipes ?? this.unknownSwipes,
        requeuedMastered: requeuedMastered ?? this.requeuedMastered,
        durationMs: durationMs ?? this.durationMs,
      );
  StudySession copyWithCompanion(StudySessionsCompanion data) {
    return StudySession(
      id: data.id.present ? data.id.value : this.id,
      deckType: data.deckType.present ? data.deckType.value : this.deckType,
      deckFilterJson: data.deckFilterJson.present
          ? data.deckFilterJson.value
          : this.deckFilterJson,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      totalCards:
          data.totalCards.present ? data.totalCards.value : this.totalCards,
      knownSwipes:
          data.knownSwipes.present ? data.knownSwipes.value : this.knownSwipes,
      unknownSwipes: data.unknownSwipes.present
          ? data.unknownSwipes.value
          : this.unknownSwipes,
      requeuedMastered: data.requeuedMastered.present
          ? data.requeuedMastered.value
          : this.requeuedMastered,
      durationMs:
          data.durationMs.present ? data.durationMs.value : this.durationMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StudySession(')
          ..write('id: $id, ')
          ..write('deckType: $deckType, ')
          ..write('deckFilterJson: $deckFilterJson, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('totalCards: $totalCards, ')
          ..write('knownSwipes: $knownSwipes, ')
          ..write('unknownSwipes: $unknownSwipes, ')
          ..write('requeuedMastered: $requeuedMastered, ')
          ..write('durationMs: $durationMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      deckType,
      deckFilterJson,
      startedAt,
      endedAt,
      totalCards,
      knownSwipes,
      unknownSwipes,
      requeuedMastered,
      durationMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StudySession &&
          other.id == this.id &&
          other.deckType == this.deckType &&
          other.deckFilterJson == this.deckFilterJson &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.totalCards == this.totalCards &&
          other.knownSwipes == this.knownSwipes &&
          other.unknownSwipes == this.unknownSwipes &&
          other.requeuedMastered == this.requeuedMastered &&
          other.durationMs == this.durationMs);
}

class StudySessionsCompanion extends UpdateCompanion<StudySession> {
  final Value<String> id;
  final Value<String> deckType;
  final Value<String> deckFilterJson;
  final Value<int> startedAt;
  final Value<int?> endedAt;
  final Value<int> totalCards;
  final Value<int> knownSwipes;
  final Value<int> unknownSwipes;
  final Value<int> requeuedMastered;
  final Value<int> durationMs;
  final Value<int> rowid;
  const StudySessionsCompanion({
    this.id = const Value.absent(),
    this.deckType = const Value.absent(),
    this.deckFilterJson = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.totalCards = const Value.absent(),
    this.knownSwipes = const Value.absent(),
    this.unknownSwipes = const Value.absent(),
    this.requeuedMastered = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StudySessionsCompanion.insert({
    required String id,
    required String deckType,
    this.deckFilterJson = const Value.absent(),
    required int startedAt,
    this.endedAt = const Value.absent(),
    this.totalCards = const Value.absent(),
    this.knownSwipes = const Value.absent(),
    this.unknownSwipes = const Value.absent(),
    this.requeuedMastered = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        deckType = Value(deckType),
        startedAt = Value(startedAt);
  static Insertable<StudySession> custom({
    Expression<String>? id,
    Expression<String>? deckType,
    Expression<String>? deckFilterJson,
    Expression<int>? startedAt,
    Expression<int>? endedAt,
    Expression<int>? totalCards,
    Expression<int>? knownSwipes,
    Expression<int>? unknownSwipes,
    Expression<int>? requeuedMastered,
    Expression<int>? durationMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deckType != null) 'deck_type': deckType,
      if (deckFilterJson != null) 'deck_filter_json': deckFilterJson,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (totalCards != null) 'total_cards': totalCards,
      if (knownSwipes != null) 'known_swipes': knownSwipes,
      if (unknownSwipes != null) 'unknown_swipes': unknownSwipes,
      if (requeuedMastered != null) 'requeued_mastered': requeuedMastered,
      if (durationMs != null) 'duration_ms': durationMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StudySessionsCompanion copyWith(
      {Value<String>? id,
      Value<String>? deckType,
      Value<String>? deckFilterJson,
      Value<int>? startedAt,
      Value<int?>? endedAt,
      Value<int>? totalCards,
      Value<int>? knownSwipes,
      Value<int>? unknownSwipes,
      Value<int>? requeuedMastered,
      Value<int>? durationMs,
      Value<int>? rowid}) {
    return StudySessionsCompanion(
      id: id ?? this.id,
      deckType: deckType ?? this.deckType,
      deckFilterJson: deckFilterJson ?? this.deckFilterJson,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      totalCards: totalCards ?? this.totalCards,
      knownSwipes: knownSwipes ?? this.knownSwipes,
      unknownSwipes: unknownSwipes ?? this.unknownSwipes,
      requeuedMastered: requeuedMastered ?? this.requeuedMastered,
      durationMs: durationMs ?? this.durationMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (deckType.present) {
      map['deck_type'] = Variable<String>(deckType.value);
    }
    if (deckFilterJson.present) {
      map['deck_filter_json'] = Variable<String>(deckFilterJson.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<int>(endedAt.value);
    }
    if (totalCards.present) {
      map['total_cards'] = Variable<int>(totalCards.value);
    }
    if (knownSwipes.present) {
      map['known_swipes'] = Variable<int>(knownSwipes.value);
    }
    if (unknownSwipes.present) {
      map['unknown_swipes'] = Variable<int>(unknownSwipes.value);
    }
    if (requeuedMastered.present) {
      map['requeued_mastered'] = Variable<int>(requeuedMastered.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StudySessionsCompanion(')
          ..write('id: $id, ')
          ..write('deckType: $deckType, ')
          ..write('deckFilterJson: $deckFilterJson, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('totalCards: $totalCards, ')
          ..write('knownSwipes: $knownSwipes, ')
          ..write('unknownSwipes: $unknownSwipes, ')
          ..write('requeuedMastered: $requeuedMastered, ')
          ..write('durationMs: $durationMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReviewLogsTable extends ReviewLogs
    with TableInfo<$ReviewLogsTable, ReviewLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _sessionIdMeta =
      const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
      'session_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES study_sessions (id) ON DELETE CASCADE'));
  static const VerificationMeta _wordKeyMeta =
      const VerificationMeta('wordKey');
  @override
  late final GeneratedColumn<String> wordKey = GeneratedColumn<String>(
      'word_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
      'action', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _fsrsRatingMeta =
      const VerificationMeta('fsrsRating');
  @override
  late final GeneratedColumn<int> fsrsRating = GeneratedColumn<int>(
      'fsrs_rating', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _isRequeueAttemptMeta =
      const VerificationMeta('isRequeueAttempt');
  @override
  late final GeneratedColumn<int> isRequeueAttempt = GeneratedColumn<int>(
      'is_requeue_attempt', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _responseTimeMsMeta =
      const VerificationMeta('responseTimeMs');
  @override
  late final GeneratedColumn<int> responseTimeMs = GeneratedColumn<int>(
      'response_time_ms', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _prevProgressSnapshotJsonMeta =
      const VerificationMeta('prevProgressSnapshotJson');
  @override
  late final GeneratedColumn<String> prevProgressSnapshotJson =
      GeneratedColumn<String>('prev_progress_snapshot_json', aliasedName, true,
          type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _reviewedAtMeta =
      const VerificationMeta('reviewedAt');
  @override
  late final GeneratedColumn<int> reviewedAt = GeneratedColumn<int>(
      'reviewed_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        sessionId,
        wordKey,
        action,
        fsrsRating,
        isRequeueAttempt,
        responseTimeMs,
        prevProgressSnapshotJson,
        reviewedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_logs';
  @override
  VerificationContext validateIntegrity(Insertable<ReviewLog> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('session_id')) {
      context.handle(_sessionIdMeta,
          sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta));
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('word_key')) {
      context.handle(_wordKeyMeta,
          wordKey.isAcceptableOrUnknown(data['word_key']!, _wordKeyMeta));
    } else if (isInserting) {
      context.missing(_wordKeyMeta);
    }
    if (data.containsKey('action')) {
      context.handle(_actionMeta,
          action.isAcceptableOrUnknown(data['action']!, _actionMeta));
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('fsrs_rating')) {
      context.handle(
          _fsrsRatingMeta,
          fsrsRating.isAcceptableOrUnknown(
              data['fsrs_rating']!, _fsrsRatingMeta));
    } else if (isInserting) {
      context.missing(_fsrsRatingMeta);
    }
    if (data.containsKey('is_requeue_attempt')) {
      context.handle(
          _isRequeueAttemptMeta,
          isRequeueAttempt.isAcceptableOrUnknown(
              data['is_requeue_attempt']!, _isRequeueAttemptMeta));
    }
    if (data.containsKey('response_time_ms')) {
      context.handle(
          _responseTimeMsMeta,
          responseTimeMs.isAcceptableOrUnknown(
              data['response_time_ms']!, _responseTimeMsMeta));
    }
    if (data.containsKey('prev_progress_snapshot_json')) {
      context.handle(
          _prevProgressSnapshotJsonMeta,
          prevProgressSnapshotJson.isAcceptableOrUnknown(
              data['prev_progress_snapshot_json']!,
              _prevProgressSnapshotJsonMeta));
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
          _reviewedAtMeta,
          reviewedAt.isAcceptableOrUnknown(
              data['reviewed_at']!, _reviewedAtMeta));
    } else if (isInserting) {
      context.missing(_reviewedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewLog(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      sessionId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}session_id'])!,
      wordKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_key'])!,
      action: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action'])!,
      fsrsRating: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}fsrs_rating'])!,
      isRequeueAttempt: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}is_requeue_attempt'])!,
      responseTimeMs: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}response_time_ms']),
      prevProgressSnapshotJson: attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}prev_progress_snapshot_json']),
      reviewedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}reviewed_at'])!,
    );
  }

  @override
  $ReviewLogsTable createAlias(String alias) {
    return $ReviewLogsTable(attachedDatabase, alias);
  }
}

class ReviewLog extends DataClass implements Insertable<ReviewLog> {
  final int id;
  final String sessionId;
  final String wordKey;
  final String action;
  final int fsrsRating;
  final int isRequeueAttempt;
  final int? responseTimeMs;
  final String? prevProgressSnapshotJson;
  final int reviewedAt;
  const ReviewLog(
      {required this.id,
      required this.sessionId,
      required this.wordKey,
      required this.action,
      required this.fsrsRating,
      required this.isRequeueAttempt,
      this.responseTimeMs,
      this.prevProgressSnapshotJson,
      required this.reviewedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['word_key'] = Variable<String>(wordKey);
    map['action'] = Variable<String>(action);
    map['fsrs_rating'] = Variable<int>(fsrsRating);
    map['is_requeue_attempt'] = Variable<int>(isRequeueAttempt);
    if (!nullToAbsent || responseTimeMs != null) {
      map['response_time_ms'] = Variable<int>(responseTimeMs);
    }
    if (!nullToAbsent || prevProgressSnapshotJson != null) {
      map['prev_progress_snapshot_json'] =
          Variable<String>(prevProgressSnapshotJson);
    }
    map['reviewed_at'] = Variable<int>(reviewedAt);
    return map;
  }

  ReviewLogsCompanion toCompanion(bool nullToAbsent) {
    return ReviewLogsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      wordKey: Value(wordKey),
      action: Value(action),
      fsrsRating: Value(fsrsRating),
      isRequeueAttempt: Value(isRequeueAttempt),
      responseTimeMs: responseTimeMs == null && nullToAbsent
          ? const Value.absent()
          : Value(responseTimeMs),
      prevProgressSnapshotJson: prevProgressSnapshotJson == null && nullToAbsent
          ? const Value.absent()
          : Value(prevProgressSnapshotJson),
      reviewedAt: Value(reviewedAt),
    );
  }

  factory ReviewLog.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewLog(
      id: serializer.fromJson<int>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      wordKey: serializer.fromJson<String>(json['wordKey']),
      action: serializer.fromJson<String>(json['action']),
      fsrsRating: serializer.fromJson<int>(json['fsrsRating']),
      isRequeueAttempt: serializer.fromJson<int>(json['isRequeueAttempt']),
      responseTimeMs: serializer.fromJson<int?>(json['responseTimeMs']),
      prevProgressSnapshotJson:
          serializer.fromJson<String?>(json['prevProgressSnapshotJson']),
      reviewedAt: serializer.fromJson<int>(json['reviewedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'wordKey': serializer.toJson<String>(wordKey),
      'action': serializer.toJson<String>(action),
      'fsrsRating': serializer.toJson<int>(fsrsRating),
      'isRequeueAttempt': serializer.toJson<int>(isRequeueAttempt),
      'responseTimeMs': serializer.toJson<int?>(responseTimeMs),
      'prevProgressSnapshotJson':
          serializer.toJson<String?>(prevProgressSnapshotJson),
      'reviewedAt': serializer.toJson<int>(reviewedAt),
    };
  }

  ReviewLog copyWith(
          {int? id,
          String? sessionId,
          String? wordKey,
          String? action,
          int? fsrsRating,
          int? isRequeueAttempt,
          Value<int?> responseTimeMs = const Value.absent(),
          Value<String?> prevProgressSnapshotJson = const Value.absent(),
          int? reviewedAt}) =>
      ReviewLog(
        id: id ?? this.id,
        sessionId: sessionId ?? this.sessionId,
        wordKey: wordKey ?? this.wordKey,
        action: action ?? this.action,
        fsrsRating: fsrsRating ?? this.fsrsRating,
        isRequeueAttempt: isRequeueAttempt ?? this.isRequeueAttempt,
        responseTimeMs:
            responseTimeMs.present ? responseTimeMs.value : this.responseTimeMs,
        prevProgressSnapshotJson: prevProgressSnapshotJson.present
            ? prevProgressSnapshotJson.value
            : this.prevProgressSnapshotJson,
        reviewedAt: reviewedAt ?? this.reviewedAt,
      );
  ReviewLog copyWithCompanion(ReviewLogsCompanion data) {
    return ReviewLog(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      wordKey: data.wordKey.present ? data.wordKey.value : this.wordKey,
      action: data.action.present ? data.action.value : this.action,
      fsrsRating:
          data.fsrsRating.present ? data.fsrsRating.value : this.fsrsRating,
      isRequeueAttempt: data.isRequeueAttempt.present
          ? data.isRequeueAttempt.value
          : this.isRequeueAttempt,
      responseTimeMs: data.responseTimeMs.present
          ? data.responseTimeMs.value
          : this.responseTimeMs,
      prevProgressSnapshotJson: data.prevProgressSnapshotJson.present
          ? data.prevProgressSnapshotJson.value
          : this.prevProgressSnapshotJson,
      reviewedAt:
          data.reviewedAt.present ? data.reviewedAt.value : this.reviewedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLog(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('wordKey: $wordKey, ')
          ..write('action: $action, ')
          ..write('fsrsRating: $fsrsRating, ')
          ..write('isRequeueAttempt: $isRequeueAttempt, ')
          ..write('responseTimeMs: $responseTimeMs, ')
          ..write('prevProgressSnapshotJson: $prevProgressSnapshotJson, ')
          ..write('reviewedAt: $reviewedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, sessionId, wordKey, action, fsrsRating,
      isRequeueAttempt, responseTimeMs, prevProgressSnapshotJson, reviewedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewLog &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.wordKey == this.wordKey &&
          other.action == this.action &&
          other.fsrsRating == this.fsrsRating &&
          other.isRequeueAttempt == this.isRequeueAttempt &&
          other.responseTimeMs == this.responseTimeMs &&
          other.prevProgressSnapshotJson == this.prevProgressSnapshotJson &&
          other.reviewedAt == this.reviewedAt);
}

class ReviewLogsCompanion extends UpdateCompanion<ReviewLog> {
  final Value<int> id;
  final Value<String> sessionId;
  final Value<String> wordKey;
  final Value<String> action;
  final Value<int> fsrsRating;
  final Value<int> isRequeueAttempt;
  final Value<int?> responseTimeMs;
  final Value<String?> prevProgressSnapshotJson;
  final Value<int> reviewedAt;
  const ReviewLogsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.wordKey = const Value.absent(),
    this.action = const Value.absent(),
    this.fsrsRating = const Value.absent(),
    this.isRequeueAttempt = const Value.absent(),
    this.responseTimeMs = const Value.absent(),
    this.prevProgressSnapshotJson = const Value.absent(),
    this.reviewedAt = const Value.absent(),
  });
  ReviewLogsCompanion.insert({
    this.id = const Value.absent(),
    required String sessionId,
    required String wordKey,
    required String action,
    required int fsrsRating,
    this.isRequeueAttempt = const Value.absent(),
    this.responseTimeMs = const Value.absent(),
    this.prevProgressSnapshotJson = const Value.absent(),
    required int reviewedAt,
  })  : sessionId = Value(sessionId),
        wordKey = Value(wordKey),
        action = Value(action),
        fsrsRating = Value(fsrsRating),
        reviewedAt = Value(reviewedAt);
  static Insertable<ReviewLog> custom({
    Expression<int>? id,
    Expression<String>? sessionId,
    Expression<String>? wordKey,
    Expression<String>? action,
    Expression<int>? fsrsRating,
    Expression<int>? isRequeueAttempt,
    Expression<int>? responseTimeMs,
    Expression<String>? prevProgressSnapshotJson,
    Expression<int>? reviewedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (wordKey != null) 'word_key': wordKey,
      if (action != null) 'action': action,
      if (fsrsRating != null) 'fsrs_rating': fsrsRating,
      if (isRequeueAttempt != null) 'is_requeue_attempt': isRequeueAttempt,
      if (responseTimeMs != null) 'response_time_ms': responseTimeMs,
      if (prevProgressSnapshotJson != null)
        'prev_progress_snapshot_json': prevProgressSnapshotJson,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
    });
  }

  ReviewLogsCompanion copyWith(
      {Value<int>? id,
      Value<String>? sessionId,
      Value<String>? wordKey,
      Value<String>? action,
      Value<int>? fsrsRating,
      Value<int>? isRequeueAttempt,
      Value<int?>? responseTimeMs,
      Value<String?>? prevProgressSnapshotJson,
      Value<int>? reviewedAt}) {
    return ReviewLogsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      wordKey: wordKey ?? this.wordKey,
      action: action ?? this.action,
      fsrsRating: fsrsRating ?? this.fsrsRating,
      isRequeueAttempt: isRequeueAttempt ?? this.isRequeueAttempt,
      responseTimeMs: responseTimeMs ?? this.responseTimeMs,
      prevProgressSnapshotJson:
          prevProgressSnapshotJson ?? this.prevProgressSnapshotJson,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (wordKey.present) {
      map['word_key'] = Variable<String>(wordKey.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (fsrsRating.present) {
      map['fsrs_rating'] = Variable<int>(fsrsRating.value);
    }
    if (isRequeueAttempt.present) {
      map['is_requeue_attempt'] = Variable<int>(isRequeueAttempt.value);
    }
    if (responseTimeMs.present) {
      map['response_time_ms'] = Variable<int>(responseTimeMs.value);
    }
    if (prevProgressSnapshotJson.present) {
      map['prev_progress_snapshot_json'] =
          Variable<String>(prevProgressSnapshotJson.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<int>(reviewedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLogsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('wordKey: $wordKey, ')
          ..write('action: $action, ')
          ..write('fsrsRating: $fsrsRating, ')
          ..write('isRequeueAttempt: $isRequeueAttempt, ')
          ..write('responseTimeMs: $responseTimeMs, ')
          ..write('prevProgressSnapshotJson: $prevProgressSnapshotJson, ')
          ..write('reviewedAt: $reviewedAt')
          ..write(')'))
        .toString();
  }
}

class $WordExamQuestionsTable extends WordExamQuestions
    with TableInfo<$WordExamQuestionsTable, WordExamQuestion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordExamQuestionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _wordKeyMeta =
      const VerificationMeta('wordKey');
  @override
  late final GeneratedColumn<String> wordKey = GeneratedColumn<String>(
      'word_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _examYearMeta =
      const VerificationMeta('examYear');
  @override
  late final GeneratedColumn<int> examYear = GeneratedColumn<int>(
      'exam_year', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _sectionMeta =
      const VerificationMeta('section');
  @override
  late final GeneratedColumn<String> section = GeneratedColumn<String>(
      'section', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _questionNoMeta =
      const VerificationMeta('questionNo');
  @override
  late final GeneratedColumn<int> questionNo = GeneratedColumn<int>(
      'question_no', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
      'role', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('answer'));
  static const VerificationMeta _targetSurfaceMeta =
      const VerificationMeta('targetSurface');
  @override
  late final GeneratedColumn<String> targetSurface = GeneratedColumn<String>(
      'target_surface', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _stemEnMeta = const VerificationMeta('stemEn');
  @override
  late final GeneratedColumn<String> stemEn = GeneratedColumn<String>(
      'stem_en', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _optionsJsonMeta =
      const VerificationMeta('optionsJson');
  @override
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
      'options_json', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _answerLabelMeta =
      const VerificationMeta('answerLabel');
  @override
  late final GeneratedColumn<String> answerLabel = GeneratedColumn<String>(
      'answer_label', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _explanationZhMeta =
      const VerificationMeta('explanationZh');
  @override
  late final GeneratedColumn<String> explanationZh = GeneratedColumn<String>(
      'explanation_zh', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        wordKey,
        examYear,
        section,
        questionNo,
        role,
        targetSurface,
        stemEn,
        optionsJson,
        answerLabel,
        explanationZh
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'word_exam_questions';
  @override
  VerificationContext validateIntegrity(Insertable<WordExamQuestion> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('word_key')) {
      context.handle(_wordKeyMeta,
          wordKey.isAcceptableOrUnknown(data['word_key']!, _wordKeyMeta));
    } else if (isInserting) {
      context.missing(_wordKeyMeta);
    }
    if (data.containsKey('exam_year')) {
      context.handle(_examYearMeta,
          examYear.isAcceptableOrUnknown(data['exam_year']!, _examYearMeta));
    } else if (isInserting) {
      context.missing(_examYearMeta);
    }
    if (data.containsKey('section')) {
      context.handle(_sectionMeta,
          section.isAcceptableOrUnknown(data['section']!, _sectionMeta));
    } else if (isInserting) {
      context.missing(_sectionMeta);
    }
    if (data.containsKey('question_no')) {
      context.handle(
          _questionNoMeta,
          questionNo.isAcceptableOrUnknown(
              data['question_no']!, _questionNoMeta));
    } else if (isInserting) {
      context.missing(_questionNoMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
          _roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    }
    if (data.containsKey('target_surface')) {
      context.handle(
          _targetSurfaceMeta,
          targetSurface.isAcceptableOrUnknown(
              data['target_surface']!, _targetSurfaceMeta));
    } else if (isInserting) {
      context.missing(_targetSurfaceMeta);
    }
    if (data.containsKey('stem_en')) {
      context.handle(_stemEnMeta,
          stemEn.isAcceptableOrUnknown(data['stem_en']!, _stemEnMeta));
    } else if (isInserting) {
      context.missing(_stemEnMeta);
    }
    if (data.containsKey('options_json')) {
      context.handle(
          _optionsJsonMeta,
          optionsJson.isAcceptableOrUnknown(
              data['options_json']!, _optionsJsonMeta));
    } else if (isInserting) {
      context.missing(_optionsJsonMeta);
    }
    if (data.containsKey('answer_label')) {
      context.handle(
          _answerLabelMeta,
          answerLabel.isAcceptableOrUnknown(
              data['answer_label']!, _answerLabelMeta));
    } else if (isInserting) {
      context.missing(_answerLabelMeta);
    }
    if (data.containsKey('explanation_zh')) {
      context.handle(
          _explanationZhMeta,
          explanationZh.isAcceptableOrUnknown(
              data['explanation_zh']!, _explanationZhMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WordExamQuestion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordExamQuestion(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      wordKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_key'])!,
      examYear: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}exam_year'])!,
      section: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}section'])!,
      questionNo: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}question_no'])!,
      role: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      targetSurface: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}target_surface'])!,
      stemEn: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stem_en'])!,
      optionsJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}options_json'])!,
      answerLabel: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}answer_label'])!,
      explanationZh: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}explanation_zh'])!,
    );
  }

  @override
  $WordExamQuestionsTable createAlias(String alias) {
    return $WordExamQuestionsTable(attachedDatabase, alias);
  }
}

class WordExamQuestion extends DataClass
    implements Insertable<WordExamQuestion> {
  final int id;
  final String wordKey;
  final int examYear;
  final String section;
  final int questionNo;
  final String role;
  final String targetSurface;
  final String stemEn;
  final String optionsJson;
  final String answerLabel;
  final String explanationZh;
  const WordExamQuestion(
      {required this.id,
      required this.wordKey,
      required this.examYear,
      required this.section,
      required this.questionNo,
      required this.role,
      required this.targetSurface,
      required this.stemEn,
      required this.optionsJson,
      required this.answerLabel,
      required this.explanationZh});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['word_key'] = Variable<String>(wordKey);
    map['exam_year'] = Variable<int>(examYear);
    map['section'] = Variable<String>(section);
    map['question_no'] = Variable<int>(questionNo);
    map['role'] = Variable<String>(role);
    map['target_surface'] = Variable<String>(targetSurface);
    map['stem_en'] = Variable<String>(stemEn);
    map['options_json'] = Variable<String>(optionsJson);
    map['answer_label'] = Variable<String>(answerLabel);
    map['explanation_zh'] = Variable<String>(explanationZh);
    return map;
  }

  WordExamQuestionsCompanion toCompanion(bool nullToAbsent) {
    return WordExamQuestionsCompanion(
      id: Value(id),
      wordKey: Value(wordKey),
      examYear: Value(examYear),
      section: Value(section),
      questionNo: Value(questionNo),
      role: Value(role),
      targetSurface: Value(targetSurface),
      stemEn: Value(stemEn),
      optionsJson: Value(optionsJson),
      answerLabel: Value(answerLabel),
      explanationZh: Value(explanationZh),
    );
  }

  factory WordExamQuestion.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordExamQuestion(
      id: serializer.fromJson<int>(json['id']),
      wordKey: serializer.fromJson<String>(json['wordKey']),
      examYear: serializer.fromJson<int>(json['examYear']),
      section: serializer.fromJson<String>(json['section']),
      questionNo: serializer.fromJson<int>(json['questionNo']),
      role: serializer.fromJson<String>(json['role']),
      targetSurface: serializer.fromJson<String>(json['targetSurface']),
      stemEn: serializer.fromJson<String>(json['stemEn']),
      optionsJson: serializer.fromJson<String>(json['optionsJson']),
      answerLabel: serializer.fromJson<String>(json['answerLabel']),
      explanationZh: serializer.fromJson<String>(json['explanationZh']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'wordKey': serializer.toJson<String>(wordKey),
      'examYear': serializer.toJson<int>(examYear),
      'section': serializer.toJson<String>(section),
      'questionNo': serializer.toJson<int>(questionNo),
      'role': serializer.toJson<String>(role),
      'targetSurface': serializer.toJson<String>(targetSurface),
      'stemEn': serializer.toJson<String>(stemEn),
      'optionsJson': serializer.toJson<String>(optionsJson),
      'answerLabel': serializer.toJson<String>(answerLabel),
      'explanationZh': serializer.toJson<String>(explanationZh),
    };
  }

  WordExamQuestion copyWith(
          {int? id,
          String? wordKey,
          int? examYear,
          String? section,
          int? questionNo,
          String? role,
          String? targetSurface,
          String? stemEn,
          String? optionsJson,
          String? answerLabel,
          String? explanationZh}) =>
      WordExamQuestion(
        id: id ?? this.id,
        wordKey: wordKey ?? this.wordKey,
        examYear: examYear ?? this.examYear,
        section: section ?? this.section,
        questionNo: questionNo ?? this.questionNo,
        role: role ?? this.role,
        targetSurface: targetSurface ?? this.targetSurface,
        stemEn: stemEn ?? this.stemEn,
        optionsJson: optionsJson ?? this.optionsJson,
        answerLabel: answerLabel ?? this.answerLabel,
        explanationZh: explanationZh ?? this.explanationZh,
      );
  WordExamQuestion copyWithCompanion(WordExamQuestionsCompanion data) {
    return WordExamQuestion(
      id: data.id.present ? data.id.value : this.id,
      wordKey: data.wordKey.present ? data.wordKey.value : this.wordKey,
      examYear: data.examYear.present ? data.examYear.value : this.examYear,
      section: data.section.present ? data.section.value : this.section,
      questionNo:
          data.questionNo.present ? data.questionNo.value : this.questionNo,
      role: data.role.present ? data.role.value : this.role,
      targetSurface: data.targetSurface.present
          ? data.targetSurface.value
          : this.targetSurface,
      stemEn: data.stemEn.present ? data.stemEn.value : this.stemEn,
      optionsJson:
          data.optionsJson.present ? data.optionsJson.value : this.optionsJson,
      answerLabel:
          data.answerLabel.present ? data.answerLabel.value : this.answerLabel,
      explanationZh: data.explanationZh.present
          ? data.explanationZh.value
          : this.explanationZh,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordExamQuestion(')
          ..write('id: $id, ')
          ..write('wordKey: $wordKey, ')
          ..write('examYear: $examYear, ')
          ..write('section: $section, ')
          ..write('questionNo: $questionNo, ')
          ..write('role: $role, ')
          ..write('targetSurface: $targetSurface, ')
          ..write('stemEn: $stemEn, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('answerLabel: $answerLabel, ')
          ..write('explanationZh: $explanationZh')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, wordKey, examYear, section, questionNo,
      role, targetSurface, stemEn, optionsJson, answerLabel, explanationZh);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordExamQuestion &&
          other.id == this.id &&
          other.wordKey == this.wordKey &&
          other.examYear == this.examYear &&
          other.section == this.section &&
          other.questionNo == this.questionNo &&
          other.role == this.role &&
          other.targetSurface == this.targetSurface &&
          other.stemEn == this.stemEn &&
          other.optionsJson == this.optionsJson &&
          other.answerLabel == this.answerLabel &&
          other.explanationZh == this.explanationZh);
}

class WordExamQuestionsCompanion extends UpdateCompanion<WordExamQuestion> {
  final Value<int> id;
  final Value<String> wordKey;
  final Value<int> examYear;
  final Value<String> section;
  final Value<int> questionNo;
  final Value<String> role;
  final Value<String> targetSurface;
  final Value<String> stemEn;
  final Value<String> optionsJson;
  final Value<String> answerLabel;
  final Value<String> explanationZh;
  const WordExamQuestionsCompanion({
    this.id = const Value.absent(),
    this.wordKey = const Value.absent(),
    this.examYear = const Value.absent(),
    this.section = const Value.absent(),
    this.questionNo = const Value.absent(),
    this.role = const Value.absent(),
    this.targetSurface = const Value.absent(),
    this.stemEn = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.answerLabel = const Value.absent(),
    this.explanationZh = const Value.absent(),
  });
  WordExamQuestionsCompanion.insert({
    this.id = const Value.absent(),
    required String wordKey,
    required int examYear,
    required String section,
    required int questionNo,
    this.role = const Value.absent(),
    required String targetSurface,
    required String stemEn,
    required String optionsJson,
    required String answerLabel,
    this.explanationZh = const Value.absent(),
  })  : wordKey = Value(wordKey),
        examYear = Value(examYear),
        section = Value(section),
        questionNo = Value(questionNo),
        targetSurface = Value(targetSurface),
        stemEn = Value(stemEn),
        optionsJson = Value(optionsJson),
        answerLabel = Value(answerLabel);
  static Insertable<WordExamQuestion> custom({
    Expression<int>? id,
    Expression<String>? wordKey,
    Expression<int>? examYear,
    Expression<String>? section,
    Expression<int>? questionNo,
    Expression<String>? role,
    Expression<String>? targetSurface,
    Expression<String>? stemEn,
    Expression<String>? optionsJson,
    Expression<String>? answerLabel,
    Expression<String>? explanationZh,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (wordKey != null) 'word_key': wordKey,
      if (examYear != null) 'exam_year': examYear,
      if (section != null) 'section': section,
      if (questionNo != null) 'question_no': questionNo,
      if (role != null) 'role': role,
      if (targetSurface != null) 'target_surface': targetSurface,
      if (stemEn != null) 'stem_en': stemEn,
      if (optionsJson != null) 'options_json': optionsJson,
      if (answerLabel != null) 'answer_label': answerLabel,
      if (explanationZh != null) 'explanation_zh': explanationZh,
    });
  }

  WordExamQuestionsCompanion copyWith(
      {Value<int>? id,
      Value<String>? wordKey,
      Value<int>? examYear,
      Value<String>? section,
      Value<int>? questionNo,
      Value<String>? role,
      Value<String>? targetSurface,
      Value<String>? stemEn,
      Value<String>? optionsJson,
      Value<String>? answerLabel,
      Value<String>? explanationZh}) {
    return WordExamQuestionsCompanion(
      id: id ?? this.id,
      wordKey: wordKey ?? this.wordKey,
      examYear: examYear ?? this.examYear,
      section: section ?? this.section,
      questionNo: questionNo ?? this.questionNo,
      role: role ?? this.role,
      targetSurface: targetSurface ?? this.targetSurface,
      stemEn: stemEn ?? this.stemEn,
      optionsJson: optionsJson ?? this.optionsJson,
      answerLabel: answerLabel ?? this.answerLabel,
      explanationZh: explanationZh ?? this.explanationZh,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (wordKey.present) {
      map['word_key'] = Variable<String>(wordKey.value);
    }
    if (examYear.present) {
      map['exam_year'] = Variable<int>(examYear.value);
    }
    if (section.present) {
      map['section'] = Variable<String>(section.value);
    }
    if (questionNo.present) {
      map['question_no'] = Variable<int>(questionNo.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (targetSurface.present) {
      map['target_surface'] = Variable<String>(targetSurface.value);
    }
    if (stemEn.present) {
      map['stem_en'] = Variable<String>(stemEn.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (answerLabel.present) {
      map['answer_label'] = Variable<String>(answerLabel.value);
    }
    if (explanationZh.present) {
      map['explanation_zh'] = Variable<String>(explanationZh.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordExamQuestionsCompanion(')
          ..write('id: $id, ')
          ..write('wordKey: $wordKey, ')
          ..write('examYear: $examYear, ')
          ..write('section: $section, ')
          ..write('questionNo: $questionNo, ')
          ..write('role: $role, ')
          ..write('targetSurface: $targetSurface, ')
          ..write('stemEn: $stemEn, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('answerLabel: $answerLabel, ')
          ..write('explanationZh: $explanationZh')
          ..write(')'))
        .toString();
  }
}

class $WordListsTable extends WordLists
    with TableInfo<$WordListsTable, WordList> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordListsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
      'created_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [id, name, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'word_lists';
  @override
  VerificationContext validateIntegrity(Insertable<WordList> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WordList map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordList(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $WordListsTable createAlias(String alias) {
    return $WordListsTable(attachedDatabase, alias);
  }
}

class WordList extends DataClass implements Insertable<WordList> {
  final String id;
  final String name;
  final int createdAt;
  const WordList(
      {required this.id, required this.name, required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  WordListsCompanion toCompanion(bool nullToAbsent) {
    return WordListsCompanion(
      id: Value(id),
      name: Value(name),
      createdAt: Value(createdAt),
    );
  }

  factory WordList.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordList(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  WordList copyWith({String? id, String? name, int? createdAt}) => WordList(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
      );
  WordList copyWithCompanion(WordListsCompanion data) {
    return WordList(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordList(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordList &&
          other.id == this.id &&
          other.name == this.name &&
          other.createdAt == this.createdAt);
}

class WordListsCompanion extends UpdateCompanion<WordList> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> createdAt;
  final Value<int> rowid;
  const WordListsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WordListsCompanion.insert({
    required String id,
    required String name,
    required int createdAt,
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        name = Value(name),
        createdAt = Value(createdAt);
  static Insertable<WordList> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WordListsCompanion copyWith(
      {Value<String>? id,
      Value<String>? name,
      Value<int>? createdAt,
      Value<int>? rowid}) {
    return WordListsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordListsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WordListItemsTable extends WordListItems
    with TableInfo<$WordListItemsTable, WordListItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WordListItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _listIdMeta = const VerificationMeta('listId');
  @override
  late final GeneratedColumn<String> listId = GeneratedColumn<String>(
      'list_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES word_lists (id) ON DELETE CASCADE'));
  static const VerificationMeta _wordKeyMeta =
      const VerificationMeta('wordKey');
  @override
  late final GeneratedColumn<String> wordKey = GeneratedColumn<String>(
      'word_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _addedAtMeta =
      const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<int> addedAt = GeneratedColumn<int>(
      'added_at', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [listId, wordKey, addedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'word_list_items';
  @override
  VerificationContext validateIntegrity(Insertable<WordListItem> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('list_id')) {
      context.handle(_listIdMeta,
          listId.isAcceptableOrUnknown(data['list_id']!, _listIdMeta));
    } else if (isInserting) {
      context.missing(_listIdMeta);
    }
    if (data.containsKey('word_key')) {
      context.handle(_wordKeyMeta,
          wordKey.isAcceptableOrUnknown(data['word_key']!, _wordKeyMeta));
    } else if (isInserting) {
      context.missing(_wordKeyMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta,
          addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {listId, wordKey};
  @override
  WordListItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WordListItem(
      listId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}list_id'])!,
      wordKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}word_key'])!,
      addedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}added_at'])!,
    );
  }

  @override
  $WordListItemsTable createAlias(String alias) {
    return $WordListItemsTable(attachedDatabase, alias);
  }
}

class WordListItem extends DataClass implements Insertable<WordListItem> {
  final String listId;
  final String wordKey;
  final int addedAt;
  const WordListItem(
      {required this.listId, required this.wordKey, required this.addedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['list_id'] = Variable<String>(listId);
    map['word_key'] = Variable<String>(wordKey);
    map['added_at'] = Variable<int>(addedAt);
    return map;
  }

  WordListItemsCompanion toCompanion(bool nullToAbsent) {
    return WordListItemsCompanion(
      listId: Value(listId),
      wordKey: Value(wordKey),
      addedAt: Value(addedAt),
    );
  }

  factory WordListItem.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WordListItem(
      listId: serializer.fromJson<String>(json['listId']),
      wordKey: serializer.fromJson<String>(json['wordKey']),
      addedAt: serializer.fromJson<int>(json['addedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'listId': serializer.toJson<String>(listId),
      'wordKey': serializer.toJson<String>(wordKey),
      'addedAt': serializer.toJson<int>(addedAt),
    };
  }

  WordListItem copyWith({String? listId, String? wordKey, int? addedAt}) =>
      WordListItem(
        listId: listId ?? this.listId,
        wordKey: wordKey ?? this.wordKey,
        addedAt: addedAt ?? this.addedAt,
      );
  WordListItem copyWithCompanion(WordListItemsCompanion data) {
    return WordListItem(
      listId: data.listId.present ? data.listId.value : this.listId,
      wordKey: data.wordKey.present ? data.wordKey.value : this.wordKey,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WordListItem(')
          ..write('listId: $listId, ')
          ..write('wordKey: $wordKey, ')
          ..write('addedAt: $addedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(listId, wordKey, addedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WordListItem &&
          other.listId == this.listId &&
          other.wordKey == this.wordKey &&
          other.addedAt == this.addedAt);
}

class WordListItemsCompanion extends UpdateCompanion<WordListItem> {
  final Value<String> listId;
  final Value<String> wordKey;
  final Value<int> addedAt;
  final Value<int> rowid;
  const WordListItemsCompanion({
    this.listId = const Value.absent(),
    this.wordKey = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WordListItemsCompanion.insert({
    required String listId,
    required String wordKey,
    required int addedAt,
    this.rowid = const Value.absent(),
  })  : listId = Value(listId),
        wordKey = Value(wordKey),
        addedAt = Value(addedAt);
  static Insertable<WordListItem> custom({
    Expression<String>? listId,
    Expression<String>? wordKey,
    Expression<int>? addedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (listId != null) 'list_id': listId,
      if (wordKey != null) 'word_key': wordKey,
      if (addedAt != null) 'added_at': addedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WordListItemsCompanion copyWith(
      {Value<String>? listId,
      Value<String>? wordKey,
      Value<int>? addedAt,
      Value<int>? rowid}) {
    return WordListItemsCompanion(
      listId: listId ?? this.listId,
      wordKey: wordKey ?? this.wordKey,
      addedAt: addedAt ?? this.addedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (listId.present) {
      map['list_id'] = Variable<String>(listId.value);
    }
    if (wordKey.present) {
      map['word_key'] = Variable<String>(wordKey.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<int>(addedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WordListItemsCompanion(')
          ..write('listId: $listId, ')
          ..write('wordKey: $wordKey, ')
          ..write('addedAt: $addedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $AppMetaTable appMeta = $AppMetaTable(this);
  late final $WordsTable words = $WordsTable(this);
  late final $MorphemesTable morphemes = $MorphemesTable(this);
  late final $WordMorphemesTable wordMorphemes = $WordMorphemesTable(this);
  late final $UserWordProgressTable userWordProgress =
      $UserWordProgressTable(this);
  late final $StudySessionsTable studySessions = $StudySessionsTable(this);
  late final $ReviewLogsTable reviewLogs = $ReviewLogsTable(this);
  late final $WordExamQuestionsTable wordExamQuestions =
      $WordExamQuestionsTable(this);
  late final $WordListsTable wordLists = $WordListsTable(this);
  late final $WordListItemsTable wordListItems = $WordListItemsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        appMeta,
        words,
        morphemes,
        wordMorphemes,
        userWordProgress,
        studySessions,
        reviewLogs,
        wordExamQuestions,
        wordLists,
        wordListItems
      ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules(
        [
          WritePropagation(
            on: TableUpdateQuery.onTableName('words',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('word_morphemes', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('morphemes',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('word_morphemes', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('study_sessions',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('review_logs', kind: UpdateKind.delete),
            ],
          ),
          WritePropagation(
            on: TableUpdateQuery.onTableName('word_lists',
                limitUpdateKind: UpdateKind.delete),
            result: [
              TableUpdate('word_list_items', kind: UpdateKind.delete),
            ],
          ),
        ],
      );
}

typedef $$AppMetaTableCreateCompanionBuilder = AppMetaCompanion Function({
  required String key,
  required String value,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$AppMetaTableUpdateCompanionBuilder = AppMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$AppMetaTableFilterComposer
    extends Composer<_$AppDatabase, $AppMetaTable> {
  $$AppMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$AppMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $AppMetaTable> {
  $$AppMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$AppMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppMetaTable> {
  $$AppMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$AppMetaTableTableManager extends RootTableManager<
    _$AppDatabase,
    $AppMetaTable,
    AppMetaData,
    $$AppMetaTableFilterComposer,
    $$AppMetaTableOrderingComposer,
    $$AppMetaTableAnnotationComposer,
    $$AppMetaTableCreateCompanionBuilder,
    $$AppMetaTableUpdateCompanionBuilder,
    (AppMetaData, BaseReferences<_$AppDatabase, $AppMetaTable, AppMetaData>),
    AppMetaData,
    PrefetchHooks Function()> {
  $$AppMetaTableTableManager(_$AppDatabase db, $AppMetaTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              AppMetaCompanion(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              AppMetaCompanion.insert(
            key: key,
            value: value,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$AppMetaTable, AppMetaData>(table),
                    BaseReferences<_$AppDatabase, $AppMetaTable, AppMetaData>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$AppMetaTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $AppMetaTable,
    AppMetaData,
    $$AppMetaTableFilterComposer,
    $$AppMetaTableOrderingComposer,
    $$AppMetaTableAnnotationComposer,
    $$AppMetaTableCreateCompanionBuilder,
    $$AppMetaTableUpdateCompanionBuilder,
    (AppMetaData, BaseReferences<_$AppDatabase, $AppMetaTable, AppMetaData>),
    AppMetaData,
    PrefetchHooks Function()>;
typedef $$WordsTableCreateCompanionBuilder = WordsCompanion Function({
  Value<int> id,
  required String wordKey,
  required String rawHeadword,
  required String word,
  required String wordLower,
  required String pos,
  required String zhMeaning,
  Value<String?> enDefinition,
  Value<String?> ipa,
  Value<String?> kkPhonetic,
  Value<String?> ttsText,
  Value<int> gsatLevel,
  Value<String?> appendixCategory,
  Value<String> variantsJson,
  Value<String> derivedFormsJson,
  Value<String> inflectionsJson,
  Value<String?> exampleEn,
  Value<String?> exampleZh,
  Value<String?> rootBreakdown,
  Value<String> synonymsJson,
  Value<String?> notes,
  Value<String?> audioUrl,
  Value<int> frequencyRank,
  Value<String> source,
  Value<int> isActive,
  required int createdAt,
  required int updatedAt,
});
typedef $$WordsTableUpdateCompanionBuilder = WordsCompanion Function({
  Value<int> id,
  Value<String> wordKey,
  Value<String> rawHeadword,
  Value<String> word,
  Value<String> wordLower,
  Value<String> pos,
  Value<String> zhMeaning,
  Value<String?> enDefinition,
  Value<String?> ipa,
  Value<String?> kkPhonetic,
  Value<String?> ttsText,
  Value<int> gsatLevel,
  Value<String?> appendixCategory,
  Value<String> variantsJson,
  Value<String> derivedFormsJson,
  Value<String> inflectionsJson,
  Value<String?> exampleEn,
  Value<String?> exampleZh,
  Value<String?> rootBreakdown,
  Value<String> synonymsJson,
  Value<String?> notes,
  Value<String?> audioUrl,
  Value<int> frequencyRank,
  Value<String> source,
  Value<int> isActive,
  Value<int> createdAt,
  Value<int> updatedAt,
});

final class $$WordsTableReferences
    extends BaseReferences<_$AppDatabase, $WordsTable, Word> {
  $$WordsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WordMorphemesTable, List<WordMorpheme>>
      _wordMorphemesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.wordMorphemes,
              aliasName: 'words__id__word_morphemes__word_id');

  $$WordMorphemesTableProcessedTableManager get wordMorphemesRefs {
    final manager = $$WordMorphemesTableTableManager($_db, $_db.wordMorphemes)
        .filter((f) => f.wordId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_wordMorphemesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$WordsTableFilterComposer extends Composer<_$AppDatabase, $WordsTable> {
  $$WordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rawHeadword => $composableBuilder(
      column: $table.rawHeadword, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get word => $composableBuilder(
      column: $table.word, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wordLower => $composableBuilder(
      column: $table.wordLower, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get pos => $composableBuilder(
      column: $table.pos, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get zhMeaning => $composableBuilder(
      column: $table.zhMeaning, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get enDefinition => $composableBuilder(
      column: $table.enDefinition, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ipa => $composableBuilder(
      column: $table.ipa, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kkPhonetic => $composableBuilder(
      column: $table.kkPhonetic, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ttsText => $composableBuilder(
      column: $table.ttsText, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get gsatLevel => $composableBuilder(
      column: $table.gsatLevel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get appendixCategory => $composableBuilder(
      column: $table.appendixCategory,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get variantsJson => $composableBuilder(
      column: $table.variantsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get derivedFormsJson => $composableBuilder(
      column: $table.derivedFormsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get inflectionsJson => $composableBuilder(
      column: $table.inflectionsJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get exampleEn => $composableBuilder(
      column: $table.exampleEn, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get exampleZh => $composableBuilder(
      column: $table.exampleZh, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get rootBreakdown => $composableBuilder(
      column: $table.rootBreakdown, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get synonymsJson => $composableBuilder(
      column: $table.synonymsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get audioUrl => $composableBuilder(
      column: $table.audioUrl, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get frequencyRank => $composableBuilder(
      column: $table.frequencyRank, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> wordMorphemesRefs(
      Expression<bool> Function($$WordMorphemesTableFilterComposer f) f) {
    final $$WordMorphemesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordMorphemes,
        getReferencedColumn: (t) => t.wordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordMorphemesTableFilterComposer(
              $db: $db,
              $table: $db.wordMorphemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$WordsTableOrderingComposer
    extends Composer<_$AppDatabase, $WordsTable> {
  $$WordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rawHeadword => $composableBuilder(
      column: $table.rawHeadword, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get word => $composableBuilder(
      column: $table.word, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wordLower => $composableBuilder(
      column: $table.wordLower, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get pos => $composableBuilder(
      column: $table.pos, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get zhMeaning => $composableBuilder(
      column: $table.zhMeaning, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get enDefinition => $composableBuilder(
      column: $table.enDefinition,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ipa => $composableBuilder(
      column: $table.ipa, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kkPhonetic => $composableBuilder(
      column: $table.kkPhonetic, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ttsText => $composableBuilder(
      column: $table.ttsText, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get gsatLevel => $composableBuilder(
      column: $table.gsatLevel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get appendixCategory => $composableBuilder(
      column: $table.appendixCategory,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get variantsJson => $composableBuilder(
      column: $table.variantsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get derivedFormsJson => $composableBuilder(
      column: $table.derivedFormsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get inflectionsJson => $composableBuilder(
      column: $table.inflectionsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get exampleEn => $composableBuilder(
      column: $table.exampleEn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get exampleZh => $composableBuilder(
      column: $table.exampleZh, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get rootBreakdown => $composableBuilder(
      column: $table.rootBreakdown,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get synonymsJson => $composableBuilder(
      column: $table.synonymsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get audioUrl => $composableBuilder(
      column: $table.audioUrl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get frequencyRank => $composableBuilder(
      column: $table.frequencyRank,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isActive => $composableBuilder(
      column: $table.isActive, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$WordsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordsTable> {
  $$WordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wordKey =>
      $composableBuilder(column: $table.wordKey, builder: (column) => column);

  GeneratedColumn<String> get rawHeadword => $composableBuilder(
      column: $table.rawHeadword, builder: (column) => column);

  GeneratedColumn<String> get word =>
      $composableBuilder(column: $table.word, builder: (column) => column);

  GeneratedColumn<String> get wordLower =>
      $composableBuilder(column: $table.wordLower, builder: (column) => column);

  GeneratedColumn<String> get pos =>
      $composableBuilder(column: $table.pos, builder: (column) => column);

  GeneratedColumn<String> get zhMeaning =>
      $composableBuilder(column: $table.zhMeaning, builder: (column) => column);

  GeneratedColumn<String> get enDefinition => $composableBuilder(
      column: $table.enDefinition, builder: (column) => column);

  GeneratedColumn<String> get ipa =>
      $composableBuilder(column: $table.ipa, builder: (column) => column);

  GeneratedColumn<String> get kkPhonetic => $composableBuilder(
      column: $table.kkPhonetic, builder: (column) => column);

  GeneratedColumn<String> get ttsText =>
      $composableBuilder(column: $table.ttsText, builder: (column) => column);

  GeneratedColumn<int> get gsatLevel =>
      $composableBuilder(column: $table.gsatLevel, builder: (column) => column);

  GeneratedColumn<String> get appendixCategory => $composableBuilder(
      column: $table.appendixCategory, builder: (column) => column);

  GeneratedColumn<String> get variantsJson => $composableBuilder(
      column: $table.variantsJson, builder: (column) => column);

  GeneratedColumn<String> get derivedFormsJson => $composableBuilder(
      column: $table.derivedFormsJson, builder: (column) => column);

  GeneratedColumn<String> get inflectionsJson => $composableBuilder(
      column: $table.inflectionsJson, builder: (column) => column);

  GeneratedColumn<String> get exampleEn =>
      $composableBuilder(column: $table.exampleEn, builder: (column) => column);

  GeneratedColumn<String> get exampleZh =>
      $composableBuilder(column: $table.exampleZh, builder: (column) => column);

  GeneratedColumn<String> get rootBreakdown => $composableBuilder(
      column: $table.rootBreakdown, builder: (column) => column);

  GeneratedColumn<String> get synonymsJson => $composableBuilder(
      column: $table.synonymsJson, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get audioUrl =>
      $composableBuilder(column: $table.audioUrl, builder: (column) => column);

  GeneratedColumn<int> get frequencyRank => $composableBuilder(
      column: $table.frequencyRank, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> wordMorphemesRefs<T extends Object>(
      Expression<T> Function($$WordMorphemesTableAnnotationComposer a) f) {
    final $$WordMorphemesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordMorphemes,
        getReferencedColumn: (t) => t.wordId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordMorphemesTableAnnotationComposer(
              $db: $db,
              $table: $db.wordMorphemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$WordsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WordsTable,
    Word,
    $$WordsTableFilterComposer,
    $$WordsTableOrderingComposer,
    $$WordsTableAnnotationComposer,
    $$WordsTableCreateCompanionBuilder,
    $$WordsTableUpdateCompanionBuilder,
    (Word, $$WordsTableReferences),
    Word,
    PrefetchHooks Function({bool wordMorphemesRefs})> {
  $$WordsTableTableManager(_$AppDatabase db, $WordsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> wordKey = const Value.absent(),
            Value<String> rawHeadword = const Value.absent(),
            Value<String> word = const Value.absent(),
            Value<String> wordLower = const Value.absent(),
            Value<String> pos = const Value.absent(),
            Value<String> zhMeaning = const Value.absent(),
            Value<String?> enDefinition = const Value.absent(),
            Value<String?> ipa = const Value.absent(),
            Value<String?> kkPhonetic = const Value.absent(),
            Value<String?> ttsText = const Value.absent(),
            Value<int> gsatLevel = const Value.absent(),
            Value<String?> appendixCategory = const Value.absent(),
            Value<String> variantsJson = const Value.absent(),
            Value<String> derivedFormsJson = const Value.absent(),
            Value<String> inflectionsJson = const Value.absent(),
            Value<String?> exampleEn = const Value.absent(),
            Value<String?> exampleZh = const Value.absent(),
            Value<String?> rootBreakdown = const Value.absent(),
            Value<String> synonymsJson = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> audioUrl = const Value.absent(),
            Value<int> frequencyRank = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> isActive = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
          }) =>
              WordsCompanion(
            id: id,
            wordKey: wordKey,
            rawHeadword: rawHeadword,
            word: word,
            wordLower: wordLower,
            pos: pos,
            zhMeaning: zhMeaning,
            enDefinition: enDefinition,
            ipa: ipa,
            kkPhonetic: kkPhonetic,
            ttsText: ttsText,
            gsatLevel: gsatLevel,
            appendixCategory: appendixCategory,
            variantsJson: variantsJson,
            derivedFormsJson: derivedFormsJson,
            inflectionsJson: inflectionsJson,
            exampleEn: exampleEn,
            exampleZh: exampleZh,
            rootBreakdown: rootBreakdown,
            synonymsJson: synonymsJson,
            notes: notes,
            audioUrl: audioUrl,
            frequencyRank: frequencyRank,
            source: source,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String wordKey,
            required String rawHeadword,
            required String word,
            required String wordLower,
            required String pos,
            required String zhMeaning,
            Value<String?> enDefinition = const Value.absent(),
            Value<String?> ipa = const Value.absent(),
            Value<String?> kkPhonetic = const Value.absent(),
            Value<String?> ttsText = const Value.absent(),
            Value<int> gsatLevel = const Value.absent(),
            Value<String?> appendixCategory = const Value.absent(),
            Value<String> variantsJson = const Value.absent(),
            Value<String> derivedFormsJson = const Value.absent(),
            Value<String> inflectionsJson = const Value.absent(),
            Value<String?> exampleEn = const Value.absent(),
            Value<String?> exampleZh = const Value.absent(),
            Value<String?> rootBreakdown = const Value.absent(),
            Value<String> synonymsJson = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> audioUrl = const Value.absent(),
            Value<int> frequencyRank = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> isActive = const Value.absent(),
            required int createdAt,
            required int updatedAt,
          }) =>
              WordsCompanion.insert(
            id: id,
            wordKey: wordKey,
            rawHeadword: rawHeadword,
            word: word,
            wordLower: wordLower,
            pos: pos,
            zhMeaning: zhMeaning,
            enDefinition: enDefinition,
            ipa: ipa,
            kkPhonetic: kkPhonetic,
            ttsText: ttsText,
            gsatLevel: gsatLevel,
            appendixCategory: appendixCategory,
            variantsJson: variantsJson,
            derivedFormsJson: derivedFormsJson,
            inflectionsJson: inflectionsJson,
            exampleEn: exampleEn,
            exampleZh: exampleZh,
            rootBreakdown: rootBreakdown,
            synonymsJson: synonymsJson,
            notes: notes,
            audioUrl: audioUrl,
            frequencyRank: frequencyRank,
            source: source,
            isActive: isActive,
            createdAt: createdAt,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$WordsTable, Word>(table),
                    $$WordsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({wordMorphemesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (wordMorphemesRefs) db.wordMorphemes
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (wordMorphemesRefs)
                    await $_getPrefetchedDataByColumns<Word, $WordsTable,
                            WordMorpheme, $WordMorphemesTable>(
                        currentTable: table,
                        referencedTable:
                            $$WordsTableReferences._wordMorphemesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$WordsTableReferences(db, table, p0)
                                .wordMorphemesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'word_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$WordsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WordsTable,
    Word,
    $$WordsTableFilterComposer,
    $$WordsTableOrderingComposer,
    $$WordsTableAnnotationComposer,
    $$WordsTableCreateCompanionBuilder,
    $$WordsTableUpdateCompanionBuilder,
    (Word, $$WordsTableReferences),
    Word,
    PrefetchHooks Function({bool wordMorphemesRefs})>;
typedef $$MorphemesTableCreateCompanionBuilder = MorphemesCompanion Function({
  Value<int> id,
  required String morphemeKey,
  required String type,
  required String canonicalForm,
  Value<String> variantsJson,
  required String meaningZh,
  Value<String?> meaningEn,
  Value<String?> origin,
  Value<String?> memoryTip,
  Value<int> wordCount,
});
typedef $$MorphemesTableUpdateCompanionBuilder = MorphemesCompanion Function({
  Value<int> id,
  Value<String> morphemeKey,
  Value<String> type,
  Value<String> canonicalForm,
  Value<String> variantsJson,
  Value<String> meaningZh,
  Value<String?> meaningEn,
  Value<String?> origin,
  Value<String?> memoryTip,
  Value<int> wordCount,
});

final class $$MorphemesTableReferences
    extends BaseReferences<_$AppDatabase, $MorphemesTable, Morpheme> {
  $$MorphemesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WordMorphemesTable, List<WordMorpheme>>
      _wordMorphemesRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.wordMorphemes,
              aliasName: 'morphemes__id__word_morphemes__morpheme_id');

  $$WordMorphemesTableProcessedTableManager get wordMorphemesRefs {
    final manager = $$WordMorphemesTableTableManager($_db, $_db.wordMorphemes)
        .filter((f) => f.morphemeId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_wordMorphemesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$MorphemesTableFilterComposer
    extends Composer<_$AppDatabase, $MorphemesTable> {
  $$MorphemesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get morphemeKey => $composableBuilder(
      column: $table.morphemeKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get canonicalForm => $composableBuilder(
      column: $table.canonicalForm, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get variantsJson => $composableBuilder(
      column: $table.variantsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get meaningZh => $composableBuilder(
      column: $table.meaningZh, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get meaningEn => $composableBuilder(
      column: $table.meaningEn, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get origin => $composableBuilder(
      column: $table.origin, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get memoryTip => $composableBuilder(
      column: $table.memoryTip, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get wordCount => $composableBuilder(
      column: $table.wordCount, builder: (column) => ColumnFilters(column));

  Expression<bool> wordMorphemesRefs(
      Expression<bool> Function($$WordMorphemesTableFilterComposer f) f) {
    final $$WordMorphemesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordMorphemes,
        getReferencedColumn: (t) => t.morphemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordMorphemesTableFilterComposer(
              $db: $db,
              $table: $db.wordMorphemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$MorphemesTableOrderingComposer
    extends Composer<_$AppDatabase, $MorphemesTable> {
  $$MorphemesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get morphemeKey => $composableBuilder(
      column: $table.morphemeKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get canonicalForm => $composableBuilder(
      column: $table.canonicalForm,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get variantsJson => $composableBuilder(
      column: $table.variantsJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get meaningZh => $composableBuilder(
      column: $table.meaningZh, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get meaningEn => $composableBuilder(
      column: $table.meaningEn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get origin => $composableBuilder(
      column: $table.origin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get memoryTip => $composableBuilder(
      column: $table.memoryTip, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get wordCount => $composableBuilder(
      column: $table.wordCount, builder: (column) => ColumnOrderings(column));
}

class $$MorphemesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MorphemesTable> {
  $$MorphemesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get morphemeKey => $composableBuilder(
      column: $table.morphemeKey, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get canonicalForm => $composableBuilder(
      column: $table.canonicalForm, builder: (column) => column);

  GeneratedColumn<String> get variantsJson => $composableBuilder(
      column: $table.variantsJson, builder: (column) => column);

  GeneratedColumn<String> get meaningZh =>
      $composableBuilder(column: $table.meaningZh, builder: (column) => column);

  GeneratedColumn<String> get meaningEn =>
      $composableBuilder(column: $table.meaningEn, builder: (column) => column);

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get memoryTip =>
      $composableBuilder(column: $table.memoryTip, builder: (column) => column);

  GeneratedColumn<int> get wordCount =>
      $composableBuilder(column: $table.wordCount, builder: (column) => column);

  Expression<T> wordMorphemesRefs<T extends Object>(
      Expression<T> Function($$WordMorphemesTableAnnotationComposer a) f) {
    final $$WordMorphemesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordMorphemes,
        getReferencedColumn: (t) => t.morphemeId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordMorphemesTableAnnotationComposer(
              $db: $db,
              $table: $db.wordMorphemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$MorphemesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $MorphemesTable,
    Morpheme,
    $$MorphemesTableFilterComposer,
    $$MorphemesTableOrderingComposer,
    $$MorphemesTableAnnotationComposer,
    $$MorphemesTableCreateCompanionBuilder,
    $$MorphemesTableUpdateCompanionBuilder,
    (Morpheme, $$MorphemesTableReferences),
    Morpheme,
    PrefetchHooks Function({bool wordMorphemesRefs})> {
  $$MorphemesTableTableManager(_$AppDatabase db, $MorphemesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MorphemesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MorphemesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MorphemesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> morphemeKey = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String> canonicalForm = const Value.absent(),
            Value<String> variantsJson = const Value.absent(),
            Value<String> meaningZh = const Value.absent(),
            Value<String?> meaningEn = const Value.absent(),
            Value<String?> origin = const Value.absent(),
            Value<String?> memoryTip = const Value.absent(),
            Value<int> wordCount = const Value.absent(),
          }) =>
              MorphemesCompanion(
            id: id,
            morphemeKey: morphemeKey,
            type: type,
            canonicalForm: canonicalForm,
            variantsJson: variantsJson,
            meaningZh: meaningZh,
            meaningEn: meaningEn,
            origin: origin,
            memoryTip: memoryTip,
            wordCount: wordCount,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String morphemeKey,
            required String type,
            required String canonicalForm,
            Value<String> variantsJson = const Value.absent(),
            required String meaningZh,
            Value<String?> meaningEn = const Value.absent(),
            Value<String?> origin = const Value.absent(),
            Value<String?> memoryTip = const Value.absent(),
            Value<int> wordCount = const Value.absent(),
          }) =>
              MorphemesCompanion.insert(
            id: id,
            morphemeKey: morphemeKey,
            type: type,
            canonicalForm: canonicalForm,
            variantsJson: variantsJson,
            meaningZh: meaningZh,
            meaningEn: meaningEn,
            origin: origin,
            memoryTip: memoryTip,
            wordCount: wordCount,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$MorphemesTable, Morpheme>(table),
                    $$MorphemesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({wordMorphemesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (wordMorphemesRefs) db.wordMorphemes
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (wordMorphemesRefs)
                    await $_getPrefetchedDataByColumns<Morpheme,
                            $MorphemesTable, WordMorpheme, $WordMorphemesTable>(
                        currentTable: table,
                        referencedTable: $$MorphemesTableReferences
                            ._wordMorphemesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$MorphemesTableReferences(db, table, p0)
                                .wordMorphemesRefs,
                        currentColumn: 'id',
                        referencedColumn: 'morpheme_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$MorphemesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $MorphemesTable,
    Morpheme,
    $$MorphemesTableFilterComposer,
    $$MorphemesTableOrderingComposer,
    $$MorphemesTableAnnotationComposer,
    $$MorphemesTableCreateCompanionBuilder,
    $$MorphemesTableUpdateCompanionBuilder,
    (Morpheme, $$MorphemesTableReferences),
    Morpheme,
    PrefetchHooks Function({bool wordMorphemesRefs})>;
typedef $$WordMorphemesTableCreateCompanionBuilder = WordMorphemesCompanion
    Function({
  required int wordId,
  required int morphemeId,
  required int orderIndex,
  required String matchedSurface,
  Value<int?> spanStart,
  Value<int?> spanEnd,
  Value<int> rowid,
});
typedef $$WordMorphemesTableUpdateCompanionBuilder = WordMorphemesCompanion
    Function({
  Value<int> wordId,
  Value<int> morphemeId,
  Value<int> orderIndex,
  Value<String> matchedSurface,
  Value<int?> spanStart,
  Value<int?> spanEnd,
  Value<int> rowid,
});

final class $$WordMorphemesTableReferences
    extends BaseReferences<_$AppDatabase, $WordMorphemesTable, WordMorpheme> {
  $$WordMorphemesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $WordsTable _wordIdTable(_$AppDatabase db) =>
      db.words.createAlias('word_morphemes__word_id__words__id');

  $$WordsTableProcessedTableManager get wordId {
    final $_column = $_itemColumn<int>('word_id')!;

    final manager = $$WordsTableTableManager($_db, $_db.words)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_wordIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }

  static $MorphemesTable _morphemeIdTable(_$AppDatabase db) =>
      db.morphemes.createAlias('word_morphemes__morpheme_id__morphemes__id');

  $$MorphemesTableProcessedTableManager get morphemeId {
    final $_column = $_itemColumn<int>('morpheme_id')!;

    final manager = $$MorphemesTableTableManager($_db, $_db.morphemes)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_morphemeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WordMorphemesTableFilterComposer
    extends Composer<_$AppDatabase, $WordMorphemesTable> {
  $$WordMorphemesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get matchedSurface => $composableBuilder(
      column: $table.matchedSurface,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get spanStart => $composableBuilder(
      column: $table.spanStart, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get spanEnd => $composableBuilder(
      column: $table.spanEnd, builder: (column) => ColumnFilters(column));

  $$WordsTableFilterComposer get wordId {
    final $$WordsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordId,
        referencedTable: $db.words,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordsTableFilterComposer(
              $db: $db,
              $table: $db.words,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$MorphemesTableFilterComposer get morphemeId {
    final $$MorphemesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.morphemeId,
        referencedTable: $db.morphemes,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MorphemesTableFilterComposer(
              $db: $db,
              $table: $db.morphemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$WordMorphemesTableOrderingComposer
    extends Composer<_$AppDatabase, $WordMorphemesTable> {
  $$WordMorphemesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get matchedSurface => $composableBuilder(
      column: $table.matchedSurface,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get spanStart => $composableBuilder(
      column: $table.spanStart, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get spanEnd => $composableBuilder(
      column: $table.spanEnd, builder: (column) => ColumnOrderings(column));

  $$WordsTableOrderingComposer get wordId {
    final $$WordsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordId,
        referencedTable: $db.words,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordsTableOrderingComposer(
              $db: $db,
              $table: $db.words,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$MorphemesTableOrderingComposer get morphemeId {
    final $$MorphemesTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.morphemeId,
        referencedTable: $db.morphemes,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MorphemesTableOrderingComposer(
              $db: $db,
              $table: $db.morphemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$WordMorphemesTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordMorphemesTable> {
  $$WordMorphemesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get orderIndex => $composableBuilder(
      column: $table.orderIndex, builder: (column) => column);

  GeneratedColumn<String> get matchedSurface => $composableBuilder(
      column: $table.matchedSurface, builder: (column) => column);

  GeneratedColumn<int> get spanStart =>
      $composableBuilder(column: $table.spanStart, builder: (column) => column);

  GeneratedColumn<int> get spanEnd =>
      $composableBuilder(column: $table.spanEnd, builder: (column) => column);

  $$WordsTableAnnotationComposer get wordId {
    final $$WordsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.wordId,
        referencedTable: $db.words,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordsTableAnnotationComposer(
              $db: $db,
              $table: $db.words,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }

  $$MorphemesTableAnnotationComposer get morphemeId {
    final $$MorphemesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.morphemeId,
        referencedTable: $db.morphemes,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$MorphemesTableAnnotationComposer(
              $db: $db,
              $table: $db.morphemes,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$WordMorphemesTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WordMorphemesTable,
    WordMorpheme,
    $$WordMorphemesTableFilterComposer,
    $$WordMorphemesTableOrderingComposer,
    $$WordMorphemesTableAnnotationComposer,
    $$WordMorphemesTableCreateCompanionBuilder,
    $$WordMorphemesTableUpdateCompanionBuilder,
    (WordMorpheme, $$WordMorphemesTableReferences),
    WordMorpheme,
    PrefetchHooks Function({bool wordId, bool morphemeId})> {
  $$WordMorphemesTableTableManager(_$AppDatabase db, $WordMorphemesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordMorphemesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordMorphemesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordMorphemesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> wordId = const Value.absent(),
            Value<int> morphemeId = const Value.absent(),
            Value<int> orderIndex = const Value.absent(),
            Value<String> matchedSurface = const Value.absent(),
            Value<int?> spanStart = const Value.absent(),
            Value<int?> spanEnd = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WordMorphemesCompanion(
            wordId: wordId,
            morphemeId: morphemeId,
            orderIndex: orderIndex,
            matchedSurface: matchedSurface,
            spanStart: spanStart,
            spanEnd: spanEnd,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required int wordId,
            required int morphemeId,
            required int orderIndex,
            required String matchedSurface,
            Value<int?> spanStart = const Value.absent(),
            Value<int?> spanEnd = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WordMorphemesCompanion.insert(
            wordId: wordId,
            morphemeId: morphemeId,
            orderIndex: orderIndex,
            matchedSurface: matchedSurface,
            spanStart: spanStart,
            spanEnd: spanEnd,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$WordMorphemesTable, WordMorpheme>(table),
                    $$WordMorphemesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({wordId = false, morphemeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (wordId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.wordId,
                    referencedTable:
                        $$WordMorphemesTableReferences._wordIdTable(db),
                    referencedColumn:
                        $$WordMorphemesTableReferences._wordIdTable(db).id,
                  ) as T;
                }
                if (morphemeId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.morphemeId,
                    referencedTable:
                        $$WordMorphemesTableReferences._morphemeIdTable(db),
                    referencedColumn:
                        $$WordMorphemesTableReferences._morphemeIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$WordMorphemesTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WordMorphemesTable,
    WordMorpheme,
    $$WordMorphemesTableFilterComposer,
    $$WordMorphemesTableOrderingComposer,
    $$WordMorphemesTableAnnotationComposer,
    $$WordMorphemesTableCreateCompanionBuilder,
    $$WordMorphemesTableUpdateCompanionBuilder,
    (WordMorpheme, $$WordMorphemesTableReferences),
    WordMorpheme,
    PrefetchHooks Function({bool wordId, bool morphemeId})>;
typedef $$UserWordProgressTableCreateCompanionBuilder
    = UserWordProgressCompanion Function({
  required String wordKey,
  Value<String> status,
  Value<int> isStarred,
  Value<int> knownCount,
  Value<int> unknownCount,
  Value<int> consecutiveKnown,
  Value<int> fsrsState,
  Value<int?> fsrsStep,
  Value<double?> stability,
  Value<double?> difficulty,
  Value<int> elapsedDays,
  Value<int> scheduledDays,
  Value<int> reps,
  Value<int> lapses,
  Value<int?> dueAt,
  Value<int?> lastReviewedAt,
  Value<int?> learnedAt,
  Value<int?> starredAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$UserWordProgressTableUpdateCompanionBuilder
    = UserWordProgressCompanion Function({
  Value<String> wordKey,
  Value<String> status,
  Value<int> isStarred,
  Value<int> knownCount,
  Value<int> unknownCount,
  Value<int> consecutiveKnown,
  Value<int> fsrsState,
  Value<int?> fsrsStep,
  Value<double?> stability,
  Value<double?> difficulty,
  Value<int> elapsedDays,
  Value<int> scheduledDays,
  Value<int> reps,
  Value<int> lapses,
  Value<int?> dueAt,
  Value<int?> lastReviewedAt,
  Value<int?> learnedAt,
  Value<int?> starredAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$UserWordProgressTableFilterComposer
    extends Composer<_$AppDatabase, $UserWordProgressTable> {
  $$UserWordProgressTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isStarred => $composableBuilder(
      column: $table.isStarred, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get knownCount => $composableBuilder(
      column: $table.knownCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unknownCount => $composableBuilder(
      column: $table.unknownCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get consecutiveKnown => $composableBuilder(
      column: $table.consecutiveKnown,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fsrsState => $composableBuilder(
      column: $table.fsrsState, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fsrsStep => $composableBuilder(
      column: $table.fsrsStep, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get stability => $composableBuilder(
      column: $table.stability, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get difficulty => $composableBuilder(
      column: $table.difficulty, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get elapsedDays => $composableBuilder(
      column: $table.elapsedDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scheduledDays => $composableBuilder(
      column: $table.scheduledDays, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reps => $composableBuilder(
      column: $table.reps, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lapses => $composableBuilder(
      column: $table.lapses, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dueAt => $composableBuilder(
      column: $table.dueAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastReviewedAt => $composableBuilder(
      column: $table.lastReviewedAt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get learnedAt => $composableBuilder(
      column: $table.learnedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get starredAt => $composableBuilder(
      column: $table.starredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$UserWordProgressTableOrderingComposer
    extends Composer<_$AppDatabase, $UserWordProgressTable> {
  $$UserWordProgressTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isStarred => $composableBuilder(
      column: $table.isStarred, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get knownCount => $composableBuilder(
      column: $table.knownCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unknownCount => $composableBuilder(
      column: $table.unknownCount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get consecutiveKnown => $composableBuilder(
      column: $table.consecutiveKnown,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fsrsState => $composableBuilder(
      column: $table.fsrsState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fsrsStep => $composableBuilder(
      column: $table.fsrsStep, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get stability => $composableBuilder(
      column: $table.stability, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get difficulty => $composableBuilder(
      column: $table.difficulty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get elapsedDays => $composableBuilder(
      column: $table.elapsedDays, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scheduledDays => $composableBuilder(
      column: $table.scheduledDays,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reps => $composableBuilder(
      column: $table.reps, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lapses => $composableBuilder(
      column: $table.lapses, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dueAt => $composableBuilder(
      column: $table.dueAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastReviewedAt => $composableBuilder(
      column: $table.lastReviewedAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get learnedAt => $composableBuilder(
      column: $table.learnedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get starredAt => $composableBuilder(
      column: $table.starredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$UserWordProgressTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserWordProgressTable> {
  $$UserWordProgressTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get wordKey =>
      $composableBuilder(column: $table.wordKey, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get isStarred =>
      $composableBuilder(column: $table.isStarred, builder: (column) => column);

  GeneratedColumn<int> get knownCount => $composableBuilder(
      column: $table.knownCount, builder: (column) => column);

  GeneratedColumn<int> get unknownCount => $composableBuilder(
      column: $table.unknownCount, builder: (column) => column);

  GeneratedColumn<int> get consecutiveKnown => $composableBuilder(
      column: $table.consecutiveKnown, builder: (column) => column);

  GeneratedColumn<int> get fsrsState =>
      $composableBuilder(column: $table.fsrsState, builder: (column) => column);

  GeneratedColumn<int> get fsrsStep =>
      $composableBuilder(column: $table.fsrsStep, builder: (column) => column);

  GeneratedColumn<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => column);

  GeneratedColumn<double> get difficulty => $composableBuilder(
      column: $table.difficulty, builder: (column) => column);

  GeneratedColumn<int> get elapsedDays => $composableBuilder(
      column: $table.elapsedDays, builder: (column) => column);

  GeneratedColumn<int> get scheduledDays => $composableBuilder(
      column: $table.scheduledDays, builder: (column) => column);

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<int> get lapses =>
      $composableBuilder(column: $table.lapses, builder: (column) => column);

  GeneratedColumn<int> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<int> get lastReviewedAt => $composableBuilder(
      column: $table.lastReviewedAt, builder: (column) => column);

  GeneratedColumn<int> get learnedAt =>
      $composableBuilder(column: $table.learnedAt, builder: (column) => column);

  GeneratedColumn<int> get starredAt =>
      $composableBuilder(column: $table.starredAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$UserWordProgressTableTableManager extends RootTableManager<
    _$AppDatabase,
    $UserWordProgressTable,
    UserWordProgressData,
    $$UserWordProgressTableFilterComposer,
    $$UserWordProgressTableOrderingComposer,
    $$UserWordProgressTableAnnotationComposer,
    $$UserWordProgressTableCreateCompanionBuilder,
    $$UserWordProgressTableUpdateCompanionBuilder,
    (
      UserWordProgressData,
      BaseReferences<_$AppDatabase, $UserWordProgressTable,
          UserWordProgressData>
    ),
    UserWordProgressData,
    PrefetchHooks Function()> {
  $$UserWordProgressTableTableManager(
      _$AppDatabase db, $UserWordProgressTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserWordProgressTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserWordProgressTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserWordProgressTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> wordKey = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<int> isStarred = const Value.absent(),
            Value<int> knownCount = const Value.absent(),
            Value<int> unknownCount = const Value.absent(),
            Value<int> consecutiveKnown = const Value.absent(),
            Value<int> fsrsState = const Value.absent(),
            Value<int?> fsrsStep = const Value.absent(),
            Value<double?> stability = const Value.absent(),
            Value<double?> difficulty = const Value.absent(),
            Value<int> elapsedDays = const Value.absent(),
            Value<int> scheduledDays = const Value.absent(),
            Value<int> reps = const Value.absent(),
            Value<int> lapses = const Value.absent(),
            Value<int?> dueAt = const Value.absent(),
            Value<int?> lastReviewedAt = const Value.absent(),
            Value<int?> learnedAt = const Value.absent(),
            Value<int?> starredAt = const Value.absent(),
            Value<int> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              UserWordProgressCompanion(
            wordKey: wordKey,
            status: status,
            isStarred: isStarred,
            knownCount: knownCount,
            unknownCount: unknownCount,
            consecutiveKnown: consecutiveKnown,
            fsrsState: fsrsState,
            fsrsStep: fsrsStep,
            stability: stability,
            difficulty: difficulty,
            elapsedDays: elapsedDays,
            scheduledDays: scheduledDays,
            reps: reps,
            lapses: lapses,
            dueAt: dueAt,
            lastReviewedAt: lastReviewedAt,
            learnedAt: learnedAt,
            starredAt: starredAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String wordKey,
            Value<String> status = const Value.absent(),
            Value<int> isStarred = const Value.absent(),
            Value<int> knownCount = const Value.absent(),
            Value<int> unknownCount = const Value.absent(),
            Value<int> consecutiveKnown = const Value.absent(),
            Value<int> fsrsState = const Value.absent(),
            Value<int?> fsrsStep = const Value.absent(),
            Value<double?> stability = const Value.absent(),
            Value<double?> difficulty = const Value.absent(),
            Value<int> elapsedDays = const Value.absent(),
            Value<int> scheduledDays = const Value.absent(),
            Value<int> reps = const Value.absent(),
            Value<int> lapses = const Value.absent(),
            Value<int?> dueAt = const Value.absent(),
            Value<int?> lastReviewedAt = const Value.absent(),
            Value<int?> learnedAt = const Value.absent(),
            Value<int?> starredAt = const Value.absent(),
            required int updatedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              UserWordProgressCompanion.insert(
            wordKey: wordKey,
            status: status,
            isStarred: isStarred,
            knownCount: knownCount,
            unknownCount: unknownCount,
            consecutiveKnown: consecutiveKnown,
            fsrsState: fsrsState,
            fsrsStep: fsrsStep,
            stability: stability,
            difficulty: difficulty,
            elapsedDays: elapsedDays,
            scheduledDays: scheduledDays,
            reps: reps,
            lapses: lapses,
            dueAt: dueAt,
            lastReviewedAt: lastReviewedAt,
            learnedAt: learnedAt,
            starredAt: starredAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$UserWordProgressTable, UserWordProgressData>(
                        table),
                    BaseReferences<_$AppDatabase, $UserWordProgressTable,
                        UserWordProgressData>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$UserWordProgressTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $UserWordProgressTable,
    UserWordProgressData,
    $$UserWordProgressTableFilterComposer,
    $$UserWordProgressTableOrderingComposer,
    $$UserWordProgressTableAnnotationComposer,
    $$UserWordProgressTableCreateCompanionBuilder,
    $$UserWordProgressTableUpdateCompanionBuilder,
    (
      UserWordProgressData,
      BaseReferences<_$AppDatabase, $UserWordProgressTable,
          UserWordProgressData>
    ),
    UserWordProgressData,
    PrefetchHooks Function()>;
typedef $$StudySessionsTableCreateCompanionBuilder = StudySessionsCompanion
    Function({
  required String id,
  required String deckType,
  Value<String> deckFilterJson,
  required int startedAt,
  Value<int?> endedAt,
  Value<int> totalCards,
  Value<int> knownSwipes,
  Value<int> unknownSwipes,
  Value<int> requeuedMastered,
  Value<int> durationMs,
  Value<int> rowid,
});
typedef $$StudySessionsTableUpdateCompanionBuilder = StudySessionsCompanion
    Function({
  Value<String> id,
  Value<String> deckType,
  Value<String> deckFilterJson,
  Value<int> startedAt,
  Value<int?> endedAt,
  Value<int> totalCards,
  Value<int> knownSwipes,
  Value<int> unknownSwipes,
  Value<int> requeuedMastered,
  Value<int> durationMs,
  Value<int> rowid,
});

final class $$StudySessionsTableReferences
    extends BaseReferences<_$AppDatabase, $StudySessionsTable, StudySession> {
  $$StudySessionsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ReviewLogsTable, List<ReviewLog>>
      _reviewLogsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.reviewLogs,
              aliasName: 'study_sessions__id__review_logs__session_id');

  $$ReviewLogsTableProcessedTableManager get reviewLogsRefs {
    final manager = $$ReviewLogsTableTableManager($_db, $_db.reviewLogs)
        .filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_reviewLogsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$StudySessionsTableFilterComposer
    extends Composer<_$AppDatabase, $StudySessionsTable> {
  $$StudySessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deckType => $composableBuilder(
      column: $table.deckType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deckFilterJson => $composableBuilder(
      column: $table.deckFilterJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalCards => $composableBuilder(
      column: $table.totalCards, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get knownSwipes => $composableBuilder(
      column: $table.knownSwipes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unknownSwipes => $composableBuilder(
      column: $table.unknownSwipes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get requeuedMastered => $composableBuilder(
      column: $table.requeuedMastered,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnFilters(column));

  Expression<bool> reviewLogsRefs(
      Expression<bool> Function($$ReviewLogsTableFilterComposer f) f) {
    final $$ReviewLogsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.reviewLogs,
        getReferencedColumn: (t) => t.sessionId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ReviewLogsTableFilterComposer(
              $db: $db,
              $table: $db.reviewLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$StudySessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $StudySessionsTable> {
  $$StudySessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deckType => $composableBuilder(
      column: $table.deckType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deckFilterJson => $composableBuilder(
      column: $table.deckFilterJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startedAt => $composableBuilder(
      column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get endedAt => $composableBuilder(
      column: $table.endedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalCards => $composableBuilder(
      column: $table.totalCards, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get knownSwipes => $composableBuilder(
      column: $table.knownSwipes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unknownSwipes => $composableBuilder(
      column: $table.unknownSwipes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get requeuedMastered => $composableBuilder(
      column: $table.requeuedMastered,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => ColumnOrderings(column));
}

class $$StudySessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StudySessionsTable> {
  $$StudySessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get deckType =>
      $composableBuilder(column: $table.deckType, builder: (column) => column);

  GeneratedColumn<String> get deckFilterJson => $composableBuilder(
      column: $table.deckFilterJson, builder: (column) => column);

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<int> get totalCards => $composableBuilder(
      column: $table.totalCards, builder: (column) => column);

  GeneratedColumn<int> get knownSwipes => $composableBuilder(
      column: $table.knownSwipes, builder: (column) => column);

  GeneratedColumn<int> get unknownSwipes => $composableBuilder(
      column: $table.unknownSwipes, builder: (column) => column);

  GeneratedColumn<int> get requeuedMastered => $composableBuilder(
      column: $table.requeuedMastered, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
      column: $table.durationMs, builder: (column) => column);

  Expression<T> reviewLogsRefs<T extends Object>(
      Expression<T> Function($$ReviewLogsTableAnnotationComposer a) f) {
    final $$ReviewLogsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.reviewLogs,
        getReferencedColumn: (t) => t.sessionId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$ReviewLogsTableAnnotationComposer(
              $db: $db,
              $table: $db.reviewLogs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$StudySessionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $StudySessionsTable,
    StudySession,
    $$StudySessionsTableFilterComposer,
    $$StudySessionsTableOrderingComposer,
    $$StudySessionsTableAnnotationComposer,
    $$StudySessionsTableCreateCompanionBuilder,
    $$StudySessionsTableUpdateCompanionBuilder,
    (StudySession, $$StudySessionsTableReferences),
    StudySession,
    PrefetchHooks Function({bool reviewLogsRefs})> {
  $$StudySessionsTableTableManager(_$AppDatabase db, $StudySessionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StudySessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StudySessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StudySessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> deckType = const Value.absent(),
            Value<String> deckFilterJson = const Value.absent(),
            Value<int> startedAt = const Value.absent(),
            Value<int?> endedAt = const Value.absent(),
            Value<int> totalCards = const Value.absent(),
            Value<int> knownSwipes = const Value.absent(),
            Value<int> unknownSwipes = const Value.absent(),
            Value<int> requeuedMastered = const Value.absent(),
            Value<int> durationMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StudySessionsCompanion(
            id: id,
            deckType: deckType,
            deckFilterJson: deckFilterJson,
            startedAt: startedAt,
            endedAt: endedAt,
            totalCards: totalCards,
            knownSwipes: knownSwipes,
            unknownSwipes: unknownSwipes,
            requeuedMastered: requeuedMastered,
            durationMs: durationMs,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String deckType,
            Value<String> deckFilterJson = const Value.absent(),
            required int startedAt,
            Value<int?> endedAt = const Value.absent(),
            Value<int> totalCards = const Value.absent(),
            Value<int> knownSwipes = const Value.absent(),
            Value<int> unknownSwipes = const Value.absent(),
            Value<int> requeuedMastered = const Value.absent(),
            Value<int> durationMs = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StudySessionsCompanion.insert(
            id: id,
            deckType: deckType,
            deckFilterJson: deckFilterJson,
            startedAt: startedAt,
            endedAt: endedAt,
            totalCards: totalCards,
            knownSwipes: knownSwipes,
            unknownSwipes: unknownSwipes,
            requeuedMastered: requeuedMastered,
            durationMs: durationMs,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$StudySessionsTable, StudySession>(table),
                    $$StudySessionsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({reviewLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (reviewLogsRefs) db.reviewLogs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (reviewLogsRefs)
                    await $_getPrefetchedDataByColumns<StudySession,
                            $StudySessionsTable, ReviewLog, $ReviewLogsTable>(
                        currentTable: table,
                        referencedTable: $$StudySessionsTableReferences
                            ._reviewLogsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$StudySessionsTableReferences(db, table, p0)
                                .reviewLogsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'session_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$StudySessionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $StudySessionsTable,
    StudySession,
    $$StudySessionsTableFilterComposer,
    $$StudySessionsTableOrderingComposer,
    $$StudySessionsTableAnnotationComposer,
    $$StudySessionsTableCreateCompanionBuilder,
    $$StudySessionsTableUpdateCompanionBuilder,
    (StudySession, $$StudySessionsTableReferences),
    StudySession,
    PrefetchHooks Function({bool reviewLogsRefs})>;
typedef $$ReviewLogsTableCreateCompanionBuilder = ReviewLogsCompanion Function({
  Value<int> id,
  required String sessionId,
  required String wordKey,
  required String action,
  required int fsrsRating,
  Value<int> isRequeueAttempt,
  Value<int?> responseTimeMs,
  Value<String?> prevProgressSnapshotJson,
  required int reviewedAt,
});
typedef $$ReviewLogsTableUpdateCompanionBuilder = ReviewLogsCompanion Function({
  Value<int> id,
  Value<String> sessionId,
  Value<String> wordKey,
  Value<String> action,
  Value<int> fsrsRating,
  Value<int> isRequeueAttempt,
  Value<int?> responseTimeMs,
  Value<String?> prevProgressSnapshotJson,
  Value<int> reviewedAt,
});

final class $$ReviewLogsTableReferences
    extends BaseReferences<_$AppDatabase, $ReviewLogsTable, ReviewLog> {
  $$ReviewLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $StudySessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.studySessions
          .createAlias('review_logs__session_id__study_sessions__id');

  $$StudySessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$StudySessionsTableTableManager($_db, $_db.studySessions)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ReviewLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get action => $composableBuilder(
      column: $table.action, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get fsrsRating => $composableBuilder(
      column: $table.fsrsRating, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get isRequeueAttempt => $composableBuilder(
      column: $table.isRequeueAttempt,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get responseTimeMs => $composableBuilder(
      column: $table.responseTimeMs,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get prevProgressSnapshotJson => $composableBuilder(
      column: $table.prevProgressSnapshotJson,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reviewedAt => $composableBuilder(
      column: $table.reviewedAt, builder: (column) => ColumnFilters(column));

  $$StudySessionsTableFilterComposer get sessionId {
    final $$StudySessionsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sessionId,
        referencedTable: $db.studySessions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$StudySessionsTableFilterComposer(
              $db: $db,
              $table: $db.studySessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ReviewLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get action => $composableBuilder(
      column: $table.action, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get fsrsRating => $composableBuilder(
      column: $table.fsrsRating, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get isRequeueAttempt => $composableBuilder(
      column: $table.isRequeueAttempt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get responseTimeMs => $composableBuilder(
      column: $table.responseTimeMs,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get prevProgressSnapshotJson => $composableBuilder(
      column: $table.prevProgressSnapshotJson,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reviewedAt => $composableBuilder(
      column: $table.reviewedAt, builder: (column) => ColumnOrderings(column));

  $$StudySessionsTableOrderingComposer get sessionId {
    final $$StudySessionsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sessionId,
        referencedTable: $db.studySessions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$StudySessionsTableOrderingComposer(
              $db: $db,
              $table: $db.studySessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ReviewLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wordKey =>
      $composableBuilder(column: $table.wordKey, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<int> get fsrsRating => $composableBuilder(
      column: $table.fsrsRating, builder: (column) => column);

  GeneratedColumn<int> get isRequeueAttempt => $composableBuilder(
      column: $table.isRequeueAttempt, builder: (column) => column);

  GeneratedColumn<int> get responseTimeMs => $composableBuilder(
      column: $table.responseTimeMs, builder: (column) => column);

  GeneratedColumn<String> get prevProgressSnapshotJson => $composableBuilder(
      column: $table.prevProgressSnapshotJson, builder: (column) => column);

  GeneratedColumn<int> get reviewedAt => $composableBuilder(
      column: $table.reviewedAt, builder: (column) => column);

  $$StudySessionsTableAnnotationComposer get sessionId {
    final $$StudySessionsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.sessionId,
        referencedTable: $db.studySessions,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$StudySessionsTableAnnotationComposer(
              $db: $db,
              $table: $db.studySessions,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$ReviewLogsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $ReviewLogsTable,
    ReviewLog,
    $$ReviewLogsTableFilterComposer,
    $$ReviewLogsTableOrderingComposer,
    $$ReviewLogsTableAnnotationComposer,
    $$ReviewLogsTableCreateCompanionBuilder,
    $$ReviewLogsTableUpdateCompanionBuilder,
    (ReviewLog, $$ReviewLogsTableReferences),
    ReviewLog,
    PrefetchHooks Function({bool sessionId})> {
  $$ReviewLogsTableTableManager(_$AppDatabase db, $ReviewLogsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> sessionId = const Value.absent(),
            Value<String> wordKey = const Value.absent(),
            Value<String> action = const Value.absent(),
            Value<int> fsrsRating = const Value.absent(),
            Value<int> isRequeueAttempt = const Value.absent(),
            Value<int?> responseTimeMs = const Value.absent(),
            Value<String?> prevProgressSnapshotJson = const Value.absent(),
            Value<int> reviewedAt = const Value.absent(),
          }) =>
              ReviewLogsCompanion(
            id: id,
            sessionId: sessionId,
            wordKey: wordKey,
            action: action,
            fsrsRating: fsrsRating,
            isRequeueAttempt: isRequeueAttempt,
            responseTimeMs: responseTimeMs,
            prevProgressSnapshotJson: prevProgressSnapshotJson,
            reviewedAt: reviewedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String sessionId,
            required String wordKey,
            required String action,
            required int fsrsRating,
            Value<int> isRequeueAttempt = const Value.absent(),
            Value<int?> responseTimeMs = const Value.absent(),
            Value<String?> prevProgressSnapshotJson = const Value.absent(),
            required int reviewedAt,
          }) =>
              ReviewLogsCompanion.insert(
            id: id,
            sessionId: sessionId,
            wordKey: wordKey,
            action: action,
            fsrsRating: fsrsRating,
            isRequeueAttempt: isRequeueAttempt,
            responseTimeMs: responseTimeMs,
            prevProgressSnapshotJson: prevProgressSnapshotJson,
            reviewedAt: reviewedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$ReviewLogsTable, ReviewLog>(table),
                    $$ReviewLogsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (sessionId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.sessionId,
                    referencedTable:
                        $$ReviewLogsTableReferences._sessionIdTable(db),
                    referencedColumn:
                        $$ReviewLogsTableReferences._sessionIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$ReviewLogsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $ReviewLogsTable,
    ReviewLog,
    $$ReviewLogsTableFilterComposer,
    $$ReviewLogsTableOrderingComposer,
    $$ReviewLogsTableAnnotationComposer,
    $$ReviewLogsTableCreateCompanionBuilder,
    $$ReviewLogsTableUpdateCompanionBuilder,
    (ReviewLog, $$ReviewLogsTableReferences),
    ReviewLog,
    PrefetchHooks Function({bool sessionId})>;
typedef $$WordExamQuestionsTableCreateCompanionBuilder
    = WordExamQuestionsCompanion Function({
  Value<int> id,
  required String wordKey,
  required int examYear,
  required String section,
  required int questionNo,
  Value<String> role,
  required String targetSurface,
  required String stemEn,
  required String optionsJson,
  required String answerLabel,
  Value<String> explanationZh,
});
typedef $$WordExamQuestionsTableUpdateCompanionBuilder
    = WordExamQuestionsCompanion Function({
  Value<int> id,
  Value<String> wordKey,
  Value<int> examYear,
  Value<String> section,
  Value<int> questionNo,
  Value<String> role,
  Value<String> targetSurface,
  Value<String> stemEn,
  Value<String> optionsJson,
  Value<String> answerLabel,
  Value<String> explanationZh,
});

class $$WordExamQuestionsTableFilterComposer
    extends Composer<_$AppDatabase, $WordExamQuestionsTable> {
  $$WordExamQuestionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get examYear => $composableBuilder(
      column: $table.examYear, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get section => $composableBuilder(
      column: $table.section, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get questionNo => $composableBuilder(
      column: $table.questionNo, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get targetSurface => $composableBuilder(
      column: $table.targetSurface, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get stemEn => $composableBuilder(
      column: $table.stemEn, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get optionsJson => $composableBuilder(
      column: $table.optionsJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get answerLabel => $composableBuilder(
      column: $table.answerLabel, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get explanationZh => $composableBuilder(
      column: $table.explanationZh, builder: (column) => ColumnFilters(column));
}

class $$WordExamQuestionsTableOrderingComposer
    extends Composer<_$AppDatabase, $WordExamQuestionsTable> {
  $$WordExamQuestionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get examYear => $composableBuilder(
      column: $table.examYear, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get section => $composableBuilder(
      column: $table.section, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get questionNo => $composableBuilder(
      column: $table.questionNo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role => $composableBuilder(
      column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get targetSurface => $composableBuilder(
      column: $table.targetSurface,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get stemEn => $composableBuilder(
      column: $table.stemEn, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get optionsJson => $composableBuilder(
      column: $table.optionsJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get answerLabel => $composableBuilder(
      column: $table.answerLabel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get explanationZh => $composableBuilder(
      column: $table.explanationZh,
      builder: (column) => ColumnOrderings(column));
}

class $$WordExamQuestionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordExamQuestionsTable> {
  $$WordExamQuestionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get wordKey =>
      $composableBuilder(column: $table.wordKey, builder: (column) => column);

  GeneratedColumn<int> get examYear =>
      $composableBuilder(column: $table.examYear, builder: (column) => column);

  GeneratedColumn<String> get section =>
      $composableBuilder(column: $table.section, builder: (column) => column);

  GeneratedColumn<int> get questionNo => $composableBuilder(
      column: $table.questionNo, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get targetSurface => $composableBuilder(
      column: $table.targetSurface, builder: (column) => column);

  GeneratedColumn<String> get stemEn =>
      $composableBuilder(column: $table.stemEn, builder: (column) => column);

  GeneratedColumn<String> get optionsJson => $composableBuilder(
      column: $table.optionsJson, builder: (column) => column);

  GeneratedColumn<String> get answerLabel => $composableBuilder(
      column: $table.answerLabel, builder: (column) => column);

  GeneratedColumn<String> get explanationZh => $composableBuilder(
      column: $table.explanationZh, builder: (column) => column);
}

class $$WordExamQuestionsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WordExamQuestionsTable,
    WordExamQuestion,
    $$WordExamQuestionsTableFilterComposer,
    $$WordExamQuestionsTableOrderingComposer,
    $$WordExamQuestionsTableAnnotationComposer,
    $$WordExamQuestionsTableCreateCompanionBuilder,
    $$WordExamQuestionsTableUpdateCompanionBuilder,
    (
      WordExamQuestion,
      BaseReferences<_$AppDatabase, $WordExamQuestionsTable, WordExamQuestion>
    ),
    WordExamQuestion,
    PrefetchHooks Function()> {
  $$WordExamQuestionsTableTableManager(
      _$AppDatabase db, $WordExamQuestionsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordExamQuestionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordExamQuestionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordExamQuestionsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> wordKey = const Value.absent(),
            Value<int> examYear = const Value.absent(),
            Value<String> section = const Value.absent(),
            Value<int> questionNo = const Value.absent(),
            Value<String> role = const Value.absent(),
            Value<String> targetSurface = const Value.absent(),
            Value<String> stemEn = const Value.absent(),
            Value<String> optionsJson = const Value.absent(),
            Value<String> answerLabel = const Value.absent(),
            Value<String> explanationZh = const Value.absent(),
          }) =>
              WordExamQuestionsCompanion(
            id: id,
            wordKey: wordKey,
            examYear: examYear,
            section: section,
            questionNo: questionNo,
            role: role,
            targetSurface: targetSurface,
            stemEn: stemEn,
            optionsJson: optionsJson,
            answerLabel: answerLabel,
            explanationZh: explanationZh,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String wordKey,
            required int examYear,
            required String section,
            required int questionNo,
            Value<String> role = const Value.absent(),
            required String targetSurface,
            required String stemEn,
            required String optionsJson,
            required String answerLabel,
            Value<String> explanationZh = const Value.absent(),
          }) =>
              WordExamQuestionsCompanion.insert(
            id: id,
            wordKey: wordKey,
            examYear: examYear,
            section: section,
            questionNo: questionNo,
            role: role,
            targetSurface: targetSurface,
            stemEn: stemEn,
            optionsJson: optionsJson,
            answerLabel: answerLabel,
            explanationZh: explanationZh,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$WordExamQuestionsTable, WordExamQuestion>(
                        table),
                    BaseReferences<_$AppDatabase, $WordExamQuestionsTable,
                        WordExamQuestion>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$WordExamQuestionsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WordExamQuestionsTable,
    WordExamQuestion,
    $$WordExamQuestionsTableFilterComposer,
    $$WordExamQuestionsTableOrderingComposer,
    $$WordExamQuestionsTableAnnotationComposer,
    $$WordExamQuestionsTableCreateCompanionBuilder,
    $$WordExamQuestionsTableUpdateCompanionBuilder,
    (
      WordExamQuestion,
      BaseReferences<_$AppDatabase, $WordExamQuestionsTable, WordExamQuestion>
    ),
    WordExamQuestion,
    PrefetchHooks Function()>;
typedef $$WordListsTableCreateCompanionBuilder = WordListsCompanion Function({
  required String id,
  required String name,
  required int createdAt,
  Value<int> rowid,
});
typedef $$WordListsTableUpdateCompanionBuilder = WordListsCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $$WordListsTableReferences
    extends BaseReferences<_$AppDatabase, $WordListsTable, WordList> {
  $$WordListsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$WordListItemsTable, List<WordListItem>>
      _wordListItemsRefsTable(_$AppDatabase db) =>
          MultiTypedResultKey.fromTable(db.wordListItems,
              aliasName: 'word_lists__id__word_list_items__list_id');

  $$WordListItemsTableProcessedTableManager get wordListItemsRefs {
    final manager = $$WordListItemsTableTableManager($_db, $_db.wordListItems)
        .filter((f) => f.listId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_wordListItemsRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$WordListsTableFilterComposer
    extends Composer<_$AppDatabase, $WordListsTable> {
  $$WordListsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  Expression<bool> wordListItemsRefs(
      Expression<bool> Function($$WordListItemsTableFilterComposer f) f) {
    final $$WordListItemsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordListItems,
        getReferencedColumn: (t) => t.listId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordListItemsTableFilterComposer(
              $db: $db,
              $table: $db.wordListItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$WordListsTableOrderingComposer
    extends Composer<_$AppDatabase, $WordListsTable> {
  $$WordListsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$WordListsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordListsTable> {
  $$WordListsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> wordListItemsRefs<T extends Object>(
      Expression<T> Function($$WordListItemsTableAnnotationComposer a) f) {
    final $$WordListItemsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.id,
        referencedTable: $db.wordListItems,
        getReferencedColumn: (t) => t.listId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordListItemsTableAnnotationComposer(
              $db: $db,
              $table: $db.wordListItems,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$WordListsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WordListsTable,
    WordList,
    $$WordListsTableFilterComposer,
    $$WordListsTableOrderingComposer,
    $$WordListsTableAnnotationComposer,
    $$WordListsTableCreateCompanionBuilder,
    $$WordListsTableUpdateCompanionBuilder,
    (WordList, $$WordListsTableReferences),
    WordList,
    PrefetchHooks Function({bool wordListItemsRefs})> {
  $$WordListsTableTableManager(_$AppDatabase db, $WordListsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordListsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordListsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordListsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WordListsCompanion(
            id: id,
            name: name,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String name,
            required int createdAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              WordListsCompanion.insert(
            id: id,
            name: name,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$WordListsTable, WordList>(table),
                    $$WordListsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({wordListItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (wordListItemsRefs) db.wordListItems
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (wordListItemsRefs)
                    await $_getPrefetchedDataByColumns<WordList,
                            $WordListsTable, WordListItem, $WordListItemsTable>(
                        currentTable: table,
                        referencedTable: $$WordListsTableReferences
                            ._wordListItemsRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$WordListsTableReferences(db, table, p0)
                                .wordListItemsRefs,
                        currentColumn: 'id',
                        referencedColumn: 'list_id',
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$WordListsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WordListsTable,
    WordList,
    $$WordListsTableFilterComposer,
    $$WordListsTableOrderingComposer,
    $$WordListsTableAnnotationComposer,
    $$WordListsTableCreateCompanionBuilder,
    $$WordListsTableUpdateCompanionBuilder,
    (WordList, $$WordListsTableReferences),
    WordList,
    PrefetchHooks Function({bool wordListItemsRefs})>;
typedef $$WordListItemsTableCreateCompanionBuilder = WordListItemsCompanion
    Function({
  required String listId,
  required String wordKey,
  required int addedAt,
  Value<int> rowid,
});
typedef $$WordListItemsTableUpdateCompanionBuilder = WordListItemsCompanion
    Function({
  Value<String> listId,
  Value<String> wordKey,
  Value<int> addedAt,
  Value<int> rowid,
});

final class $$WordListItemsTableReferences
    extends BaseReferences<_$AppDatabase, $WordListItemsTable, WordListItem> {
  $$WordListItemsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $WordListsTable _listIdTable(_$AppDatabase db) =>
      db.wordLists.createAlias('word_list_items__list_id__word_lists__id');

  $$WordListsTableProcessedTableManager get listId {
    final $_column = $_itemColumn<String>('list_id')!;

    final manager = $$WordListsTableTableManager($_db, $_db.wordLists)
        .filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_listIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$WordListItemsTableFilterComposer
    extends Composer<_$AppDatabase, $WordListItemsTable> {
  $$WordListItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get addedAt => $composableBuilder(
      column: $table.addedAt, builder: (column) => ColumnFilters(column));

  $$WordListsTableFilterComposer get listId {
    final $$WordListsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.listId,
        referencedTable: $db.wordLists,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordListsTableFilterComposer(
              $db: $db,
              $table: $db.wordLists,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$WordListItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $WordListItemsTable> {
  $$WordListItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get wordKey => $composableBuilder(
      column: $table.wordKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get addedAt => $composableBuilder(
      column: $table.addedAt, builder: (column) => ColumnOrderings(column));

  $$WordListsTableOrderingComposer get listId {
    final $$WordListsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.listId,
        referencedTable: $db.wordLists,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordListsTableOrderingComposer(
              $db: $db,
              $table: $db.wordLists,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$WordListItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WordListItemsTable> {
  $$WordListItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get wordKey =>
      $composableBuilder(column: $table.wordKey, builder: (column) => column);

  GeneratedColumn<int> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  $$WordListsTableAnnotationComposer get listId {
    final $$WordListsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.listId,
        referencedTable: $db.wordLists,
        getReferencedColumn: (t) => t.id,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$WordListsTableAnnotationComposer(
              $db: $db,
              $table: $db.wordLists,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$WordListItemsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $WordListItemsTable,
    WordListItem,
    $$WordListItemsTableFilterComposer,
    $$WordListItemsTableOrderingComposer,
    $$WordListItemsTableAnnotationComposer,
    $$WordListItemsTableCreateCompanionBuilder,
    $$WordListItemsTableUpdateCompanionBuilder,
    (WordListItem, $$WordListItemsTableReferences),
    WordListItem,
    PrefetchHooks Function({bool listId})> {
  $$WordListItemsTableTableManager(_$AppDatabase db, $WordListItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WordListItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WordListItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WordListItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> listId = const Value.absent(),
            Value<String> wordKey = const Value.absent(),
            Value<int> addedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              WordListItemsCompanion(
            listId: listId,
            wordKey: wordKey,
            addedAt: addedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String listId,
            required String wordKey,
            required int addedAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              WordListItemsCompanion.insert(
            listId: listId,
            wordKey: wordKey,
            addedAt: addedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$WordListItemsTable, WordListItem>(table),
                    $$WordListItemsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({listId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (listId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.listId,
                    referencedTable:
                        $$WordListItemsTableReferences._listIdTable(db),
                    referencedColumn:
                        $$WordListItemsTableReferences._listIdTable(db).id,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$WordListItemsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $WordListItemsTable,
    WordListItem,
    $$WordListItemsTableFilterComposer,
    $$WordListItemsTableOrderingComposer,
    $$WordListItemsTableAnnotationComposer,
    $$WordListItemsTableCreateCompanionBuilder,
    $$WordListItemsTableUpdateCompanionBuilder,
    (WordListItem, $$WordListItemsTableReferences),
    WordListItem,
    PrefetchHooks Function({bool listId})>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$AppMetaTableTableManager get appMeta =>
      $$AppMetaTableTableManager(_db, _db.appMeta);
  $$WordsTableTableManager get words =>
      $$WordsTableTableManager(_db, _db.words);
  $$MorphemesTableTableManager get morphemes =>
      $$MorphemesTableTableManager(_db, _db.morphemes);
  $$WordMorphemesTableTableManager get wordMorphemes =>
      $$WordMorphemesTableTableManager(_db, _db.wordMorphemes);
  $$UserWordProgressTableTableManager get userWordProgress =>
      $$UserWordProgressTableTableManager(_db, _db.userWordProgress);
  $$StudySessionsTableTableManager get studySessions =>
      $$StudySessionsTableTableManager(_db, _db.studySessions);
  $$ReviewLogsTableTableManager get reviewLogs =>
      $$ReviewLogsTableTableManager(_db, _db.reviewLogs);
  $$WordExamQuestionsTableTableManager get wordExamQuestions =>
      $$WordExamQuestionsTableTableManager(_db, _db.wordExamQuestions);
  $$WordListsTableTableManager get wordLists =>
      $$WordListsTableTableManager(_db, _db.wordLists);
  $$WordListItemsTableTableManager get wordListItems =>
      $$WordListItemsTableTableManager(_db, _db.wordListItems);
}
