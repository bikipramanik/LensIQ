import '../cubit/lens_state.dart';

/// Immutable prompt bundle sent to Gemini multimodal endpoints.
class GeminiPromptSpec {
  const GeminiPromptSpec({
    required this.systemInstruction,
    required this.userPrompt,
  });

  final String systemInstruction;
  final String userPrompt;
}

/// Parsed highlight and Markdown body extracted from a Gemini response.
typedef ParsedGeminiInsight = ({String? highlight, String body});

/// Builds structured, mode-aware multimodal prompts for Gemini using
/// [AnalysisMode], [AiLanguage], [OutputLength], and optional custom prompts.
class GeminiPromptBuilder {
  const GeminiPromptBuilder();

  static const String highlightPrefix = 'HIGHLIGHT:';

  /// Builds the system instruction and user prompt for image-based analysis.
  GeminiPromptSpec build({
    required AnalysisMode mode,
    required AiLanguage language,
    required OutputLength outputLength,
    String customPrompt = '',
  }) {
    final trimmedPrompt = customPrompt.trim();

    final systemInstruction = '''
You are LensIQ, a multimodal visual analysis assistant.
Analyze the provided image accurately and respond strictly based on what is visible in the image.
If parts of the image are blurry, cropped, or unreadable, state that clearly instead of guessing.

Language requirement:
- ${_languageInstruction(language)}

Length & depth requirement:
- ${_lengthInstruction(outputLength)}

Formatting requirement:
- Start the very first line with "$highlightPrefix " followed by a single concise takeaway (1 sentence or key result, max 120 characters).
- Leave one blank line, then write the full response in clean, readable Markdown (headings, bullet points, numbered steps, tables, or fenced code blocks where appropriate).
- Do not wrap the entire response in a markdown code fence.
'''.trim();

    final userPrompt = _userPromptForMode(
      mode: mode,
      outputLength: outputLength,
      customPrompt: trimmedPrompt,
    );

    return GeminiPromptSpec(
      systemInstruction: systemInstruction,
      userPrompt: userPrompt,
    );
  }

  /// Extracts an optional `HIGHLIGHT:` first line and returns the remaining
  /// Markdown body for rendering and persistence.
  static ParsedGeminiInsight parseHighlightAndBody(String rawText) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return (highlight: null, body: '');
    }

    final lines = trimmed.split('\n');
    final firstLine = lines.first.trim();
    if (firstLine.toUpperCase().startsWith(highlightPrefix)) {
      final highlight =
          firstLine.substring(highlightPrefix.length).trim();
      final remaining = lines.skip(1).join('\n').trim();
      return (
        highlight: highlight.isNotEmpty ? highlight : null,
        body: remaining.isNotEmpty ? remaining : highlight,
      );
    }

    return (highlight: null, body: trimmed);
  }

  String _languageInstruction(AiLanguage language) {
    return switch (language) {
      AiLanguage.english => 'Write the entire response in clear English.',
      AiLanguage.bengali =>
        'Write the entire response in natural Bengali (বাংলা script), keeping mathematical symbols, code, and units intact.',
      AiLanguage.hindi =>
        'Write the entire response in natural Hindi (हिन्दी / Devanagari script), keeping mathematical symbols, code, and units intact.',
    };
  }

  String _lengthInstruction(OutputLength outputLength) {
    return switch (outputLength) {
      OutputLength.short =>
        'Keep the response concise: focus on the direct answer and up to 3–4 short bullet points.',
      OutputLength.detailed =>
        'Provide a thorough, well-structured breakdown with clear reasoning, edge cases, or supporting context.',
    };
  }

  String _userPromptForMode({
    required AnalysisMode mode,
    required OutputLength outputLength,
    required String customPrompt,
  }) {
    final baseInstruction = switch (mode) {
      AnalysisMode.solveAndExplain => '''
Mode: ${AnalysisMode.solveAndExplain.label}
Task: Identify the problem, equation, code error, or diagram in the image and solve/explain it step by step.
- Show numbered steps with clear intermediate work.
- Highlight the final answer or fix clearly.
- Use fenced code blocks for code/commands and clean math notation for equations.''',
      AnalysisMode.summarize => '''
Mode: ${AnalysisMode.summarize.label}
Task: Summarize the document, handwritten notes, slide, or article shown in the image.
- Capture the core topic in the highlight line.
- Organize key takeaways into concise Markdown bullet points.
- Group related concepts under short subheadings when helpful.''',
      AnalysisMode.extractData => '''
Mode: ${AnalysisMode.extractData.label}
Task: Extract all structured details from the image (such as receipt items, prices, totals, dates, contact info, specifications, or tabular values).
- Present key-value pairs or line items in a clean Markdown table when multiple rows/fields exist.
- Preserve exact numbers, currencies, units, and dates as shown in the image.
- Note any illegible fields explicitly.''',
      AnalysisMode.askAnything => customPrompt.isNotEmpty
          ? '''
Mode: ${AnalysisMode.askAnything.label}
User Question: "$customPrompt"
Task: Answer the user's question directly and accurately using the visual content in the image.'''
          : '''
Mode: ${AnalysisMode.askAnything.label}
Task: Describe what is shown in the image, explain its main purpose or context, and suggest 2–3 helpful follow-up questions the user might want to ask.''',
    };

    if (mode != AnalysisMode.askAnything && customPrompt.isNotEmpty) {
      return '$baseInstruction\n\nAdditional user focus (${outputLength.label}): "$customPrompt"';
    }

    return baseInstruction.trim();
  }
}
