import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/lens_state.dart';
import '../theme/lensiq_theme.dart';
import '../widgets/glass_container.dart';
import '../widgets/scan_common_widgets.dart';

/// Settings tab view with protected API key input, AI language, output length,
/// and Clear History.
class SettingsTab extends StatefulWidget {
  const SettingsTab({
    super.key,
    required this.apiKey,
    this.isEnvApiKeyConfigured = false,
    required this.aiLanguage,
    required this.outputLength,
    required this.historyCount,
    required this.onSaveApiKey,
    required this.onLanguageChanged,
    required this.onOutputLengthChanged,
    required this.onClearHistory,
  });

  final String apiKey;
  final bool isEnvApiKeyConfigured;
  final AiLanguage aiLanguage;
  final OutputLength outputLength;
  final int historyCount;
  final ValueChanged<String> onSaveApiKey;
  final ValueChanged<AiLanguage> onLanguageChanged;
  final ValueChanged<OutputLength> onOutputLengthChanged;
  final VoidCallback onClearHistory;

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late final TextEditingController _apiKeyController;
  bool _obscureApiKey = true;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _apiKeyController = TextEditingController(text: widget.apiKey);
  }

  @override
  void didUpdateWidget(covariant SettingsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.apiKey != widget.apiKey &&
        _apiKeyController.text != widget.apiKey) {
      _apiKeyController.text = widget.apiKey;
      _hasUnsavedChanges = false;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showClearHistoryConfirmationDialog(context);
    if (confirmed && mounted) {
      widget.onClearHistory();
    }
  }

  void _saveApiKey() {
    FocusScope.of(context).unfocus();
    setState(() => _hasUnsavedChanges = false);
    widget.onSaveApiKey(_apiKeyController.text);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShaderMask(
            shaderCallback: (bounds) =>
                LensIQColors.primaryGlowGradient.createShader(bounds),
            child: const Text(
              'Settings',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.2,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _ApiKeyCard(
            controller: _apiKeyController,
            obscureText: _obscureApiKey,
            hasUnsavedChanges: _hasUnsavedChanges,
            isEnvKeyConfigured: widget.isEnvApiKeyConfigured,
            onChanged: (value) {
              final dirty = value.trim() != widget.apiKey;
              if (dirty != _hasUnsavedChanges) {
                setState(() => _hasUnsavedChanges = dirty);
              }
            },
            onToggleObscure: () =>
                setState(() => _obscureApiKey = !_obscureApiKey),
            onSave: _saveApiKey,
          ),
          const SizedBox(height: 14),
          _LanguageCard(
            selectedLanguage: widget.aiLanguage,
            onSelected: widget.onLanguageChanged,
          ),
          const SizedBox(height: 14),
          _OutputLengthCard(
            selectedLength: widget.outputLength,
            onSelected: widget.onOutputLengthChanged,
          ),
          const SizedBox(height: 14),
          _ClearHistoryCard(
            historyCount: widget.historyCount,
            onClearTap: widget.historyCount > 0 ? _confirmClearHistory : null,
          ),
        ],
      ),
    );
  }
}

class _ApiKeyCard extends StatelessWidget {
  const _ApiKeyCard({
    required this.controller,
    required this.obscureText,
    required this.hasUnsavedChanges,
    required this.isEnvKeyConfigured,
    required this.onChanged,
    required this.onToggleObscure,
    required this.onSave,
  });

  final TextEditingController controller;
  final bool obscureText;
  final bool hasUnsavedChanges;
  final bool isEnvKeyConfigured;
  final ValueChanged<String> onChanged;
  final VoidCallback onToggleObscure;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final storageNotice = kIsWeb
        ? 'Web testing keys stay in memory for this session only (never written to browser storage).'
        : 'Saved encrypted in device secure storage (used once Gemini AI is connected).';

    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      borderColor: LensIQColors.neonViolet.withValues(alpha: 0.42),
      glowColor: LensIQColors.neonViolet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.key_rounded,
                size: 18,
                color: LensIQColors.neonCyan,
              ),
              const SizedBox(width: 8),
              const Text(
                'API Key',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: LensIQColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: LensIQColors.surfaceGlassLight,
                  border: Border.all(
                    color: LensIQColors.neonCyan.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  isEnvKeyConfigured ? 'Env Key Set' : 'Testing',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: LensIQColors.neonCyan,
                  ),
                ),
              ),
              if (hasUnsavedChanges) ...[
                const Spacer(),
                const Text(
                  'Unsaved',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: LensIQColors.neonViolet,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscureText,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  onChanged: onChanged,
                  style: const TextStyle(
                    color: LensIQColors.textPrimary,
                    fontSize: 13.5,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter Gemini API key...',
                    hintStyle: const TextStyle(
                      color: LensIQColors.textMuted,
                      fontSize: 13.5,
                    ),
                    filled: true,
                    fillColor: LensIQColors.bgDeep.withValues(alpha: 0.65),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: LensIQColors.neonViolet.withValues(alpha: 0.35),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: LensIQColors.neonViolet.withValues(alpha: 0.35),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: LensIQColors.neonCyan,
                        width: 1.2,
                      ),
                    ),
                    suffixIcon: IconButton(
                      tooltip: obscureText ? 'Show API key' : 'Hide API key',
                      onPressed: onToggleObscure,
                      icon: Icon(
                        obscureText
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: LensIQColors.textMuted,
                        size: 18,
                      ),
                    ),
                  ),
                  onSubmitted: (_) => onSave(),
                ),
              ),
              const SizedBox(width: 10),
              CosmicGradientButton(
                label: 'Save',
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                onTap: onSave,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            storageNotice,
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.35,
              color: LensIQColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.selectedLanguage,
    required this.onSelected,
  });

  final AiLanguage selectedLanguage;
  final ValueChanged<AiLanguage> onSelected;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      borderColor: LensIQColors.neonCyan.withValues(alpha: 0.34),
      glowColor: LensIQColors.neonCyan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.translate_rounded,
                size: 18,
                color: LensIQColors.neonCyan,
              ),
              SizedBox(width: 8),
              Text(
                'AI Response Language',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: LensIQColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: AiLanguage.values.map((language) {
              final isSelected = language == selectedLanguage;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: language == AiLanguage.values.last ? 0 : 8,
                  ),
                  child: _OptionPill(
                    label: language.label,
                    isSelected: isSelected,
                    onTap: () => onSelected(language),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _OutputLengthCard extends StatelessWidget {
  const _OutputLengthCard({
    required this.selectedLength,
    required this.onSelected,
  });

  final OutputLength selectedLength;
  final ValueChanged<OutputLength> onSelected;

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      borderColor: LensIQColors.neonViolet.withValues(alpha: 0.38),
      glowColor: LensIQColors.neonViolet,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.short_text_rounded,
                size: 18,
                color: LensIQColors.neonCyan,
              ),
              SizedBox(width: 8),
              Text(
                'Output Length',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: LensIQColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: OutputLength.values.map((length) {
              final isSelected = length == selectedLength;
              final subtitle = length == OutputLength.short
                  ? 'Concise key points'
                  : 'Full step breakdown';
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: length == OutputLength.values.last ? 0 : 10,
                  ),
                  child: _OptionPill(
                    label: length.label,
                    subtitle: subtitle,
                    isSelected: isSelected,
                    onTap: () => onSelected(length),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _OptionPill extends StatelessWidget {
  const _OptionPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: subtitle != null ? '$label ($subtitle)' : label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: isSelected ? LensIQColors.primaryGlowGradient : null,
              color: isSelected ? null : LensIQColors.surfaceGlassLight,
              border: Border.all(
                color: isSelected
                    ? Colors.transparent
                    : LensIQColors.neonViolet.withValues(alpha: 0.35),
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: LensIQColors.neonViolet.withValues(alpha: 0.32),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color:
                        isSelected ? Colors.white : LensIQColors.textSecondary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.85)
                          : LensIQColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClearHistoryCard extends StatelessWidget {
  const _ClearHistoryCard({
    required this.historyCount,
    required this.onClearTap,
  });

  final int historyCount;
  final VoidCallback? onClearTap;

  @override
  Widget build(BuildContext context) {
    final hasHistory = onClearTap != null;

    return GlassContainer(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      borderColor: LensIQColors.electricMagenta.withValues(alpha: 0.35),
      glowColor: LensIQColors.electricMagenta,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Offline Scan History',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: LensIQColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$historyCount ${historyCount == 1 ? 'scan' : 'scans'} stored locally',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: LensIQColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            enabled: hasHistory,
            label: 'Clear scan history',
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: onClearTap,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: hasHistory
                        ? LensIQColors.electricMagenta.withValues(alpha: 0.22)
                        : LensIQColors.surfaceGlassLight,
                    border: Border.all(
                      color: hasHistory
                          ? LensIQColors.electricMagenta.withValues(alpha: 0.6)
                          : LensIQColors.textMuted.withValues(alpha: 0.25),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Clear History',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: hasHistory
                          ? LensIQColors.textPrimary
                          : LensIQColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
