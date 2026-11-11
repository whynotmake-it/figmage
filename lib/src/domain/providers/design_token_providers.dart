import 'dart:io';

import 'package:collection/collection.dart';
import 'package:figmage/src/data/util/converters/string_dart_conversion_x.dart';
import 'package:figmage/src/domain/models/design_token.dart';
import 'package:figmage/src/domain/models/figmage_settings.dart';
import 'package:figmage/src/domain/models/style/design_style.dart';
import 'package:figmage/src/domain/models/tokens_by_file_type/tokens_by_type.dart';
import 'package:figmage/src/domain/models/typography/typography.dart';
import 'package:figmage/src/domain/models/variable/variable.dart';
import 'package:figmage/src/domain/providers/logger_providers.dart';
import 'package:figmage/src/domain/repositories/assets_repository.dart';
import 'package:figmage/src/domain/repositories/json_tokens_repository.dart';
import 'package:figmage/src/domain/repositories/styles_repository.dart';
import 'package:figmage/src/domain/repositories/variables_repository.dart';
import 'package:figmage/src/domain/util/token_filter_x.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart';
import 'package:riverpod/riverpod.dart';

/// Provides [TokensByType] based on [FigmageSettings].
/// If true, omits tokens missing in any mode, ensuring null safety.
/// If false, includes all tokens, with unresolved ones returning null.
final filterUnresolvedTokensProvider =
    FutureProvider.family<TokensByType, FigmageSettings>((ref, settings) async {
      final logger = ref.watch(loggerProvider);

      final tokensByType = await ref.watch(
        filteredTokensProvider(settings).future,
      );
      tokensByType.asMap().forEach((name, tokens) {
        final allUnresolvedTokens = tokens.getUnresolvedTokens();
        // Filter out deleted variables when the user chose to exclude them.
        final unresolvedTokens = settings.config.includeDeletedButReferenced
            ? allUnresolvedTokens
            : allUnresolvedTokens.where(
                (token) =>
                    !(token is Variable &&
                        (token.deletedButReferenced ?? false)),
              );

        if (unresolvedTokens.isNotEmpty) {
          logger.warn(
            'Found ${unresolvedTokens.length} ${name.toTitleCase()} '
            'where the value is, at least for one mode, unresolvable.',
          );
          if (logger.level == Level.verbose) {
            // In verbose mode, show all unresolved tokens for
            // complete debugging.
            for (final token in allUnresolvedTokens) {
              logger.info(' ${token.fullName}:');
              token.valuesByModeName.forEach((modeName, value) {
                logger.info('   $modeName : $value');
              });
            }
          }
        }
      });
      return settings.config.dropUnresolved
          ? tokensByType.resolvable
          : tokensByType;
    });

/// Filters all tokens by file type.
final filteredTokensProvider =
    FutureProvider.family<TokensByType, FigmageSettings>((ref, settings) async {
      late final Iterable<Variable> variables;
      if (settings.fileId != null && settings.token != null) {
        try {
          variables = await ref.watch(variablesProvider(settings).future);
        } on Object catch (_) {
          variables = [];
        }
      } else {
        variables = [];
      }

      late final Iterable<DesignStyle> styles;
      if (settings.fileId != null && settings.token != null) {
        try {
          styles = await ref.watch(stylesProvider(settings).future);
        } on Object catch (_) {
          styles = [];
        }
      } else {
        styles = [];
      }

      final jsonTokens = await ref.watch(jsonTokensProvider(settings).future);

      final allTokens = <DesignToken>[
        ...variables,
        ...styles,
        ...jsonTokens,
      ];
      if (allTokens.isEmpty) {
        throw ArgumentError.value(
          allTokens,
          "Tokens",
          "No tokens could be obtained from the configured sources.",
        );
      }
      return TokensByType(
        colorTokens: allTokens.whereType<DesignToken<int>>().filterByFrom(
          settings.config.colors,
        ),
        typographyTokens: allTokens
            .whereType<DesignToken<Typography>>()
            .filterByFrom(settings.config.typography),
        numberTokens: allTokens.whereType<DesignToken<double>>().filterByFrom(
          settings.config.numbers,
        ),
        stringTokens: allTokens.whereType<DesignToken<String>>().filterByFrom(
          settings.config.strings,
        ),
        boolTokens: allTokens.whereType<DesignToken<bool>>().filterByFrom(
          settings.config.bools,
        ),
      );
    });

/// Provides a Iterable of all JSON tokens configured in [FigmageSettings].
final jsonTokensProvider =
    FutureProvider.family<Iterable<DesignToken>, FigmageSettings>((
      ref,
      settings,
    ) async {
      final paths = settings.config.json.paths;
      if (paths.isEmpty) {
        return [];
      }
      final repo = ref.watch(jsonTokensRepositoryProvider);
      final resolvedPaths = paths.map((path) {
        if (isAbsolute(path)) {
          return path;
        }
        return join(settings.path, path);
      });
      final logger = ref.watch(loggerProvider);
      return repo.getTokens(
        paths: resolvedPaths,
        onDiagnostic: logger.warn,
      );
    });

/// Provides a Iterable of all variables obtained from the file in
/// [FigmageSettings].
///
/// This provider doesn't filter for anything yet.
final variablesProvider =
    FutureProvider.family<Iterable<Variable>, FigmageSettings>((
      ref,
      settings,
    ) async {
      if (settings.fileId == null || settings.token == null) {
        return [];
      }
      final fileId = settings.fileId!;
      final token = settings.token!;
      final logger = ref.watch(loggerProvider);
      final repo = ref.watch(variablesRepositoryProvider);
      final varProgress = logger.progress("Fetching all variables...");
      try {
        final variables = await repo.getVariables(
          fileId: fileId,
          token: token,
        );
        switch (variables) {
          case []:
            varProgress.fail("No variables found");
            throw ArgumentError.value(
              variables,
              "variables",
              "No variables found in file $fileId",
            );
          case [...]:
            // Filter out deleted variables if not included in config
            final deletedVariables = variables.where(
              (v) => v.deletedButReferenced ?? false,
            );
            if (deletedVariables.isNotEmpty) {
              final warning = StringBuffer(
                "Found ${deletedVariables.length} variables that have been "
                "deleted but are still referenced.",
              );
              if (!settings.config.includeDeletedButReferenced) {
                warning
                  ..write(
                    " Excluding ${deletedVariables.length} deleted variables.",
                  )
                  ..write(
                    " Set 'includeDeletedButReferenced: true' in figmage.yaml "
                    "to include them.",
                  );
              }
              logger.warn(warning.toString());

              if (logger.level == Level.verbose) {
                for (final variable in deletedVariables) {
                  logger.info(" ${variable.fullName}");
                }
              }

              if (!settings.config.includeDeletedButReferenced) {
                final filteredVariables = variables.where(
                  (v) => !(v.deletedButReferenced ?? false),
                );
                varProgress.complete(
                  "Found ${filteredVariables.length} variables "
                  "(${deletedVariables.length} deleted variables excluded)",
                );
                return filteredVariables;
              }
            }

            varProgress.complete("Found ${variables.length} variables");
            return variables;
        }
      } on VariablesException catch (e) {
        varProgress.fail("Failed to fetch variables: ${e.message}");
        rethrow;
      } catch (e) {
        varProgress.fail("Failed to fetch variables for unknown reason ($e)");
        rethrow;
      }
    });

/// Provides a map of downloaded assets from the file in [FigmageSettings].
///
/// Returns a map of node IDs to their downloaded asset file paths (per scale).
///
/// Assets are always downloaded from Figma, also when the tokens come from
/// JSON files. Nothing is downloaded when asset generation is turned off.
final assetsProvider =
    FutureProvider.family<Map<String, List<String>>, FigmageSettings>((
      ref,
      settings,
    ) async {
      final logger = ref.watch(loggerProvider);
      final assetSettings = settings.config.assets;

      if (!assetSettings.generate) {
        return {};
      }
      if (assetSettings.nodes.isEmpty) {
        logger.warn(
          "Asset generation is on, but no asset nodes are listed in "
          "figmage.yaml. Skipping assets.",
        );
        return {};
      }
      final (fileId, token) = (settings.fileId, settings.token);
      if (fileId == null || token == null) {
        logger.warn(
          "Assets are downloaded from Figma, so they need a fileId and a "
          "token. Skipping assets.",
        );
        return {};
      }

      final repo = ref.watch(assetsRepositoryProvider);
      final assetsProgress = logger.progress("Downloading assets...");

      try {
        // Scale must be a number between 0.01 and 4
        if (assetSettings.nodes.entries.any(
          (e) => e.value.scales.any((s) => s < 0.01 || s > 4),
        )) {
          logger.warn(
            """
Figma only supports scale values between 0.01 and 4, values out of this range will be ignored""",
          );
        }

        final assets = await repo.fetchAndSaveAssets(
          fileId: fileId,
          token: token,
          nodeSettings: assetSettings.nodes,
          outputDir: Directory('${settings.path}/assets'),
        );
        assetsProgress.update('Download complete.');
        if (assets.values.any((l) => l.contains(null))) {
          logger.warn(
            '''
Some assets failed to render. This may be due to: 
  - Invalid node IDs  
  - Nodes with no renderable components (e.g., invisible nodes or nodes with 0% opacity)
  ''',
          );
          for (final asset in assets.entries.where(
            (e) => e.value.contains(null),
          )) {
            logger.warn('${asset.key} could not be rendered');
          }
        }

        // Remove all entries where rendering failed.
        final successAssets = {
          for (final entry in assets.entries)
            // Create a filtered list without nulls
            if (entry.value.whereType<String>().isNotEmpty)
              entry.key: entry.value.whereType<String>().toList(),
        };

        if (successAssets.isEmpty) {
          assetsProgress.fail("No assets downloaded");
          return {};
        } else {
          assetsProgress.complete(
            "Downloaded ${successAssets.length} assets",
          );
          return successAssets;
        }
      } on AssetsException catch (e) {
        assetsProgress.fail("Failed to download assets: ${e.message}");
        return {};
      } on Object catch (e) {
        assetsProgress.fail(
          "Failed to download assets for unknown reason ($e)",
        );
        return {};
      }
    });

/// Provides a Iterable of all styles obtained from the file in
/// [FigmageSettings].
///
/// This provider doesn't filter for anything yet.
final stylesProvider =
    FutureProvider.family<Iterable<DesignStyle>, FigmageSettings>((
      ref,
      settings,
    ) async {
      if (settings.fileId == null || settings.token == null) {
        return [];
      }
      final fileId = settings.fileId!;
      final token = settings.token!;
      final logger = ref.watch(loggerProvider);
      final repo = ref.watch(stylesRepositoryProvider);
      final stylesProgress = logger.progress("Fetching all styles...");

      void onStylesProgress(String message) {
        stylesProgress.update(message);
      }

      final List<DesignStyle<dynamic>> styles;
      try {
        styles = await repo.getStyles(
          fileId: fileId,
          token: token,
          fromLibrary: settings.config.stylesFromLibrary,
          onProgress: onStylesProgress,
        );
      } on StylesException catch (e) {
        stylesProgress.fail("Failed to fetch styles: ${e.message}");
        rethrow;
      } catch (e) {
        stylesProgress.fail("Failed to fetch styles for unknown reason ($e)");
        rethrow;
      }

      switch (styles) {
        case []:
          stylesProgress.fail("No styles found");
          throw ArgumentError.value(
            styles,
            "styles",
            "No styles found in file $fileId",
          );
        case [...]:
          _warnAboutDuplicateStyleNames(logger, styles);
          stylesProgress.complete("Found ${styles.length} styles");
          return styles;
      }
    });

void _warnAboutDuplicateStyleNames(
  Logger logger,
  Iterable<DesignStyle<dynamic>> styles,
) {
  final duplicates = groupBy(
    styles,
    (style) => style.fullName,
  ).entries.where((entry) => entry.value.length > 1).toList();
  if (duplicates.isEmpty) {
    return;
  }

  final warning = StringBuffer(
    'Detected duplicate style names from Figma. '
    'Figmage will append Variant suffixes (Variant2, Variant3, ...) '
    'to keep the generated members unique:\n',
  );
  for (final entry in duplicates) {
    final nodeIds = entry.value.map((style) => style.id).join(', ');
    warning.writeln(' - ${entry.key} (node IDs: $nodeIds)');
  }
  logger.warn(warning.toString().trimRight());
}
