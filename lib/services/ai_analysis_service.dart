import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../models/scan_history_item.dart';

/// Supported local/UI actions shown below an AI insight card.
enum InsightActionKind {
  explainMore,
  copyText,
  copyJson,
  exportTable,
  listen,
  customPrompt,
  voiceAsk,
}

/// Action chip descriptor on [AiInsightContent].
@immutable
class InsightAction {
  const InsightAction({
    required this.icon,
    required this.label,
    required this.kind,
  });

  final IconData icon;
  final String label;
  final InsightActionKind kind;
}

/// Single bullet item inside an AI insight card.
@immutable
class InsightBullet {
  const InsightBullet({
    required this.title,
    required this.detail,
  });

  final String title;
  final String detail;
}

/// Structured insight view model displayed by `AiInsightCard`.
///
/// Clearly marks [isSampleDemo] and [isMockPreview] so the UI never pretends
/// real Gemini API inference has occurred while the backend/API is unconnected.
@immutable
class AiInsightContent {
  const AiInsightContent({
    required this.mode,
    required this.highlight,
    required this.bullets,
    required this.actions,
    this.sourceTitle,
    this.isMockPreview = true,
    this.isSampleDemo = false,
    this.isStreaming = false,
    this.markdownBody,
    this.expandedDetail,
  });

  final AnalysisMode mode;
  final String highlight;
  final List<InsightBullet> bullets;
  final List<InsightAction> actions;
  final String? sourceTitle;
  final bool isMockPreview;
  final bool isSampleDemo;
  final bool isStreaming;
  final String? markdownBody;
  final String? expandedDetail;

  /// Plain-text representation for clipboard copy and history persistence.
  String get formattedCopyText {
    if (markdownBody != null && markdownBody!.trim().isNotEmpty) {
      if (highlight.trim().isNotEmpty &&
          !markdownBody!.trim().startsWith(highlight.trim())) {
        return '$highlight\n\n${markdownBody!.trim()}';
      }
      return markdownBody!.trim();
    }
    final buffer = StringBuffer(highlight);
    for (final bullet in bullets) {
      buffer.write('\n\n• ${bullet.title}: ${bullet.detail}');
    }
    return buffer.toString();
  }

  /// Markdown table representation for local table export.
  String get formattedMarkdownTable {
    final buffer = StringBuffer()
      ..writeln('| Field | Insight (${mode.label}) |')
      ..writeln('| --- | --- |')
      ..writeln('| Summary | ${_escapePipe(highlight)} |');
    for (final bullet in bullets) {
      buffer.writeln(
        '| ${_escapePipe(bullet.title)} | ${_escapePipe(bullet.detail)} |',
      );
    }
    return buffer.toString().trimRight();
  }

  /// Structured JSON string for local JSON copy.
  String toExportJson({DateTime? timestamp}) {
    final payload = {
      'mode': mode.name,
      'modeLabel': mode.label,
      'source': sourceTitle ?? 'Sample Demo',
      'isMockPreview': isMockPreview,
      'highlight': highlight,
      'details': [
        for (final bullet in bullets)
          {
            'title': bullet.title,
            'detail': bullet.detail,
          },
      ],
      if (timestamp != null) 'timestamp': timestamp.toIso8601String(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Builds a live or completed Gemini insight card from raw Markdown output.
  static AiInsightContent fromGeminiResult({
    required AnalysisMode mode,
    required String? highlight,
    required String markdownBody,
    String? sourceTitle,
    bool isStreaming = false,
  }) {
    return AiInsightContent(
      mode: mode,
      sourceTitle: sourceTitle,
      highlight: (highlight != null && highlight.trim().isNotEmpty)
          ? highlight.trim()
          : (isStreaming ? 'Analyzing with Gemini...' : '${mode.label} Result'),
      bullets: const [],
      markdownBody: markdownBody,
      actions: _defaultActionsForMode(mode),
      isMockPreview: false,
      isSampleDemo: false,
      isStreaming: isStreaming,
    );
  }

  static List<InsightAction> _defaultActionsForMode(AnalysisMode mode) {
    return switch (mode) {
      AnalysisMode.solveAndExplain => const [
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy Solution',
          kind: InsightActionKind.copyText,
        ),
        InsightAction(
          icon: Icons.volume_up_outlined,
          label: 'Listen',
          kind: InsightActionKind.listen,
        ),
      ],
      AnalysisMode.summarize => const [
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy Summary',
          kind: InsightActionKind.copyText,
        ),
        InsightAction(
          icon: Icons.volume_up_outlined,
          label: 'Listen',
          kind: InsightActionKind.listen,
        ),
      ],
      AnalysisMode.extractData => const [
        InsightAction(
          icon: Icons.table_chart_outlined,
          label: 'Export Table',
          kind: InsightActionKind.exportTable,
        ),
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy JSON',
          kind: InsightActionKind.copyJson,
        ),
        InsightAction(
          icon: Icons.volume_up_outlined,
          label: 'Listen',
          kind: InsightActionKind.listen,
        ),
      ],
      AnalysisMode.askAnything => const [
        InsightAction(
          icon: Icons.edit_outlined,
          label: 'Type Prompt',
          kind: InsightActionKind.customPrompt,
        ),
        InsightAction(
          icon: Icons.mic_none_rounded,
          label: 'Voice Ask',
          kind: InsightActionKind.voiceAsk,
        ),
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy Text',
          kind: InsightActionKind.copyText,
        ),
      ],
    };
  }

  static String _escapePipe(String text) => text.replaceAll('|', '\\|');
}

/// Contract separating AI analysis rendering from the underlying provider.
///
/// Replace [MockAiAnalysisService] with a Gemini-backed implementation when
/// API integration is ready without changing `LensCubit` or `AiInsightCard`.
abstract class AiAnalysisService {
  const AiAnalysisService();

  AiInsightContent buildInsight({
    required AnalysisMode mode,
    Uint8List? imageBytes,
    String? imagePath,
    String? imageName,
    ScanHistoryItem? restoredItem,
    AiLanguage language = AiLanguage.english,
    OutputLength outputLength = OutputLength.detailed,
    String customPrompt = '',
  });
}

/// Frontend-only mock AI service preserving LensIQ's interactive demo.
class MockAiAnalysisService extends AiAnalysisService {
  const MockAiAnalysisService();

  @override
  AiInsightContent buildInsight({
    required AnalysisMode mode,
    Uint8List? imageBytes,
    String? imagePath,
    String? imageName,
    ScanHistoryItem? restoredItem,
    AiLanguage language = AiLanguage.english,
    OutputLength outputLength = OutputLength.detailed,
    String customPrompt = '',
  }) {
    final hasImage =
        (imageBytes != null && imageBytes.isNotEmpty) ||
        (imagePath != null && imagePath.isNotEmpty);

    // If a saved/history item is active and matches the selected mode, restore
    // its persisted highlight and answer directly.
    if (restoredItem != null && restoredItem.mode == mode) {
      return _fromHistoryItem(
        restoredItem,
        mode: mode,
        language: language,
        outputLength: outputLength,
      );
    }

    // No active image: preserve the interactive calculus notebook sample demo.
    if (!hasImage) {
      return _sampleDemoForMode(
        mode: mode,
        language: language,
        outputLength: outputLength,
        customPrompt: customPrompt,
      );
    }

    // Active captured/uploaded image with Gemini not yet connected.
    return _mockCapturePreview(
      mode: mode,
      imageName: (imageName != null && imageName.trim().isNotEmpty)
          ? imageName.trim()
          : 'Captured Scan',
      language: language,
      outputLength: outputLength,
      customPrompt: customPrompt,
    );
  }

  AiInsightContent _fromHistoryItem(
    ScanHistoryItem item, {
    required AnalysisMode mode,
    required AiLanguage language,
    required OutputLength outputLength,
  }) {
    final isDemo = !item.hasImage;
    if (isDemo) {
      return _sampleDemoForMode(
        mode: mode,
        language: language,
        outputLength: outputLength,
        customPrompt: item.customPrompt ?? '',
      );
    }

    final parsedBullets = _parseAnswerToBullets(item.answer, mode: mode);
    return AiInsightContent(
      mode: mode,
      sourceTitle: item.title,
      highlight: (item.highlight != null && item.highlight!.trim().isNotEmpty)
          ? item.highlight!
          : '${mode.label} — ${item.title}',
      bullets: parsedBullets,
      actions: _actionsForMode(mode),
      isMockPreview: true,
      isSampleDemo: false,
      expandedDetail:
          'Restored saved offline entry (${item.title}). Real Gemini re-analysis will run here once API integration is enabled.',
    );
  }

  List<InsightBullet> _parseAnswerToBullets(
    String answer, {
    required AnalysisMode mode,
  }) {
    final lines = answer
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final extracted = <InsightBullet>[];
    for (final line in lines) {
      final clean = line.startsWith('•') ? line.substring(1).trim() : line;
      final colonIndex = clean.indexOf(':');
      if (colonIndex > 0 && colonIndex < 36) {
        final title = clean.substring(0, colonIndex).trim();
        final detail = clean.substring(colonIndex + 1).trim();
        if (title.isNotEmpty && detail.isNotEmpty) {
          extracted.add(InsightBullet(title: title, detail: detail));
        }
      }
    }

    if (extracted.isNotEmpty) {
      return extracted;
    }

    return [
      InsightBullet(
        title: '${mode.label} Output',
        detail: answer.isNotEmpty
            ? answer
            : 'Saved scan ready for review.',
      ),
      const InsightBullet(
        title: 'Offline Status',
        detail: 'Stored locally as a mock preview while Gemini AI is not connected.',
      ),
    ];
  }

  AiInsightContent _sampleDemoForMode({
    required AnalysisMode mode,
    AiLanguage language = AiLanguage.english,
    OutputLength outputLength = OutputLength.detailed,
    String customPrompt = '',
  }) {
    final base = switch (mode) {
      AnalysisMode.solveAndExplain => const AiInsightContent(
        mode: AnalysisMode.solveAndExplain,
        sourceTitle: 'Sample Demo',
        isSampleDemo: true,
        isMockPreview: true,
        highlight: '∫₀² (3x² + 2x) dx  =  [x³ + x²]₀²  =  12',
        bullets: [
          InsightBullet(
            title: 'Step 1 (Antiderivative)',
            detail: 'Integrate term by term: ∫3x² dx = x³ and ∫2x dx = x².',
          ),
          InsightBullet(
            title: 'Step 2 (Evaluate Limits)',
            detail: 'Substitute upper bound x = 2 → (2³ + 2²) = 8 + 4 = 12.',
          ),
          InsightBullet(
            title: 'Step 3 (Final Area)',
            detail: 'Subtract lower bound x = 0 → 12 − 0 = 12 sq. units.',
          ),
        ],
        expandedDetail:
            'By the Fundamental Theorem of Calculus, evaluate F(2) − F(0) where F(x) = x³ + x². Since F(0) = 0, the definite integral equals 12.',
        actions: [
          InsightAction(
            icon: Icons.psychology_outlined,
            label: 'Explain Step 2',
            kind: InsightActionKind.explainMore,
          ),
          InsightAction(
            icon: Icons.copy_rounded,
            label: 'Copy Solution',
            kind: InsightActionKind.copyText,
          ),
          InsightAction(
            icon: Icons.volume_up_outlined,
            label: 'Listen',
            kind: InsightActionKind.listen,
          ),
        ],
      ),
      AnalysisMode.summarize => const AiInsightContent(
        mode: AnalysisMode.summarize,
        sourceTitle: 'Sample Demo',
        isSampleDemo: true,
        isMockPreview: true,
        highlight: 'Definite Integral & Area Under a Parabolic Curve',
        bullets: [
          InsightBullet(
            title: 'Core Concept',
            detail: 'Computes exact net area under f(x) = 3x² + 2x on [0, 2].',
          ),
          InsightBullet(
            title: 'Method Used',
            detail: 'Fundamental Theorem of Calculus via power-rule antiderivative.',
          ),
          InsightBullet(
            title: 'Key Result',
            detail: 'Total bounded area equals 12 square units.',
          ),
        ],
        expandedDetail:
            'Key Points: Power rule raises x² to x³/3 and x to x²/2, simplifying cleanly to x³ + x² across [0, 2].',
        actions: [
          InsightAction(
            icon: Icons.short_text_rounded,
            label: 'Key Points',
            kind: InsightActionKind.explainMore,
          ),
          InsightAction(
            icon: Icons.copy_rounded,
            label: 'Copy Summary',
            kind: InsightActionKind.copyText,
          ),
          InsightAction(
            icon: Icons.volume_up_outlined,
            label: 'Listen',
            kind: InsightActionKind.listen,
          ),
        ],
      ),
      AnalysisMode.extractData => const AiInsightContent(
        mode: AnalysisMode.extractData,
        sourceTitle: 'Sample Demo',
        isSampleDemo: true,
        isMockPreview: true,
        highlight: 'Integrand: 3x² + 2x   |   Interval: [0, 2]   |   Result: 12',
        bullets: [
          InsightBullet(
            title: 'Function',
            detail: 'f(x) = 3x² + 2x (polynomial, degree 2)',
          ),
          InsightBullet(
            title: 'Bounds',
            detail: 'Lower limit a = 0, Upper limit b = 2',
          ),
          InsightBullet(
            title: 'Diagram Type',
            detail: '2D Cartesian plot with shaded region and secant triangle',
          ),
        ],
        expandedDetail:
            'Table Preview: Function = 3x² + 2x | Interval = [0, 2] | Result = 12 sq. units.',
        actions: [
          InsightAction(
            icon: Icons.table_chart_outlined,
            label: 'Export Table',
            kind: InsightActionKind.exportTable,
          ),
          InsightAction(
            icon: Icons.copy_rounded,
            label: 'Copy JSON',
            kind: InsightActionKind.copyJson,
          ),
          InsightAction(
            icon: Icons.volume_up_outlined,
            label: 'Listen',
            kind: InsightActionKind.listen,
          ),
        ],
      ),
      AnalysisMode.askAnything => AiInsightContent(
        mode: AnalysisMode.askAnything,
        sourceTitle: 'Sample Demo',
        isSampleDemo: true,
        isMockPreview: true,
        highlight: customPrompt.trim().isNotEmpty
            ? 'Mock Q&A for: "${customPrompt.trim()}"'
            : 'Ready for your custom question about this capture',
        bullets: [
          InsightBullet(
            title: customPrompt.trim().isNotEmpty
                ? 'Your Prompt'
                : 'Suggested Prompt',
            detail: customPrompt.trim().isNotEmpty
                ? 'Gemini AI is not connected yet. Your question will be sent once API integration is enabled.'
                : '"Verify this integral using Simpson’s rule."',
          ),
          const InsightBullet(
            title: 'Visual Context',
            detail: 'Sample calculus equation & shaded curve loaded.',
          ),
        ],
        expandedDetail:
            'Enter a prompt above or tap Type Prompt to test your question format offline.',
        actions: const [
          InsightAction(
            icon: Icons.edit_outlined,
            label: 'Type Prompt',
            kind: InsightActionKind.customPrompt,
          ),
          InsightAction(
            icon: Icons.mic_none_rounded,
            label: 'Voice Ask',
            kind: InsightActionKind.voiceAsk,
          ),
          InsightAction(
            icon: Icons.copy_rounded,
            label: 'Copy Text',
            kind: InsightActionKind.copyText,
          ),
        ],
      ),
    };

    if (outputLength == OutputLength.short && base.bullets.length > 2) {
      return AiInsightContent(
        mode: base.mode,
        highlight: base.highlight,
        bullets: base.bullets.take(2).toList(growable: false),
        actions: base.actions,
        sourceTitle: base.sourceTitle,
        isMockPreview: base.isMockPreview,
        isSampleDemo: base.isSampleDemo,
        expandedDetail: base.expandedDetail,
      );
    }

    return base;
  }

  AiInsightContent _mockCapturePreview({
    required AnalysisMode mode,
    required String imageName,
    required AiLanguage language,
    required OutputLength outputLength,
    required String customPrompt,
  }) {
    final trimmedPrompt = customPrompt.trim();
    final preferenceSummary =
        '${language.label} • ${outputLength.label} output';

    final (highlight, bullets, expanded) = switch (mode) {
      AnalysisMode.solveAndExplain => (
        'Mock Preview — "$imageName" queued for Solve & Explain',
        [
          InsightBullet(
            title: 'Status',
            detail:
                'Image loaded locally. Real step-by-step solving requires Gemini AI integration.',
          ),
          InsightBullet(
            title: 'Configured Preferences',
            detail: preferenceSummary,
          ),
          if (outputLength == OutputLength.detailed)
            const InsightBullet(
              title: 'Next Step',
              detail:
                  'Switch modes above to preview different templates or bookmark this scan for offline access.',
            ),
        ],
        'Mock Preview only: once Gemini API is connected, LensIQ will break down equations, code errors, or diagrams in this image step by step ($preferenceSummary).',
      ),
      AnalysisMode.summarize => (
        'Mock Preview — "$imageName" queued for Summarize',
        [
          const InsightBullet(
            title: 'Status',
            detail:
                'Image stored locally. Real document summarization will run when Gemini AI is connected.',
          ),
          InsightBullet(
            title: 'Configured Preferences',
            detail: preferenceSummary,
          ),
          if (outputLength == OutputLength.detailed)
            const InsightBullet(
              title: 'Expected Output',
              detail:
                  'Key concepts, concise bullet takeaways, and main topic highlights.',
            ),
        ],
        'Mock Summary preview: configured for $preferenceSummary.',
      ),
      AnalysisMode.extractData => (
        'Mock Preview — "$imageName" queued for Extract Data',
        [
          const InsightBullet(
            title: 'Status',
            detail:
                'Image ready locally. Structured OCR/field extraction requires Gemini AI integration.',
          ),
          InsightBullet(
            title: 'Configured Preferences',
            detail: preferenceSummary,
          ),
          if (outputLength == OutputLength.detailed)
            const InsightBullet(
              title: 'Export Formats',
              detail:
                  'Use Export Table or Copy JSON below to inspect the structured placeholder schema.',
            ),
        ],
        'Mock Extract Data preview for "$imageName" ($preferenceSummary).',
      ),
      AnalysisMode.askAnything => (
        trimmedPrompt.isNotEmpty
            ? 'Mock Q&A — "$trimmedPrompt"'
            : 'Mock Preview — Ask a question about "$imageName"',
        [
          InsightBullet(
            title: trimmedPrompt.isNotEmpty ? 'Saved Question' : 'How to Use',
            detail: trimmedPrompt.isNotEmpty
                ? 'Question captured locally. Real multimodal answers require Gemini AI.'
                : 'Tap Type Prompt to attach a custom question to "$imageName".',
          ),
          InsightBullet(
            title: 'Configured Preferences',
            detail: preferenceSummary,
          ),
        ],
        'Custom prompt preview ($preferenceSummary) for "$imageName".',
      ),
    };

    return AiInsightContent(
      mode: mode,
      sourceTitle: imageName,
      highlight: highlight,
      bullets: bullets,
      actions: _actionsForMode(mode),
      isMockPreview: true,
      isSampleDemo: false,
      expandedDetail: expanded,
    );
  }

  List<InsightAction> _actionsForMode(AnalysisMode mode) {
    return switch (mode) {
      AnalysisMode.solveAndExplain => const [
        InsightAction(
          icon: Icons.psychology_outlined,
          label: 'Explain Step 2',
          kind: InsightActionKind.explainMore,
        ),
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy Solution',
          kind: InsightActionKind.copyText,
        ),
        InsightAction(
          icon: Icons.volume_up_outlined,
          label: 'Listen',
          kind: InsightActionKind.listen,
        ),
      ],
      AnalysisMode.summarize => const [
        InsightAction(
          icon: Icons.short_text_rounded,
          label: 'Key Points',
          kind: InsightActionKind.explainMore,
        ),
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy Summary',
          kind: InsightActionKind.copyText,
        ),
        InsightAction(
          icon: Icons.volume_up_outlined,
          label: 'Listen',
          kind: InsightActionKind.listen,
        ),
      ],
      AnalysisMode.extractData => const [
        InsightAction(
          icon: Icons.table_chart_outlined,
          label: 'Export Table',
          kind: InsightActionKind.exportTable,
        ),
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy JSON',
          kind: InsightActionKind.copyJson,
        ),
        InsightAction(
          icon: Icons.volume_up_outlined,
          label: 'Listen',
          kind: InsightActionKind.listen,
        ),
      ],
      AnalysisMode.askAnything => const [
        InsightAction(
          icon: Icons.edit_outlined,
          label: 'Type Prompt',
          kind: InsightActionKind.customPrompt,
        ),
        InsightAction(
          icon: Icons.mic_none_rounded,
          label: 'Voice Ask',
          kind: InsightActionKind.voiceAsk,
        ),
        InsightAction(
          icon: Icons.copy_rounded,
          label: 'Copy Text',
          kind: InsightActionKind.copyText,
        ),
      ],
    };
  }
}
