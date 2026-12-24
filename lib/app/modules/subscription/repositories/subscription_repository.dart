import 'package:spy_love/app/core/types/either.dart';
import 'package:spy_love/app/core/constants/api_constants.dart';
import 'package:spy_love/app/core/network/api_service.dart';
import 'package:spy_love/app/core/network/http_method.dart';
import 'package:spy_love/app/modules/subscription/models/subscription_models.dart';

class SubscriptionRepository {
  SubscriptionRepository(this._api);

  final ApiService _api;

  Future<Either<PackageCatalog, String>> listPlans() async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.subscriptionPlans,
      method: HttpMethod.get,
      loader: true,
      resultOverlay: false,
    );

    if (result.isLeft) {
      final plans = (result.left['plans'] as List<dynamic>)
          .map((e) => SubscriptionPlan.fromJson(e as Map<String, dynamic>))
          .toList();
      final features = (result.left['features'] as List<dynamic>? ?? const [])
          .map((e) => PackageFeature.fromJson(e as Map<String, dynamic>))
          .toList();
      return Left(PackageCatalog(plans: plans, features: features));
    }
    return Right(result.right);
  }

  Future<Either<Map<String, dynamic>, String>> getCurrent() async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.subscriptionCurrent,
      method: HttpMethod.get,
      loader: false,
      resultOverlay: false,
    );

    if (result.isLeft) return Left(result.left);
    return Right(result.right);
  }

  Future<Either<PackageQuote, String>> quote({
    required String planCode,
    required int monitoredSeats,
    required List<String> featureCodes,
  }) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.subscriptionQuote,
      method: HttpMethod.post,
      body: {
        'plan_code': planCode,
        'monitored_seats': monitoredSeats,
        'feature_codes': featureCodes,
      },
      loader: false,
      resultOverlay: false,
    );

    if (result.isLeft) {
      final quote = result.left['quote'];
      if (quote is! Map<String, dynamic>) {
        return const Right('Quote response was incomplete');
      }
      return Left(PackageQuote.fromJson(quote));
    }
    return Right(result.right);
  }

  Future<Either<SubscribeResult, String>> subscribe({
    required String planCode,
    required int monitoredSeats,
    required List<String> featureCodes,
  }) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.subscriptionSubscribe,
      method: HttpMethod.post,
      body: {
        'plan_code': planCode,
        'monitored_seats': monitoredSeats,
        'feature_codes': featureCodes,
      },
      loader: true,
      resultOverlay: true,
    );

    if (result.isLeft) {
      final subscription = result.left['subscription'];
      if (subscription is! Map<String, dynamic>) {
        return const Right('Subscribe response was incomplete');
      }
      final pending = result.left['pending_payment'];
      return Left(
        SubscribeResult(
          subscription: SubscriptionInfo.fromJson(subscription),
          paymentRequired: result.left['payment_required'] as bool? ?? false,
          pendingPayment: pending is Map<String, dynamic>
              ? PendingPayment.fromJson(pending)
              : null,
        ),
      );
    }
    return Right(result.right);
  }

  Future<Either<Map<String, dynamic>, String>> createWorkspace(String name) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.workspaceCreate,
      method: HttpMethod.post,
      body: {'name': name},
      loader: true,
      resultOverlay: true,
    );

    if (result.isLeft) return Left(result.left);
    return Right(result.right);
  }

  Future<Either<List<Map<String, dynamic>>, String>> listMembers() async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.workspaceMembers,
      method: HttpMethod.get,
      loader: false,
      resultOverlay: false,
    );
    if (result.isLeft) {
      final rows = (result.left['results'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();
      return Left(rows);
    }
    return Right(result.right);
  }

  Future<Either<Map<String, dynamic>, String>> inviteMember({
    required String email,
    required String role,
  }) async {
    final result = await _api.send<Map<String, dynamic>>(
      url: ApiConstants.workspaceMembers,
      method: HttpMethod.post,
      body: {'email': email, 'role': role},
      loader: true,
      resultOverlay: true,
    );
    if (result.isLeft) return Left(result.left);
    return Right(result.right);
  }
}
