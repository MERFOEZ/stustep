/// SAIE LLM — LlmClient
///
/// The HTTP transport layer. Sends [LlmRequest]s to the configured provider.
/// Uses package:http — guaranteed to work on Android, iOS, Web, and Desktop.
///
/// All failures are caught and converted to [LlmResponse.fallback] via
/// [LlmErrorHandler]. The engine NEVER crashes because of LLM failures.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:http/http.dart' as http;
import 'package:stustep/features/saie/llm/llm_configuration.dart';
import 'package:stustep/features/saie/llm/llm_error_handler.dart';
import 'package:stustep/features/saie/llm/llm_provider.dart';
import 'package:stustep/features/saie/llm/llm_rate_limiter.dart';
import 'package:stustep/features/saie/llm/llm_request.dart';
import 'package:stustep/features/saie/llm/llm_response.dart';
import 'package:stustep/features/saie/llm/llm_retry_policy.dart';

// ─────────────────────────────────────────────────────────────────────────────
// LlmClient
// ─────────────────────────────────────────────────────────────────────────────

/// HTTP client for OpenAI-compatible LLM endpoints.
/// Uses package:http — works on all Flutter platforms.
final class LlmClient {
  final LlmConfiguration _config;
  final LlmErrorHandler _errorHandler;
  final LlmRateLimiter _rateLimiter;

  LlmClient({
    required LlmConfiguration config,
    LlmErrorHandler errorHandler = const LlmErrorHandler(),
    LlmRateLimiter? rateLimiter,
  }) : _config = config,
       _errorHandler = errorHandler,
       _rateLimiter =
           rateLimiter ??
           LlmRateLimiter(maxRequests: 60, window: const Duration(minutes: 1));

  // ── Public API ──────────────────────────────────────────────────────────────

  Future<LlmResponse> send({
    required LlmRequest request,
    required String fallbackText,
  }) async {
    if (!_config.isEnabled) {
      return LlmResponse.fallback(
        request: request,
        fallbackText: fallbackText,
        reason: 'LLM disabled — offline mode.',
      );
    }

    if (!_rateLimiter.isAllowed) {
      return _errorHandler.handleHttpError(
        request: request,
        statusCode: 429,
        fallbackText: fallbackText,
        body: 'Local rate limit exceeded.',
      );
    }

    return _sendWithRetry(
      request: request,
      fallbackText: fallbackText,
      policy: _config.retryPolicy,
    );
  }

  // ── Private: retry loop ─────────────────────────────────────────────────────

  Future<LlmResponse> _sendWithRetry({
    required LlmRequest request,
    required String fallbackText,
    required LlmRetryPolicy policy,
  }) async {
    LlmResponse? last;
    for (var attempt = 0; attempt <= policy.maxAttempts; attempt++) {
      if (attempt > 0) {
        await Future<void>.delayed(policy.delayForAttempt(attempt));
      }
      last = await _sendOnce(request: request, fallbackText: fallbackText);
      if (last.isUsable) return last;
      if (!_errorHandler.isRetryable(_categoryFromResponse(last))) break;
    }
    return last!;
  }

  LlmErrorCategory _categoryFromResponse(LlmResponse r) => switch (r.status) {
    LlmResponseStatus.rateLimited => LlmErrorCategory.rateLimited,
    LlmResponseStatus.timedOut    => LlmErrorCategory.timeout,
    LlmResponseStatus.error       => LlmErrorCategory.serverError,
    _                             => LlmErrorCategory.unknown,
  };

  // ── Private: single HTTP attempt ─────────────────────────────────────────────

  Future<LlmResponse> _sendOnce({
    required LlmRequest request,
    required String fallbackText,
  }) async {
    final sw = Stopwatch()..start();

    try {
      final url = _resolveUrl(request);
      final uri = Uri.parse(url);

      final headers = <String, String>{
        'Content-Type': 'application/json; charset=utf-8',
        ..._buildHeaders(request.provider),
        ..._config.customHeaders,
      };

      final bodyJson = jsonEncode(request.toOpenAiBody());

      dev.log(
        '[LlmClient] POST $url | model=${request.modelId}',
        name: 'SAIE',
      );

      final httpResponse = await http
          .post(uri, headers: headers, body: bodyJson)
          .timeout(_config.timeout);

      sw.stop();

      dev.log(
        '[LlmClient] HTTP ${httpResponse.statusCode} in ${sw.elapsedMilliseconds}ms',
        name: 'SAIE',
      );

      if (httpResponse.statusCode != 200) {
        dev.log(
          '[LlmClient] Error body: ${httpResponse.body}',
          name: 'SAIE',
          level: 900,
        );
        return _errorHandler.handleHttpError(
          request: request,
          statusCode: httpResponse.statusCode,
          fallbackText: fallbackText,
          body: httpResponse.body,
        );
      }

      _rateLimiter.recordRequest();
      return _parseResponse(
        request: request,
        body: httpResponse.body,
        fallbackText: fallbackText,
        latency: sw.elapsed,
      );
    } on TimeoutException {
      sw.stop();
      dev.log('[LlmClient] Timeout after ${sw.elapsedMilliseconds}ms', name: 'SAIE', level: 900);
      return _errorHandler.handleTimeout(
        request: request,
        fallbackText: fallbackText,
      );
    } catch (e, st) {
      sw.stop();
      dev.log('[LlmClient] Exception: $e', name: 'SAIE', level: 900, stackTrace: st);
      return _errorHandler.handleException(
        request: request,
        error: e,
        fallbackText: fallbackText,
      );
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  String _resolveUrl(LlmRequest request) {
    final base = _config.effectiveBaseUrl.trimRight();
    if (request.provider == LlmProvider.azureOpenAI) {
      final deployment = _config.azureDeploymentName ?? request.modelId;
      final version = _config.azureApiVersion ?? '2024-02-01';
      return '$base/openai/deployments/$deployment'
          '/chat/completions?api-version=$version';
    }
    return '$base/chat/completions';
  }

  Map<String, String> _buildHeaders(LlmProvider provider) => switch (provider) {
    LlmProvider.openAI ||
    LlmProvider.ollama ||
    LlmProvider.lmStudio ||
    LlmProvider.custom => {
      if (_config.apiKey.isNotEmpty)
        'Authorization': 'Bearer ${_config.apiKey}',
    },
    LlmProvider.azureOpenAI => {
      if (_config.apiKey.isNotEmpty) 'api-key': _config.apiKey,
    },
    LlmProvider.openRouter => {
      if (_config.apiKey.isNotEmpty)
        'Authorization': 'Bearer ${_config.apiKey}',
      'HTTP-Referer': 'https://sustep.app',
      'X-Title': 'StuStep SAIE',
    },
    LlmProvider.gemini => {
      if (_config.apiKey.isNotEmpty)
        'Authorization': 'Bearer ${_config.apiKey}',
    },
    LlmProvider.none => const {},
  };

  LlmResponse _parseResponse({
    required LlmRequest request,
    required String body,
    required String fallbackText,
    required Duration latency,
  }) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final choices = json['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        return _errorHandler.handleInvalidContent(
          request: request,
          reason: 'No choices in response.',
          fallbackText: fallbackText,
        );
      }
      final message =
          (choices.first as Map<String, dynamic>)['message']
              as Map<String, dynamic>?;
      final text = (message?['content'] as String?)?.trim() ?? '';
      if (text.isEmpty) {
        return _errorHandler.handleInvalidContent(
          request: request,
          reason: 'Empty content in response.',
          fallbackText: fallbackText,
        );
      }

      final usage = json['usage'] != null
          ? LlmTokenUsage.fromJson(json['usage'] as Map<String, dynamic>)
          : LlmTokenUsage.zero;

      return LlmResponse(
        request: request,
        text: text,
        status: LlmResponseStatus.success,
        latency: latency,
        usage: usage,
      );
    } catch (e) {
      return _errorHandler.handleInvalidContent(
        request: request,
        reason: 'Parse error: $e',
        fallbackText: fallbackText,
      );
    }
  }
}
