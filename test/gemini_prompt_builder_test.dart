import 'package:flutter_test/flutter_test.dart';

import 'package:lensiq/cubit/lens_state.dart';
import 'package:lensiq/services/gemini_prompt_builder.dart';

void main() {
  const builder = GeminiPromptBuilder();

  test('Builds prompts for all AnalysisMode and AiLanguage values', () {
    for (final mode in AnalysisMode.values) {
      for (final language in AiLanguage.values) {
        final spec = builder.build(
          mode: mode,
          language: language,
          outputLength: OutputLength.short,
        );

        expect(spec.systemInstruction, contains('HIGHLIGHT:'));
        expect(spec.systemInstruction, contains('Markdown'));
        expect(spec.systemInstruction, contains(language.label));
        expect(spec.systemInstruction, contains('concise'));
        expect(spec.userPrompt, contains(mode.label));
      }
    }
  });

  test('Includes custom user prompt in Ask Anything and optional focus', () {
    final askSpec = builder.build(
      mode: AnalysisMode.askAnything,
      language: AiLanguage.hindi,
      outputLength: OutputLength.detailed,
      customPrompt: 'Convert these prices to INR',
    );

    expect(askSpec.systemInstruction, contains('Hindi'));
    expect(askSpec.systemInstruction, contains('thorough'));
    expect(askSpec.userPrompt, contains('Convert these prices to INR'));

    final extractSpec = builder.build(
      mode: AnalysisMode.extractData,
      language: AiLanguage.english,
      outputLength: OutputLength.detailed,
      customPrompt: 'Only list tax and total',
    );

    expect(extractSpec.userPrompt, contains('Markdown table'));
    expect(extractSpec.userPrompt, contains('Only list tax and total'));
  });

  test('parseHighlightAndBody separates HIGHLIGHT line from Markdown body', () {
    final parsed = GeminiPromptBuilder.parseHighlightAndBody(
      'HIGHLIGHT: Total amount is \$42.50\n\n## Receipt\n- Coffee: \$4.50',
    );

    expect(parsed.highlight, 'Total amount is \$42.50');
    expect(parsed.body, startsWith('## Receipt'));

    final fallback = GeminiPromptBuilder.parseHighlightAndBody(
      '## Direct Markdown\nNo highlight prefix.',
    );
    expect(fallback.highlight, isNull);
    expect(fallback.body, startsWith('## Direct Markdown'));
  });
}
