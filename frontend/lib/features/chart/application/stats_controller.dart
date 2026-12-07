import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/core/config/app_config.dart';
import 'package:frontend/core/di/providers.dart';
import 'package:frontend/core/network/problem_details.dart';
import 'package:frontend/features/auth/data/models/auth_models.dart';
import 'package:frontend/features/chart/data/models/stats_models.dart';
import 'package:frontend/features/children/application/children_controller.dart';

class StatsState {
  const StatsState({
    this.data,
    this.isLoading = false,
    this.isVerifyingPin = false,
    this.needsPin = true,
    this.failedPinAttempts = 0,
    this.pinError,
    this.error,
  });

  final StatsResponseDto? data;
  final bool isLoading;
  final bool isVerifyingPin;
  final bool needsPin;
  final int failedPinAttempts;
  final Object? pinError;
  final Object? error;

  int get attemptsRemaining =>
      (AppConfig.maxPinAttempts - failedPinAttempts)
          .clamp(0, AppConfig.maxPinAttempts);

  bool get isLockedOut => failedPinAttempts >= AppConfig.maxPinAttempts;

  StatsState copyWith({
    StatsResponseDto? data,
    bool clearData = false,
    bool? isLoading,
    bool? isVerifyingPin,
    bool? needsPin,
    int? failedPinAttempts,
    Object? pinError,
    bool clearPinError = false,
    Object? error,
    bool clearError = false,
  }) {
    return StatsState(
      data: clearData ? null : (data ?? this.data),
      isLoading: isLoading ?? this.isLoading,
      isVerifyingPin: isVerifyingPin ?? this.isVerifyingPin,
      needsPin: needsPin ?? this.needsPin,
      failedPinAttempts: failedPinAttempts ?? this.failedPinAttempts,
      pinError: clearPinError ? null : (pinError ?? this.pinError),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class StatsController extends Notifier<StatsState> {
  String? _loadedChildId;

  @override
  StatsState build() {
    final activeChildId = ref.watch(
      childrenControllerProvider.select((s) => s.activeChildId),
    );
    final hasToken = ref.read(tokenStorageProvider).hasValidParentAreaToken;

    if (activeChildId != null && activeChildId != _loadedChildId) {
      _loadedChildId = activeChildId;
      if (hasToken) {
        Future.microtask(() => loadStats(childId: activeChildId));
        return const StatsState(needsPin: false, isLoading: true);
      }
      return const StatsState(needsPin: true);
    }

    if (activeChildId == null) {
      _loadedChildId = null;
    }

    return StatsState(needsPin: !hasToken);
  }

  Future<void> verifyPin(String pin) async {
    if (state.isVerifyingPin || state.isLockedOut) return;

    state = state.copyWith(isVerifyingPin: true, clearPinError: true);
    try {
      final response = await ref
          .read(authRepositoryProvider)
          .verifyPin(VerifyPinRequestDto(pin: pin));

      final token = response.token;
      if (token != null && token.isNotEmpty) {
        ref
            .read(tokenStorageProvider)
            .saveParentAreaToken(token, response.expiresInSeconds);
      }

      state = state.copyWith(
        isVerifyingPin: false,
        needsPin: false,
        failedPinAttempts: 0,
        clearPinError: true,
      );
      await loadStats();
    } on ApiException catch (e) {
      final isWrongPin =
          e.kind == ApiErrorKind.unauthorized || e.kind == ApiErrorKind.badRequest;
      state = state.copyWith(
        isVerifyingPin: false,
        failedPinAttempts:
            isWrongPin ? state.failedPinAttempts + 1 : state.failedPinAttempts,
        pinError: e,
      );
    } catch (e) {
      state = state.copyWith(
        isVerifyingPin: false,
        pinError: e,
      );
    }
  }

  Future<void> loadStats({String? childId}) async {
    final storage = ref.read(tokenStorageProvider);
    if (!storage.hasValidParentAreaToken) {
      state = state.copyWith(needsPin: true, isLoading: false, clearData: true);
      return;
    }

    final targetId =
        childId ?? ref.read(childrenControllerProvider).activeChildId;
    if (targetId == null) return;

    state = state.copyWith(
      isLoading: state.data == null,
      needsPin: false,
      clearError: true,
    );

    try {
      final stats = await ref.read(statsRepositoryProvider).getStats(targetId);
      _loadedChildId = targetId;
      state = state.copyWith(
        data: stats,
        isLoading: false,
        needsPin: false,
      );
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized ||
          e.kind == ApiErrorKind.forbidden) {
        storage.clearParentAreaToken();
        state = state.copyWith(
          isLoading: false,
          needsPin: true,
          clearData: true,
          clearError: true,
        );
      } else {
        state = state.copyWith(isLoading: false, error: e);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  void lockParentArea() {
    ref.read(tokenStorageProvider).clearParentAreaToken();
    state = const StatsState(needsPin: true);
  }
}

final statsControllerProvider =
    NotifierProvider<StatsController, StatsState>(StatsController.new);
