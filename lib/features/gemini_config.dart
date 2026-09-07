/// StuStep — AI Configuration
///
/// Primary:  HuggingFace Router (GLM-5.2 via Novita)
/// Fallback: QwenCloud (Qwen3.8-27B) — يشتغل تلقائياً بصمت لو تعطّل الأول
library;

import 'package:stustep/features/saie/llm/llm_configuration.dart';
import 'package:stustep/features/saie/llm/llm_provider.dart';
import 'package:stustep/features/saie/llm/llm_retry_policy.dart';

abstract final class GeminiConfig {
  // ── Primary: HuggingFace Router ───────────────────────────────────────────
  static const _primaryApiKey = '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';
  static const String _primaryModelId = 'zai-org/GLM-5.2:novita';
  static const String _primaryBaseUrl = 'https://router.huggingface.co/v1';

  // ── Fallback: QwenCloud — أقوى نموذج مجاني ─────────────────────────────
  static const _fallbackApiKey =
      'sk-ws-H.DDHLLLY.gj1w.MEYCIQCZ2l-NcuHc-6r9iYfmERzx52Eh2ZUgtYGGWhyb4ugIhAIIvOLCG2BGY9aVFj0-2NwcavWrTEnvyXaU8rdyNhDzi';
  // اسم النموذج كما يظهر في وثائق QwenCloud الرسمية
  static const String _fallbackModelId = 'qwen3-235b-a22b';
  static const String _fallbackBaseUrl =
      'https://dashscope-intl.aliyuncs.com/compatible-mode/v1';

  /// الإعدادات الأساسية (HuggingFace)
  static LlmConfiguration get config => const LlmConfiguration(
        provider: LlmProvider.custom,
        apiKey: _primaryApiKey,
        modelId: _primaryModelId,
        baseUrl: _primaryBaseUrl,
        temperature: 0.4,
        maxResponseTokens: 1024,
        retryPolicy: LlmRetryPolicy(
          maxAttempts: 2,
          initialDelay: Duration(seconds: 2),
        ),
        timeout: Duration(seconds: 30),
      );

  /// الإعدادات الاحتياطية (QwenCloud) — تُستخدم تلقائياً بصمت لو فشل الأول
  static LlmConfiguration get fallbackConfig => const LlmConfiguration(
        provider: LlmProvider.custom,
        apiKey: _fallbackApiKey,
        modelId: _fallbackModelId,
        baseUrl: _fallbackBaseUrl,
        temperature: 0.5,
        maxResponseTokens: 1500,
        retryPolicy: LlmRetryPolicy(
          maxAttempts: 2,
          initialDelay: Duration(seconds: 1),
        ),
        timeout: Duration(seconds: 45),
      );

  static bool get isConfigured =>
      _primaryApiKey.isNotEmpty && !_primaryApiKey.startsWith('YOUR_');

  static bool get isFallbackConfigured =>
      _fallbackApiKey.isNotEmpty && !_fallbackApiKey.startsWith('YOUR_');
}
