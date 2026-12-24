import 'package:flutter/material.dart';
import 'package:one_request/one_request.dart';
import 'package:spy_love/app/core/config/app_config.dart';
import 'package:spy_love/app/core/network/spy_request_chrome.dart';
import 'package:spy_love/app/core/theme/app_colors.dart';
import 'package:spy_love/app/core/widgets/spy_loader.dart';

/// OneRequest / EasyLoading setup — kept out of [main.dart].
abstract final class OneRequestConfig {
  static void setup() {
    _configureLoading();
    _configureApi();
    _configureErrorHandler();
    _configureCustomBuilders();
  }

  static void _configureLoading() {
    OneRequest.loadingconfig(
      backgroundColor: AppColors.darkSurfaceContainer,
      indicatorColor: AppConfig.primaryColor,
      progressColor: AppConfig.primaryColor,
      textColor: AppConfig.darkOnSurface,
      maskType: EasyLoadingMaskType.custom,
      maskColor: AppConfig.loaderOverlayColor,
      radius: 20,
      fontSize: 14,
      indicatorSize: 72,
      contentPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
      success: const Icon(Icons.check_circle_outline, color: AppConfig.successColor),
      error: const Icon(Icons.error_outline, color: AppConfig.dangerColor),
      info: const Icon(Icons.info_outline, color: AppConfig.infoColor),
    );
  }

  static void _configureApi() {
    OneRequest.configure(
      baseUrl: AppConfig.apiBaseUrl,
      headers: AppConfig.defaultHeaders,
      enableErrorLogger: true,
      enableResponseLogger: true,
      enableLoader: true,
      enableErrorOverlay: false,
      enableSuccessOverlay: false,
      sanitizeErrorMessages: true,
      maxErrorMessageLength: AppConfig.maxErrorMessageLength,
      showStatusCodeInError: false,
      defaultTimeoutSeconds: AppConfig.apiTimeout.inSeconds,
      defaultMaxRetries: AppConfig.apiMaxRetries,
      defaultRetryDelay: AppConfig.apiRetryDelay,
      defaultMaxRedirects: AppConfig.apiMaxRedirects,
      enableWebSocket: true,
      wsAutoReconnect: true,
      silent: false,
      defaultDeduplicateInFlight: true,
    );
    OneRequest.setConnectivity(
      ui: ConnectivityUi.none,
      showOnline: false,
      builder: (context, status, child) {
        return Stack(
          fit: StackFit.expand,
          children: [
            child,
            if (!status.online)
              const Align(
                alignment: Alignment.bottomCenter,
                child: SpyOfflineBar(),
              ),
          ],
        );
      },
    );
  }

  static void _configureErrorHandler() {
    OneRequest.setErrorHandler(
      handler: (body, status, url) {
        final error = body['error'];
        if (error is Map) {
          return error['message']?.toString() ?? 'Request failed';
        }
        return body['detail']?.toString() ??
            body['message']?.toString() ??
            'Request failed';
      },
    );
  }

  static void _configureCustomBuilders() {
    LoadingStuff.setCustomBuilders(
      loadingBuilder: (context, status) => SpyLoader(status: status),
      errorBuilder: (context, message) => Icon(
        Icons.error_outline,
        color: AppConfig.dangerColor,
      ),
    );
  }
}
