import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/wallet/data/api/test_money_admin_api.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/test_money_admin_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/test_money_admin_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/credit_test_money_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'test_money_admin_provider.g.dart';

/// Authorized only: an admin tool, nothing here for a signed-out visitor.
@riverpod
TestMoneyAdminRepository testMoneyAdminRepository(Ref ref) =>
    TestMoneyAdminRepositoryImpl(
      api: TestMoneyAdminApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
CreditTestMoneyUseCase creditTestMoneyUseCase(Ref ref) =>
    CreditTestMoneyUseCase(
      repository: ref.watch(testMoneyAdminRepositoryProvider),
    );
