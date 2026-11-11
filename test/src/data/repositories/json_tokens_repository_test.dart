import 'dart:convert';
import 'dart:io';

import 'package:figmage/src/data/repositories/json_tokens_repository.dart';
import 'package:figmage/src/domain/models/design_token.dart';
import 'package:figmage/src/domain/models/typography/typography.dart';
import 'package:figmage/src/domain/models/variable/alias_or/alias_or.dart';
import 'package:test/test.dart';

void main() {
  group('FileJsonTokensRepository', () {
    late Directory tempDir;
    late FileJsonTokensRepository sut;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'figmage_json_tokens_',
      );
      sut = const FileJsonTokensRepository();
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('requires exactly one resolver manifest path', () async {
      final resolverA = await _writeResolver(
        tempDir,
        setRefs: {
          'global': './global.json',
        },
      );
      final resolverB = await _writeResolver(
        tempDir,
        name: 'resolver_b.json',
        setRefs: {
          'global': './global.json',
        },
      );

      await expectLater(
        () => sut.getTokens(paths: [resolverA.path, resolverB.path]),
        throwsA(isA<ArgumentError>()),
      );
    });

    test(
      'throws when resolver references unknown set in resolution order',
      () async {
        final resolverFile = File('${tempDir.path}/resolver.json');
        await resolverFile.writeAsString(
          jsonEncode({
            'version': '2025.10',
            'sets': {
              'global': {r'$ref': './global.json'},
            },
            'resolutionOrder': ['global', 'missing'],
          }),
        );

        await expectLater(
          () => sut.getTokens(paths: [resolverFile.path]),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test('throws when resolver references missing set file', () async {
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'global': './missing.json',
        },
      );

      await expectLater(
        () => sut.getTokens(paths: [resolverFile.path]),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('parses modes and collections through resolver manifest', () async {
      await _writeJsonFile(
        tempDir,
        'tokens.json',
        {
          'ds': {
            'light': {
              'colors': {
                'primary': {
                  r'$type': 'color',
                  r'$value': '#ffffff',
                },
              },
            },
            'dark': {
              'colors': {
                'primary': {
                  r'$type': 'color',
                  r'$value': '#000000',
                },
              },
            },
            'gap': {
              r'$type': 'number',
              r'$value': 12,
            },
          },
        },
      );
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'base': './tokens.json',
        },
      );

      final tokens = await sut.getTokens(paths: [resolverFile.path]);
      final colorTokens = tokens.whereType<DesignToken<int>>().toList();
      final numberTokens = tokens.whereType<DesignToken<double>>().toList();

      final primary = colorTokens.singleWhere(
        (token) => token.fullName.endsWith('ds/colors/primary'),
      );
      expect(primary.valuesByModeName.keys, containsAll(['light', 'dark']));

      final gap = numberTokens.singleWhere(
        (token) => token.fullName.endsWith('ds/gap'),
      );
      expect(gap.collectionName, 'base');
      expect(gap.valuesByModeName.keys, contains(''));
    });

    test('resolves same-file curly aliases', () async {
      await _writeJsonFile(
        tempDir,
        'aliases.json',
        {
          'Color Primitives': {
            'Value': {
              'stone': {
                '50': {
                  r'$type': 'color',
                  r'$value': '#fafafa',
                },
              },
            },
          },
          'Color Aliases': {
            'Pressed': {
              r'$type': 'color',
              r'$value': '{Color Primitives.Value.stone.50}',
            },
          },
        },
      );
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'aliases': './aliases.json',
        },
      );

      final tokens = await sut.getTokens(paths: [resolverFile.path]);
      final aliasToken = tokens.whereType<DesignToken<int>>().singleWhere(
        (token) => token.fullName.endsWith('Color Aliases/Pressed'),
      );

      expect(aliasToken.valuesByModeName['']!.resolveValue, 0xfffafafa);
      expect(aliasToken.valuesByModeName[''], isA<Alias<int>>());
    });

    test(
      'skips gradients and unsupported token types with a diagnostic',
      () async {
        await _writeJsonFile(
          tempDir,
          'global.json',
          {
            'Harvest Gradient': {
              r'$type': 'color',
              r'$value': 'linear-gradient(90deg, #ff54320d 0%, #ff5432 100%)',
            },
            'Glow': {
              r'$type': 'boxShadow',
              r'$value': {
                'color': '#a21300',
                'type': 'dropShadow',
                'x': 0,
                'y': 0,
                'blur': 10,
                'spread': 0,
              },
            },
            'Scout White': {
              r'$type': 'color',
              r'$value': '#ffffff',
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {'global': './global.json'},
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );

        expect(
          tokens.map((token) => token.fullName),
          [endsWith('Scout White')],
        );
        expect(diagnostics, hasLength(2));
        expect(
          diagnostics,
          contains(contains('gradients are not supported')),
        );
        expect(
          diagnostics,
          contains(contains('token type "boxShadow" is not supported')),
        );
      },
    );

    group('skipped tokens', () {
      const gradient = 'linear-gradient(90deg, #ffffff 0%, #000000 100%)';
      Map<String, Object?> color(String value) => {
        r'$type': 'color',
        r'$value': value,
      };

      test('do not change mode detection for their siblings', () async {
        await _writeJsonFile(tempDir, 'theme.json', {
          'Theme': {
            'Light': {'Bg': color('#ffffff'), 'Hero': color(gradient)},
            'Dark': {'Bg': color('#000000'), 'Hero': color('#111111')},
          },
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {'s': './theme.json'},
        );

        final tokens = await sut.getTokens(paths: [resolverFile.path]);

        final byName = {for (final token in tokens) token.fullName: token};
        expect(byName.keys, unorderedEquals(['s/Theme/Bg', 's/Theme/Hero']));
        expect(
          byName['s/Theme/Bg']!.valuesByModeName.keys,
          unorderedEquals(['Light', 'Dark']),
        );
        expect(byName['s/Theme/Hero']!.valuesByModeName.keys, ['Dark']);
      });

      test(
        'leave a reference unresolved when the winning definition is skipped',
        () async {
          await _writeJsonFile(tempDir, 'base.json', {
            'Brand': {'Bg': color('#ffffff')},
          });
          await _writeJsonFile(tempDir, 'theme.json', {
            'Brand': {'Bg': color(gradient)},
            'Button': color('{Brand.Bg}'),
          });
          final resolverFile = await _writeResolver(
            tempDir,
            setRefs: {'base': './base.json', 'theme': './theme.json'},
          );

          final diagnostics = <String>[];
          final tokens = await sut.getTokens(
            paths: [resolverFile.path],
            onDiagnostic: diagnostics.add,
          );

          final button = tokens.singleWhere(
            (token) => token.fullName == 'theme/Button',
          );
          expect(button.valuesByModeName['']!.resolveValue, isNull);
          expect(
            diagnostics,
            contains(
              allOf(
                contains('"{Brand.Bg}" at Button'),
                contains('which is skipped: gradients are not supported'),
              ),
            ),
          );
        },
      );

      test('fail the run for unknown token types', () async {
        await _writeJsonFile(tempDir, 'global.json', {
          'Typo': {r'$type': 'colour', r'$value': '#ffffff'},
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {'global': './global.json'},
        );

        await expectLater(
          () => sut.getTokens(paths: [resolverFile.path]),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('Unsupported token type "colour"'),
            ),
          ),
        );
      });

      test('cover shadow, gradient and motion types', () async {
        const types = [
          'boxShadow',
          'shadow',
          'gradient',
          'cubicBezier',
          'spring',
          'duration',
          'transition',
        ];
        await _writeJsonFile(tempDir, 'global.json', {
          for (final type in types) type: {r'$type': type, r'$value': 0},
          'Kept': color('#ffffff'),
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {'global': './global.json'},
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );

        expect(tokens.map((token) => token.fullName), ['global/Kept']);
        for (final type in types) {
          expect(
            diagnostics,
            contains(contains('token type "$type" is not supported')),
          );
        }
      });

      test('explain references to them precisely', () async {
        await _writeJsonFile(tempDir, 'global.json', {
          'Gradient': color(gradient),
          'Glow': {
            r'$type': 'boxShadow',
            r'$value': {'color': '#a21300', 'blur': 10},
          },
          'FromGradient': color('{Gradient}'),
          'FromShadow': color('{Glow}'),
          'Body': {
            r'$type': 'typography',
            r'$value': {'fontFamily': '{Gradient}', 'fontSize': 16},
          },
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {'global': './global.json'},
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );

        final byName = {for (final token in tokens) token.fullName: token};
        expect(
          byName['global/FromGradient']!.valuesByModeName['']!.resolveValue,
          isNull,
        );
        expect(
          byName['global/Body']!.valuesByModeName['']!.resolveValue,
          isNull,
        );
        expect(
          diagnostics,
          containsAll([
            allOf(
              contains('"{Gradient}" at FromGradient'),
              contains('references Gradient'),
              contains('which is skipped: gradients are not supported'),
            ),
            allOf(
              contains('"{Gradient}" at Body'),
              contains('which is skipped: gradients are not supported'),
            ),
            allOf(
              contains('Type mismatch for reference "{Glow}" at FromShadow'),
              contains('expected color, got boxShadow'),
            ),
          ]),
        );
        expect(diagnostics, isNot(contains(contains('Unresolved reference'))));
      });

      test('detect gradients in any case and with vendor prefixes', () async {
        await _writeJsonFile(tempDir, 'global.json', {
          'Upper': color('Linear-Gradient(90deg, #fff 0%, #000 100%)'),
          'Webkit': color('-webkit-linear-gradient(90deg, #fff 0%, #000 100%)'),
          'Radial': color('  REPEATING-RADIAL-GRADIENT(#fff, #000)'),
          'Kept': color('#ffffff'),
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {'global': './global.json'},
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );

        expect(tokens.map((token) => token.fullName), ['global/Kept']);
        expect(
          diagnostics.where((m) => m.contains('gradients are not supported')),
          hasLength(3),
        );
      });
    });

    test('resolves curly aliases across resolver files', () async {
      await _writeJsonFile(
        tempDir,
        'primitives.json',
        {
          'Value': {
            'stone': {
              '50': {
                r'$type': 'color',
                r'$value': '#fafafa',
              },
            },
          },
        },
      );
      await _writeJsonFile(
        tempDir,
        'aliases.json',
        {
          'Color Aliases': {
            'Pressed': {
              r'$type': 'color',
              r'$value': '{Color Primitives.Value.stone.50}',
            },
          },
        },
      );
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'Color Primitives': './primitives.json',
          'Color Aliases': './aliases.json',
        },
      );

      final diagnostics = <String>[];
      final tokens = await sut.getTokens(
        paths: [resolverFile.path],
        onDiagnostic: diagnostics.add,
      );

      final aliasToken = tokens.whereType<DesignToken<int>>().singleWhere(
        (token) => token.fullName.endsWith('Color Aliases/Pressed'),
      );

      expect(aliasToken.valuesByModeName['']!.resolveValue, 0xfffafafa);
      expect(aliasToken.valuesByModeName[''], isA<Alias<int>>());
      expect(diagnostics, isEmpty);
    });

    test(
      'marks missing curly aliases as unresolved and reports diagnostics',
      () async {
        await _writeJsonFile(
          tempDir,
          'aliases.json',
          {
            'Color Aliases': {
              'Pressed': {
                r'$type': 'color',
                r'$value': '{Color Primitives.Value.stone.50}',
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'aliases': './aliases.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );

        final aliasToken = tokens.whereType<DesignToken<int>>().singleWhere(
          (token) => token.fullName.endsWith('Color Aliases/Pressed'),
        );

        expect(aliasToken.valuesByModeName['']!.resolveValue, isNull);
        expect(aliasToken.valuesByModeName[''], isA<AliasUnresolved<int>>());
        expect(diagnostics.join('\n'), contains('Unresolved reference'));
      },
    );

    test(
      'resolves a path defined by several sets to the last one in '
      'resolution order',
      () async {
        await _writeJsonFile(
          tempDir,
          'primitives_a.json',
          {
            'Color Primitives': {
              'Value': {
                'stone': {
                  '50': {
                    r'$type': 'color',
                    r'$value': '#fafafa',
                  },
                },
              },
            },
          },
        );
        await _writeJsonFile(
          tempDir,
          'primitives_b.json',
          {
            'Color Primitives': {
              'Value': {
                'stone': {
                  '50': {
                    r'$type': 'color',
                    r'$value': '#f0f0f0',
                  },
                },
              },
            },
          },
        );
        await _writeJsonFile(
          tempDir,
          'aliases.json',
          {
            'Color Aliases': {
              'Pressed': {
                r'$type': 'color',
                r'$value': '{Color Primitives.Value.stone.50}',
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'Color Primitives A': './primitives_a.json',
            'Color Primitives B': './primitives_b.json',
            'aliases': './aliases.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final aliasToken = tokens.whereType<DesignToken<int>>().singleWhere(
          (token) => token.fullName.endsWith('Color Aliases/Pressed'),
        );

        // primitives_b.json is later in the resolution order, so its #f0f0f0
        // shadows the #fafafa that primitives_a.json declared at the same path.
        expect(aliasToken.valuesByModeName['']!.resolveValue, 0xfff0f0f0);
        expect(diagnostics, isEmpty);
      },
    );

    test(
      'resolves curly aliases that omit the set name',
      () async {
        await _writeJsonFile(tempDir, 'primitives.json', {
          'Value': {
            'stone': {
              '55': {r'$type': 'color', r'$value': '#535c61'},
            },
          },
        });
        await _writeJsonFile(tempDir, 'aliases.json', {
          'Value': {
            'Border': {
              'Primary': {r'$type': 'color', r'$value': '{Value.stone.55}'},
            },
          },
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'Color Primitives': './primitives.json',
            'Color Aliases': './aliases.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final aliasToken = tokens.whereType<DesignToken<int>>().singleWhere(
          (token) => token.fullName.endsWith('Value/Border/Primary'),
        );

        expect(aliasToken.valuesByModeName['']!.resolveValue, 0xff535c61);
        expect(diagnostics, isEmpty);
      },
    );

    test(
      'reads a 2025.10 resolver with sources arrays and pointer '
      'resolutionOrder entries',
      () async {
        await _writeJsonFile(tempDir, 'ramp.json', {
          'Value': {
            'stone': {
              '55': {r'$type': 'color', r'$value': '#535c61'},
            },
          },
        });
        await _writeJsonFile(tempDir, 'semantic.json', {
          'Value': {
            'semantic': {
              'Red': {r'$type': 'color', r'$value': '#ff1c1c'},
            },
          },
        });
        await _writeJsonFile(tempDir, 'aliases.json', {
          'Value': {
            'Border': {
              'Primary': {r'$type': 'color', r'$value': '{Value.stone.55}'},
            },
          },
        });
        final resolverFile = File('${tempDir.path}/resolver.json');
        await resolverFile.writeAsString(
          jsonEncode({
            'version': '2025.10',
            'sets': {
              // One set drawing from two files, which the old shape could not
              // express.
              'Color Primitives': {
                'sources': [
                  {r'$ref': './ramp.json'},
                  {r'$ref': './semantic.json'},
                ],
              },
              'Color Aliases': {
                'sources': [
                  {r'$ref': './aliases.json'},
                ],
              },
            },
            'resolutionOrder': [
              {r'$ref': '#/sets/Color Primitives'},
              {r'$ref': '#/sets/Color Aliases'},
            ],
          }),
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final names = tokens.map((token) => token.fullName).toSet();

        expect(
          tokens
              .whereType<DesignToken<int>>()
              .singleWhere(
                (token) => token.fullName.endsWith('Value/Border/Primary'),
              )
              .valuesByModeName['']!
              .resolveValue,
          0xff535c61,
        );
        expect(
          names.any((name) => name.endsWith('Value/semantic/Red')),
          isTrue,
        );
        expect(diagnostics, isEmpty);
      },
    );

    test(
      'rejects a resolutionOrder entry pointing at a modifier',
      () async {
        await _writeJsonFile(tempDir, 'ramp.json', {
          'Value': {
            'stone': {
              '55': {r'$type': 'color', r'$value': '#535c61'},
            },
          },
        });
        final resolverFile = File('${tempDir.path}/resolver.json');
        await resolverFile.writeAsString(
          jsonEncode({
            'version': '2025.10',
            'sets': {
              'Color Primitives': {
                'sources': [
                  {r'$ref': './ramp.json'},
                ],
              },
            },
            'resolutionOrder': [
              {r'$ref': '#/sets/Color Primitives'},
              {r'$ref': '#/modifiers/theme'},
            ],
          }),
        );

        expect(
          () => sut.getTokens(paths: [resolverFile.path]),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              contains('no modifier support'),
            ),
          ),
        );
      },
    );

    test(
      'resolves references used for a single property of a composite value',
      () async {
        await _writeJsonFile(tempDir, 'font.json', {
          'Value': {
            'Family': {
              'Scout Sans': {r'$type': 'text', r'$value': 'ScoutSansV4'},
            },
            'Size': {
              'Body': {r'$type': 'number', r'$value': 40},
            },
          },
        });
        await _writeJsonFile(tempDir, 'typescale.json', {
          'VUX': {
            'Body 1': {
              r'$type': 'typography',
              r'$value': {
                'fontFamily': '{Value.Family.Scout Sans}',
                'fontSize': '{Value.Size.Body}',
                'fontWeight': 400,
                'letterSpacing': 0,
                'lineHeight': 53,
              },
            },
          },
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'Font': './font.json',
            'Typescale': './typescale.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final typography = tokens
            .whereType<DesignToken<Typography>>()
            .single
            .valuesByModeName['']!
            .resolveValue!;

        expect(typography.fontFamily, 'ScoutSansV4');
        expect(typography.fontSize, 40.0);
        expect(diagnostics, isEmpty);
      },
    );

    test('reads line heights as Figma reports them', () async {
      Map<String, Object> style(Object lineHeight) => {
        r'$type': 'typography',
        r'$value': {
          'fontFamily': 'Scout Sans',
          'fontSize': 120,
          'lineHeight': lineHeight,
        },
      };
      await _writeJsonFile(tempDir, 'typescale.json', {
        'Line Height': {
          'Display': {r'$type': 'number', r'$value': 128},
        },
        'Styles': {
          'Pixels': style(128),
          'PixelString': style('128px'),
          'Percent': style('120%'),
          'Auto': style('AUTO'),
          'Unit': style({'value': 150, 'unit': 'PERCENT'}),
          'Reference': style('{Line Height.Display}'),
        },
      });
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {'Typescale': './typescale.json'},
      );

      final diagnostics = <String>[];
      final tokens = await sut.getTokens(
        paths: [resolverFile.path],
        onDiagnostic: diagnostics.add,
      );
      double? heightOf(String name) => tokens
          .whereType<DesignToken<Typography>>()
          .singleWhere((token) => token.fullName.endsWith(name))
          .valuesByModeName['']!
          .resolveValue!
          .height;

      expect(heightOf('Pixels'), closeTo(128 / 120, 1e-9));
      expect(heightOf('PixelString'), closeTo(128 / 120, 1e-9));
      expect(heightOf('Percent'), closeTo(1.2, 1e-9));
      expect(heightOf('Auto'), isNull);
      expect(heightOf('Unit'), closeTo(1.5, 1e-9));
      expect(heightOf('Reference'), closeTo(128 / 120, 1e-9));
      expect(diagnostics, isEmpty);
    });

    test(
      'reports a composite property whose reference cannot be resolved',
      () async {
        await _writeJsonFile(tempDir, 'typescale.json', {
          'VUX': {
            'Body 1': {
              r'$type': 'typography',
              r'$value': {
                'fontFamily': '{Value.Family.Missing}',
                'fontSize': 40,
              },
            },
          },
        });
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {'Typescale': './typescale.json'},
        );

        final diagnostics = <String>[];
        await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );

        expect(
          diagnostics.join('\n'),
          contains('Unresolved reference "{Value.Family.Missing}"'),
        );
      },
    );

    test(
      r'resolves cross-file references using $ref and JSON pointer',
      () async {
        await _writeJsonFile(
          tempDir,
          'primitives.json',
          {
            'Color Primitives': {
              'Value': {
                'stone': {
                  '50': {
                    r'$type': 'color',
                    r'$value': '#fafafa',
                  },
                },
              },
            },
          },
        );
        await _writeJsonFile(
          tempDir,
          'aliases.json',
          {
            'Color Aliases': {
              'Pressed': {
                r'$type': 'color',
                r'$value': {
                  r'$ref': './primitives.json#/Color Primitives/Value/stone/50',
                },
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'primitives': './primitives.json',
            'aliases': './aliases.json',
          },
        );

        final tokens = await sut.getTokens(paths: [resolverFile.path]);
        final aliasToken = tokens.whereType<DesignToken<int>>().singleWhere(
          (token) => token.fullName.endsWith('Color Aliases/Pressed'),
        );

        expect(aliasToken.valuesByModeName['']!.resolveValue, 0xfffafafa);
        expect(aliasToken.valuesByModeName[''], isA<Alias<int>>());
      },
    );

    test(
      r'maps $ref JSON pointers targeting token $value to the owning token',
      () async {
        await _writeJsonFile(
          tempDir,
          'primitives.json',
          {
            'Color Primitives': {
              'Value': {
                'stone': {
                  '50': {
                    r'$type': 'color',
                    r'$value': '#fafafa',
                  },
                },
              },
            },
          },
        );
        await _writeJsonFile(
          tempDir,
          'aliases.json',
          {
            'Color Aliases': {
              'Pressed': {
                r'$type': 'color',
                r'$value': {
                  r'$ref':
                      r'./primitives.json#/Color Primitives/Value/stone/50/$value',
                },
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'primitives': './primitives.json',
            'aliases': './aliases.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final aliasToken = tokens.whereType<DesignToken<int>>().singleWhere(
          (token) => token.fullName.endsWith('Color Aliases/Pressed'),
        );

        expect(aliasToken.valuesByModeName['']!.resolveValue, 0xfffafafa);
        expect(aliasToken.valuesByModeName[''], isA<Alias<int>>());
        expect(diagnostics, isEmpty);
      },
    );

    test(
      r'marks $ref to non-token pointer as unresolved and reports diagnostics',
      () async {
        await _writeJsonFile(
          tempDir,
          'primitives.json',
          {
            'Color Primitives': {
              'Value': {
                'stone': {
                  '50': {
                    r'$type': 'color',
                    r'$value': '#fafafa',
                  },
                },
              },
            },
          },
        );
        await _writeJsonFile(
          tempDir,
          'aliases.json',
          {
            'Color Aliases': {
              'Pressed': {
                r'$type': 'color',
                r'$value': {
                  r'$ref':
                      r'./primitives.json#/Color Primitives/Value/stone/50/$type',
                },
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'primitives': './primitives.json',
            'aliases': './aliases.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final token = tokens.whereType<DesignToken<int>>().singleWhere(
          (t) => t.fullName.endsWith('Color Aliases/Pressed'),
        );

        expect(token.valuesByModeName['']!.resolveValue, isNull);
        expect(token.valuesByModeName[''], isA<AliasUnresolved<int>>());
        expect(diagnostics.join('\n'), contains('non-token location'));
      },
    );

    test(r'marks malformed JSON pointers in $ref as unresolved', () async {
      await _writeJsonFile(
        tempDir,
        'primitives.json',
        {
          'Color Primitives': {
            'Value': {
              'stone': {
                '50': {
                  r'$type': 'color',
                  r'$value': '#fafafa',
                },
              },
            },
          },
        },
      );
      await _writeJsonFile(
        tempDir,
        'aliases.json',
        {
          'Color Aliases': {
            'Pressed': {
              r'$type': 'color',
              r'$value': {
                r'$ref': './primitives.json#/Color~2Primitives/Value/stone/50',
              },
            },
          },
        },
      );
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'primitives': './primitives.json',
          'aliases': './aliases.json',
        },
      );

      final diagnostics = <String>[];
      final tokens = await sut.getTokens(
        paths: [resolverFile.path],
        onDiagnostic: diagnostics.add,
      );
      final token = tokens.whereType<DesignToken<int>>().singleWhere(
        (t) => t.fullName.endsWith('Color Aliases/Pressed'),
      );

      expect(token.valuesByModeName['']!.resolveValue, isNull);
      expect(token.valuesByModeName[''], isA<AliasUnresolved<int>>());
      expect(diagnostics.join('\n'), contains('Invalid JSON pointer'));
    });

    test('keeps unresolved on type mismatch and reports diagnostics', () async {
      await _writeJsonFile(
        tempDir,
        'numbers.json',
        {
          'Spacing': {
            'sm': {
              r'$type': 'number',
              r'$value': 4,
            },
          },
        },
      );
      await _writeJsonFile(
        tempDir,
        'colors.json',
        {
          'Colors': {
            'primary': {
              r'$type': 'color',
              r'$value': {
                r'$ref': './numbers.json#/Spacing/sm',
              },
            },
          },
        },
      );
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'numbers': './numbers.json',
          'colors': './colors.json',
        },
      );

      final diagnostics = <String>[];
      final tokens = await sut.getTokens(
        paths: [resolverFile.path],
        onDiagnostic: diagnostics.add,
      );
      final token = tokens.whereType<DesignToken<int>>().singleWhere(
        (t) => t.fullName.endsWith('Colors/primary'),
      );

      expect(token.valuesByModeName['']!.resolveValue, isNull);
      expect(diagnostics.join('\n'), contains('Type mismatch'));
    });

    test('marks cyclic aliases unresolved and reports diagnostics', () async {
      await _writeJsonFile(
        tempDir,
        'cycle.json',
        {
          'A': {
            r'$type': 'color',
            r'$value': '{B}',
          },
          'B': {
            r'$type': 'color',
            r'$value': '{A}',
          },
        },
      );
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'cycle': './cycle.json',
        },
      );

      final diagnostics = <String>[];
      final tokens = await sut.getTokens(
        paths: [resolverFile.path],
        onDiagnostic: diagnostics.add,
      );
      final tokenA = tokens.whereType<DesignToken<int>>().singleWhere(
        (t) => t.fullName.endsWith('A'),
      );

      expect(tokenA.valuesByModeName['']!.resolveValue, isNull);
      expect(diagnostics.join('\n'), contains('Cycle detected'));
    });

    test(
      'marks cross-file cyclic aliases unresolved and reports diagnostics',
      () async {
        await _writeJsonFile(
          tempDir,
          'a.json',
          {
            'A': {
              r'$type': 'color',
              r'$value': {
                r'$ref': './b.json#/B',
              },
            },
          },
        );
        await _writeJsonFile(
          tempDir,
          'b.json',
          {
            'B': {
              r'$type': 'color',
              r'$value': {
                r'$ref': './a.json#/A',
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'a': './a.json',
            'b': './b.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final tokenA = tokens.whereType<DesignToken<int>>().singleWhere(
          (t) => t.fullName.endsWith('A'),
        );

        expect(tokenA.valuesByModeName['']!.resolveValue, isNull);
        expect(diagnostics.join('\n'), contains('Cycle detected'));
      },
    );

    test('parses typography values and defaults', () async {
      await _writeJsonFile(
        tempDir,
        'typography.json',
        {
          'ds': {
            'light': {
              'text': {
                r'$type': 'typography',
                r'$value': {
                  'fontFamily': 'Inter',
                  'fontSize': 16,
                  'fontWeight': 463,
                  'textDecoration': 'underline',
                },
              },
            },
            'dark': {
              'text': {
                r'$type': 'typography',
                r'$value': {
                  'fontFamily': 'Inter',
                  'fontSize': 12,
                  'fontWeight': 700,
                  'letterSpacing': {'value': 0.5},
                  'lineHeight': {'value': 24, 'unit': 'px'},
                },
              },
            },
          },
        },
      );
      final resolverFile = await _writeResolver(
        tempDir,
        setRefs: {
          'typography': './typography.json',
        },
      );

      final tokens = await sut.getTokens(paths: [resolverFile.path]);
      final typographyToken = tokens
          .whereType<DesignToken<Typography>>()
          .singleWhere((token) => token.fullName.endsWith('ds/text'));

      final light = typographyToken.valuesByModeName['light']!.resolveValue!;
      expect(light.fontFamily, 'Inter');
      expect(light.fontSize, 16);
      expect(light.fontWeight, 463);
      expect(light.letterSpacing, 1.0);
      expect(light.height, isNull);
      expect(light.decoration, TextDecoration.underline);

      final dark = typographyToken.valuesByModeName['dark']!.resolveValue!;
      expect(dark.fontWeight, 700);
      expect(dark.letterSpacing, 0.5);
      expect(dark.height, 2);
    });

    test(
      'clamps out-of-range typography fontWeight values '
      'and reports diagnostics',
      () async {
        await _writeJsonFile(
          tempDir,
          'typography.json',
          {
            'ds': {
              'light': {
                'text': {
                  r'$type': 'typography',
                  r'$value': {
                    'fontFamily': 'Inter',
                    'fontSize': 16,
                    'fontWeight': 0,
                  },
                },
              },
              'dark': {
                'text': {
                  r'$type': 'typography',
                  r'$value': {
                    'fontFamily': 'Inter',
                    'fontSize': 16,
                    'fontWeight': 1200,
                  },
                },
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'typography': './typography.json',
          },
        );

        final diagnostics = <String>[];
        final tokens = await sut.getTokens(
          paths: [resolverFile.path],
          onDiagnostic: diagnostics.add,
        );
        final typographyToken = tokens
            .whereType<DesignToken<Typography>>()
            .singleWhere((token) => token.fullName.endsWith('ds/text'));
        final light = typographyToken.valuesByModeName['light']!.resolveValue!;
        final dark = typographyToken.valuesByModeName['dark']!.resolveValue!;

        expect(light.fontWeight, 1);
        expect(dark.fontWeight, 1000);
        expect(
          diagnostics.join('\n'),
          contains('Clamped fontWeight from 0.0 to 1'),
        );
        expect(
          diagnostics.join('\n'),
          contains('Clamped fontWeight from 1200.0 to 1000'),
        );
      },
    );

    test(
      'disables modes and keeps mixed-schema branches in one collection',
      () async {
        await _writeJsonFile(
          tempDir,
          'theme.json',
          {
            'colors': {
              'light': {
                'surface': {r'$type': 'color', r'$value': '#ffffff'},
                'text': {r'$type': 'color', r'$value': '#111111'},
              },
              'dark': {
                'surface': {r'$type': 'color', r'$value': '#000000'},
                'text': {r'$type': 'color', r'$value': '#f0f0f0'},
              },
              'compact': {
                'badge': {r'$type': 'color', r'$value': '#ff0000'},
              },
            },
          },
        );
        final resolverFile = await _writeResolver(
          tempDir,
          setRefs: {
            'theme': './theme.json',
          },
        );

        final tokens = await sut.getTokens(paths: [resolverFile.path]);
        final colorTokens = tokens.whereType<DesignToken<int>>().toList();
        final collectionNames = colorTokens
            .map((token) => token.collectionName)
            .toSet();
        final names = colorTokens.map((token) => token.name).toSet();
        final modeKeys = colorTokens
            .expand((token) => token.valuesByModeName.keys)
            .toSet();

        expect(collectionNames, {'theme/colors'});
        expect(names, {
          'light/surface',
          'light/text',
          'dark/surface',
          'dark/text',
          'compact/badge',
        });
        expect(modeKeys, {''});
      },
    );
  });
}

Future<File> _writeResolver(
  Directory dir, {
  required Map<String, String> setRefs,
  String name = 'resolver.json',
}) async {
  final file = File('${dir.path}/$name');
  await file.writeAsString(
    jsonEncode({
      'version': '2025.10',
      'sets': {
        for (final entry in setRefs.entries) entry.key: {r'$ref': entry.value},
      },
      'resolutionOrder': setRefs.keys.toList(),
    }),
  );
  return file;
}

Future<File> _writeJsonFile(
  Directory dir,
  String name,
  Map<String, Object?> content,
) async {
  final file = File('${dir.path}/$name');
  await file.writeAsString(jsonEncode(content));
  return file;
}
