import 'dart:async';

import 'package:args/args.dart';
import 'package:figmage/src/commands/shared/forge_settings_providers.dart';
import 'package:figmage/src/domain/models/figmage_settings.dart';
import 'package:figmage/src/domain/providers/design_token_providers.dart';
import 'package:figmage/src/domain/providers/figmage_package_generator_providers.dart';
import 'package:figmage/src/domain/providers/file_writer_providers.dart';
import 'package:figmage/src/domain/providers/generator_providers.dart';
import 'package:figmage/src/domain/providers/library_provider.dart';
import 'package:figmage/src/domain/providers/logger_providers.dart';
import 'package:figmage/src/domain/providers/post_generation_providers.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:riverpod/riverpod.dart';

/// Provides the [GenerationNotifier] state
final generationStateProvider = AsyncNotifierProvider.autoDispose
    .family<GenerationNotifier, ExitCode, ArgResults>(
      GenerationNotifier.new,
    );

/// The notifier for the forge command
class GenerationNotifier extends AsyncNotifier<ExitCode> {
  /// Creates a [GenerationNotifier] for the given command line [arg]s.
  GenerationNotifier(this.arg);

  /// The parsed command line arguments of the forge command.
  final ArgResults arg;

  @override
  Future<ExitCode> build() async {
    final logger = ref.watch(loggerProvider);

    final FigmageSettings settings;

    try {
      settings = await ref.watch(settingsProvider(arg).future);
    } catch (e) {
      logger.err("Not all settings are present ($e)");
      rethrow;
    }

    try {
      await ref.watch(
        filteredTokensProvider(settings).future,
      );
    } catch (e) {
      logger.err(
        "No tokens could be obtained from the configured sources.",
      );
      if (settings.config.stylesFromLibrary && settings.fileId != null) {
        logger.warn(
          "Make sure you have published the file's library, "
          "or set stylesFromLibrary to false.",
        );
      }

      rethrow;
    }

    final generatedFiles = await ref.watch(
      generatedPackageProvider(settings).future,
    );

    final generatorsByFiles = await ref.watch(
      generatorsProvider(settings).future,
    );

    final codeByFile = ref.watch(librariesProvider(generatorsByFiles));

    // write the files
    await ref.watch(
      fileWriterProvider(codeByFile).future,
    );

    try {
      await ref.watch(postGenerationTasksProvider(generatedFiles).future);
    } on Object catch (e) {
      logger.warn("Failed to run post generation tasks: $e");
    }

    return ExitCode.success;
  }
}
