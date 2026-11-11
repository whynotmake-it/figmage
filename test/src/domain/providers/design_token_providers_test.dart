import 'dart:io';

import 'package:figmage/src/domain/models/config/config.dart';
import 'package:figmage/src/domain/models/figmage_settings.dart';
import 'package:figmage/src/domain/models/json_token.dart';
import 'package:figmage/src/domain/models/style/design_style.dart';
import 'package:figmage/src/domain/models/typography/typography.dart';
import 'package:figmage/src/domain/models/variable/alias_or/alias_or.dart';
import 'package:figmage/src/domain/providers/design_token_providers.dart';
import 'package:figmage/src/domain/providers/logger_providers.dart';
import 'package:figmage/src/domain/repositories/assets_repository.dart';
import 'package:figmage/src/domain/repositories/json_tokens_repository.dart';
import 'package:figmage/src/domain/repositories/styles_repository.dart';
import 'package:figmage/src/domain/repositories/variables_repository.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as path;
import 'package:riverpod/riverpod.dart';
import 'package:test/test.dart';

import '../../../test_util/create_container.dart';
import '../../../test_util/mock/mock_styles.dart';
import '../../../test_util/mock/mock_variables.dart';

class _MockStylesRepository extends Mock implements StylesRepository {}

class _MockVariablesRepository extends Mock implements VariablesRepository {}

class _MockJsonTokensRepository extends Mock implements JsonTokensRepository {}

class _MockAssetsRepository extends Mock implements AssetsRepository {}

class _MockLogger extends Mock implements Logger {}

class _MockProgress extends Mock implements Progress {}

void main() {
  setUpAll(() {
    registerFallbackValue(Directory('.'));
  });

  late _MockLogger logger;
  late _MockProgress progress;

  const mockSettings = (
    config: Config(),
    fileId: "fileId",
    path: ".",
    token: "token",
  );

  const mockSettingsWithDroppingUnresolved = (
    config: Config(dropUnresolved: true),
    fileId: "fileId",
    path: ".",
    token: "token",
  );

  setUp(() {
    logger = _MockLogger();
    progress = _MockProgress();
    when(() => logger.progress(any())).thenReturn(progress);
    when(() => logger.level).thenReturn(Level.verbose);
  });

  group('filterUnresolvedTokensProvider', () {
    late ProviderContainer container;

    setUp(() {
      container = createContainer(
        overrides: [
          loggerProvider.overrideWith((ref) => logger),
          filteredTokensProvider.overrideWith(
            (ref, _) async => mockTokensForType,
          ),
        ],
      );
    });

    test('includes all tokens when dropUnresolved is false', () async {
      final result = await container.read(
        filterUnresolvedTokensProvider(
          mockSettings,
        ).future,
      );
      expect(result.unresolvable.colorTokens.length, 1);
      expect(result.resolvable.colorTokens.length, 1);
    });

    test('omits unresolved tokens when dropUnresolved is true', () async {
      final result = await container.read(
        filterUnresolvedTokensProvider(
          mockSettingsWithDroppingUnresolved,
        ).future,
      );
      expect(result.unresolvable.colorTokens.length, 0);
      expect(result.resolvable.colorTokens.length, 1);
    });
  });

  group("filteredTokensProvider", () {
    late ProviderContainer container;
    setUp(() {
      container = createContainer(
        overrides: [
          loggerProvider.overrideWith((ref) => logger),
          variablesProvider.overrideWith(
            (ref, args) => Future.value(mockVariables),
          ),
          stylesProvider.overrideWith(
            (ref, args) => Future.value(mockStyles),
          ),
        ],
      );
    });
    test('returns correctly filtered tokens', () async {
      final tokensByType = await container.read(
        filteredTokensProvider(mockSettings).future,
      );
      expect(
        tokensByType.colorTokens,
        containsAll([
          mockColorDesignStyle,
          mockColorVariableUnresolvable,
          mockColorVariable,
        ]),
      );
      expect(tokensByType.colorTokens, hasLength(3));
      expect(
        tokensByType.typographyTokens,
        contains(mockTextDesignStyle),
      );
      expect(tokensByType.typographyTokens, hasLength(1));
      expect(
        tokensByType.numberTokens,
        contains(mockFloatVariable),
      );
      expect(tokensByType.numberTokens, hasLength(1));
      expect(
        tokensByType.boolTokens,
        contains(mockBoolVariable),
      );
      expect(tokensByType.boolTokens, hasLength(1));
      expect(
        tokensByType.stringTokens,
        contains(mockStringVariable),
      );
      expect(tokensByType.stringTokens, hasLength(1));
    });
    test(
      'throws ArgumentError if neither variables nor tokens exist',
      () async {
        container = createContainer(
          overrides: [
            loggerProvider.overrideWith((ref) => logger),
            variablesProvider.overrideWith(
              (ref, args) => Future.value([]),
            ),
            stylesProvider.overrideWith(
              (ref, args) => Future.value([]),
            ),
          ],
        );
        expect(
          () => container.read(filteredTokensProvider(mockSettings).future),
          throwsA(isA<ArgumentError>()),
        );
      },
    );
  });

  group('jsonTokensProvider', () {
    late ProviderContainer container;
    late _MockJsonTokensRepository jsonTokensRepository;

    setUp(() {
      jsonTokensRepository = _MockJsonTokensRepository();
      when(
        () => jsonTokensRepository.getTokens(
          paths: any(named: 'paths'),
          onDiagnostic: any(named: 'onDiagnostic'),
        ),
      ).thenAnswer((_) async => []);
      when(() => logger.warn(any())).thenReturn(null);
      container = createContainer(
        overrides: [
          loggerProvider.overrideWith((ref) => logger),
          jsonTokensRepositoryProvider.overrideWith(
            (ref) => jsonTokensRepository,
          ),
        ],
      );
    });

    test('resolves relative paths against settings.path', () async {
      const settings = (
        config: Config(
          json: JsonTokenSourceConfig(paths: ["tokens.json"]),
        ),
        fileId: null,
        path: "root",
        token: null,
      );

      await container.read(jsonTokensProvider(settings).future);

      final captured =
          verify(
                () => jsonTokensRepository.getTokens(
                  paths: captureAny(named: 'paths'),
                  onDiagnostic: any(named: 'onDiagnostic'),
                ),
              ).captured.single
              as Iterable<String>;
      expect(captured.toList(), [path.join("root", "tokens.json")]);
    });

    test('forwards json token diagnostics to logger warnings', () async {
      when(
        () => jsonTokensRepository.getTokens(
          paths: any(named: 'paths'),
          onDiagnostic: any(named: 'onDiagnostic'),
        ),
      ).thenAnswer((invocation) async {
        final callback =
            invocation.namedArguments[#onDiagnostic]
                as void Function(String message)?;
        callback?.call('json diagnostic');
        return [];
      });

      const settings = (
        config: Config(
          json: JsonTokenSourceConfig(paths: ["tokens.json"]),
        ),
        fileId: null,
        path: "root",
        token: null,
      );

      await container.read(jsonTokensProvider(settings).future);

      verify(() => logger.warn('json diagnostic')).called(1);
    });
  });

  group('filteredTokensProvider with json tokens', () {
    late ProviderContainer container;

    const jsonSettings = (
      config: Config(
        json: JsonTokenSourceConfig(paths: ["tokens.json"]),
      ),
      fileId: null,
      path: ".",
      token: null,
    );

    setUp(() {
      const jsonToken = JsonToken<int>(
        name: "colors/primary",
        fullName: "ds/colors/primary",
        collectionName: "ds",
        collectionId: "ds",
        valuesByModeName: {
          "light": AliasOr<int>.data(data: 0xffffffff),
        },
      );

      container = createContainer(
        overrides: [
          jsonTokensProvider.overrideWith((ref, _) async => [jsonToken]),
        ],
      );
    });

    test('uses json tokens when figma sources are missing', () async {
      final tokensByType = await container.read(
        filteredTokensProvider(jsonSettings).future,
      );
      expect(tokensByType.colorTokens, hasLength(1));
      expect(
        tokensByType.colorTokens.first.fullName,
        equals("ds/colors/primary"),
      );
    });
  });

  group("variablesProvider", () {
    late ProviderContainer container;
    late _MockVariablesRepository variablesRepository;
    setUp(() {
      variablesRepository = _MockVariablesRepository();
      when(
        () => variablesRepository.getVariables(
          fileId: any(named: "fileId"),
          token: any(named: "token"),
        ),
      ).thenAnswer((_) async => mockVariables);
      container = createContainer(
        overrides: [
          variablesRepositoryProvider.overrideWith(
            (ref) => variablesRepository,
          ),
          loggerProvider.overrideWith((ref) => logger),
        ],
      );
    });

    test('calls repository method with fileId and token', () async {
      await container.read(variablesProvider(mockSettings).future);
      verify(
        () => variablesRepository.getVariables(
          fileId: "fileId",
          token: "token",
        ),
      ).called(1);
    });
    test('throws ArgumentError if styles are empty', () async {
      when(
        () => variablesRepository.getVariables(
          fileId: any(named: "fileId"),
          token: any(named: "token"),
        ),
      ).thenAnswer((_) async => []);
      expect(
        () => container.read(variablesProvider(mockSettings).future),
        throwsA(isA<ArgumentError>()),
      );
    });
    group('on VariablesException', () {
      setUp(() {
        when(
          () => variablesRepository.getVariables(
            fileId: any(named: "fileId"),
            token: any(named: "token"),
          ),
        ).thenThrow(const UnknownVariablesException("unknown_message"));
      });
      test('rethrows', () async {
        expect(
          () => container.read(variablesProvider(mockSettings).future),
          throwsA(
            isA<UnknownVariablesException>().having(
              (p0) => p0.message,
              "message",
              "unknown_message",
            ),
          ),
        );
      });
      test('logs error', () async {
        try {
          await container.read(variablesProvider(mockSettings).future);
        } on Object catch (_) {}
        verify(
          () => progress.fail("Failed to fetch variables: unknown_message"),
        ).called(1);
      });
    });
    group('on other Error', () {
      setUp(() {
        when(
          () => variablesRepository.getVariables(
            fileId: any(named: "fileId"),
            token: any(named: "token"),
          ),
        ).thenThrow(ArgumentError("error_message"));
      });
      test('rethrows', () async {
        expect(
          () => container.read(variablesProvider(mockSettings).future),
          throwsA(
            isA<ArgumentError>().having(
              (p0) => p0.message,
              "message",
              "error_message",
            ),
          ),
        );
      });
      test('logs error', () async {
        try {
          await container.read(variablesProvider(mockSettings).future);
        } on Object catch (_) {}
        verify(
          () => progress.fail(
            "Failed to fetch variables for unknown reason "
            "(Invalid argument(s): error_message)",
          ),
        ).called(1);
      });
    });
  });
  group("stylesProvider", () {
    late ProviderContainer container;
    late _MockStylesRepository stylesRepository;
    setUp(() {
      stylesRepository = _MockStylesRepository();
      when(
        () => stylesRepository.getStyles(
          fileId: any(named: "fileId"),
          token: any(named: "token"),
          fromLibrary: false,
          onProgress: any(named: "onProgress"),
        ),
      ).thenAnswer((_) async => mockStyles);
      container = createContainer(
        overrides: [
          stylesRepositoryProvider.overrideWith((ref) => stylesRepository),
          loggerProvider.overrideWith((ref) => logger),
        ],
      );
    });

    test('calls repository method with fileId and token', () async {
      await container.read(stylesProvider(mockSettings).future);
      verify(
        () => stylesRepository.getStyles(
          fileId: "fileId",
          token: "token",
          fromLibrary: false,
          onProgress: any(named: "onProgress"),
        ),
      ).called(1);
    });
    test('throws ArgumentError if styles are empty', () async {
      when(
        () => stylesRepository.getStyles(
          fileId: any(named: "fileId"),
          token: any(named: "token"),
          fromLibrary: false,
          onProgress: any(named: "onProgress"),
        ),
      ).thenAnswer((_) async => []);
      expect(
        () => container.read(stylesProvider(mockSettings).future),
        throwsA(isA<ArgumentError>()),
      );
    });
    test('warns when duplicate style names are detected', () async {
      const duplicateStyles = [
        TextDesignStyle(
          id: "style-1",
          fullName: "duplicate/name",
          value: Typography(
            fontFamily: "Inter",
            fontFamilyPostScriptName: "Inter",
            fontSize: 12,
          ),
        ),
        TextDesignStyle(
          id: "style-2",
          fullName: "duplicate/name",
          value: Typography(
            fontFamily: "Inter",
            fontFamilyPostScriptName: "Inter",
            fontSize: 14,
          ),
        ),
      ];
      when(
        () => stylesRepository.getStyles(
          fileId: any(named: "fileId"),
          token: any(named: "token"),
          fromLibrary: false,
          onProgress: any(named: "onProgress"),
        ),
      ).thenAnswer((_) async => duplicateStyles);

      await container.read(stylesProvider(mockSettings).future);

      verify(
        () => logger.warn(any(that: contains("duplicate/name"))),
      ).called(1);
    });
    group('on StylesException', () {
      setUp(() {
        when(
          () => stylesRepository.getStyles(
            fileId: any(named: "fileId"),
            token: any(named: "token"),
            fromLibrary: false,
            onProgress: any(named: "onProgress"),
          ),
        ).thenThrow(const UnknownStylesException("unknown_message"));
      });
      test('rethrows', () async {
        expect(
          () => container.read(stylesProvider(mockSettings).future),
          throwsA(
            isA<UnknownStylesException>().having(
              (p0) => p0.message,
              "message",
              "unknown_message",
            ),
          ),
        );
      });
      test('logs error', () async {
        try {
          await container.read(stylesProvider(mockSettings).future);
        } on Object catch (_) {}
        verify(
          () => progress.fail("Failed to fetch styles: unknown_message"),
        ).called(1);
      });
    });

    group('on other Error', () {
      setUp(() {
        when(
          () => stylesRepository.getStyles(
            fileId: any(named: "fileId"),
            token: any(named: "token"),
            fromLibrary: false,
            onProgress: any(named: "onProgress"),
          ),
        ).thenThrow(ArgumentError("error_message"));
      });
      test('rethrows', () async {
        expect(
          () => container.read(stylesProvider(mockSettings).future),
          throwsA(
            isA<ArgumentError>().having(
              (p0) => p0.message,
              "message",
              "error_message",
            ),
          ),
        );
      });
      test('logs error', () async {
        try {
          await container.read(stylesProvider(mockSettings).future);
        } on Object catch (_) {}
        verify(
          () => progress.fail(
            "Failed to fetch styles for unknown reason "
            "(Invalid argument(s): error_message)",
          ),
        ).called(1);
      });
    });
  });

  group('assetsProvider', () {
    late _MockAssetsRepository assetsRepository;
    late ProviderContainer container;

    const nodes = {
      '1:1': AssetNodeSettings(name: 'icon_one'),
      '1:2': AssetNodeSettings(name: 'icon_two'),
    };

    FigmageSettings settingsWith({
      AssetGenerationSettings assets = const AssetGenerationSettings(
        generate: true,
        nodes: nodes,
      ),
      String? fileId = 'fileId',
      String? token = 'token',
    }) => (
      config: Config(assets: assets),
      fileId: fileId,
      path: '.',
      token: token,
    );

    Future<Map<String, List<String?>>> fetch() =>
        assetsRepository.fetchAndSaveAssets(
          fileId: any(named: 'fileId'),
          token: any(named: 'token'),
          nodeSettings: any(named: 'nodeSettings'),
          outputDir: any(named: 'outputDir'),
        );

    setUp(() {
      assetsRepository = _MockAssetsRepository();
      container = createContainer(
        overrides: [
          loggerProvider.overrideWith((ref) => logger),
          assetsRepositoryProvider.overrideWith((ref) => assetsRepository),
        ],
      );
    });

    test('downloads nothing when asset generation is off', () async {
      final result = await container.read(
        assetsProvider(
          settingsWith(assets: const AssetGenerationSettings(nodes: nodes)),
        ).future,
      );

      expect(result, isEmpty);
      verifyNever(fetch);
      verifyNever(() => logger.warn(any()));
    });

    test('warns and skips when no nodes are configured', () async {
      final result = await container.read(
        assetsProvider(
          settingsWith(
            assets: const AssetGenerationSettings(generate: true),
          ),
        ).future,
      );

      expect(result, isEmpty);
      verifyNever(fetch);
      verify(() => logger.warn(any())).called(1);
    });

    test(
      'warns and skips without a fileId, e.g. for JSON-only sources',
      () async {
        final result = await container.read(
          assetsProvider(settingsWith(fileId: null, token: null)).future,
        );

        expect(result, isEmpty);
        verifyNever(fetch);
        verify(() => logger.warn(any())).called(1);
      },
    );

    test('returns downloaded assets and drops failed renders', () async {
      when(fetch).thenAnswer(
        (_) async => {
          '1:1': ['icon_one.png'],
          '1:2': [null],
        },
      );

      final result = await container.read(
        assetsProvider(settingsWith()).future,
      );

      expect(result, {
        '1:1': ['icon_one.png'],
      });
      verify(
        () => assetsRepository.fetchAndSaveAssets(
          fileId: 'fileId',
          token: 'token',
          nodeSettings: nodes,
          outputDir: any(named: 'outputDir'),
        ),
      ).called(1);
      verify(() => progress.complete(any())).called(1);
    });

    test('returns no assets when the download fails', () async {
      when(fetch).thenThrow(const UnauthorizedAssetsException());

      final result = await container.read(
        assetsProvider(settingsWith()).future,
      );

      expect(result, isEmpty);
      verify(() => progress.fail(any())).called(1);
    });
  });
}
