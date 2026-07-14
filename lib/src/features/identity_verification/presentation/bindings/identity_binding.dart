import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:spotter/src/core/network/network_info.dart';
import 'package:spotter/src/features/identity_verification/data/identity_data_sources.dart';
import 'package:spotter/src/features/identity_verification/data/identity_repository_impl.dart';
import 'package:spotter/src/features/identity_verification/domain/repositories/identity_repositories.dart';
import 'package:spotter/src/features/identity_verification/domain/services/identity_state_machine.dart';
import 'package:spotter/src/features/identity_verification/domain/usecases/identity_usecases.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/identity_controllers.dart';
import 'package:spotter/src/features/identity_verification/presentation/controllers/sensitive_screen_controller.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void registerIdentityDependencies() {
  if (!Get.isRegistered<IdentityVerificationRepository>()) {
    final client = Get.find<SupabaseClient>();
    final remote = IdentityRemoteDataSource(client);
    final functions = IdentityFunctionDataSource(client);
    final networkInfo = Get.find<NetworkInfo>();
    Get.put<IdentityVerificationRepository>(
      IdentityVerificationRepositoryImpl(
        remote: remote,
        functions: functions,
        networkInfo: networkInfo,
      ),
      permanent: true,
    );
    Get.put<IdentityDocumentRepository>(
      IdentityDocumentRepositoryImpl(
        functions: functions,
        networkInfo: networkInfo,
      ),
      permanent: true,
    );
    Get.put<BiometricVerificationRepository>(
      BiometricVerificationRepositoryImpl(
        functions: functions,
        networkInfo: networkInfo,
      ),
      permanent: true,
    );
    Get.put<ExecutionEligibilityRepository>(
      ExecutionEligibilityRepositoryImpl(remote),
      permanent: true,
    );
  }

  if (!Get.isRegistered<GetCurrentIdentityVerification>()) {
    Get.put(
      GetCurrentIdentityVerification(
        Get.find<IdentityVerificationRepository>(),
      ),
    );
    Get.put(
      StartIdentityVerification(Get.find<IdentityVerificationRepository>()),
    );
    Get.put(RecordIdentityConsent(Get.find<IdentityVerificationRepository>()));
    Get.put(ValidateDocumentCapture(const IdentityCapturePolicy()));
    Get.put(
      UploadIdentityDocument(
        repository: Get.find<IdentityDocumentRepository>(),
        validate: Get.find<ValidateDocumentCapture>(),
      ),
    );
    Get.put(SubmitDocumentsForOcr(Get.find<IdentityDocumentRepository>()));
    Get.put(SubmitOcrCorrections(Get.find<IdentityVerificationRepository>()));
    Get.put(StartFaceVerification(Get.find<BiometricVerificationRepository>()));
    Get.put(
      SubmitIdentityVerification(Get.find<IdentityVerificationRepository>()),
    );
    Get.put(
      CreateIdentityResubmission(Get.find<IdentityVerificationRepository>()),
    );
    Get.put(
      ObserveIdentityVerification(Get.find<IdentityVerificationRepository>()),
    );
    Get.put(
      GetExecutionEligibility(Get.find<ExecutionEligibilityRepository>()),
    );
    Get.put(
      ObserveExecutionEligibility(Get.find<ExecutionEligibilityRepository>()),
    );
    Get.put(
      IdentityAccessController(
        getCurrent: Get.find<GetCurrentIdentityVerification>(),
      ),
      permanent: true,
    );
    Get.put(SensitiveScreenController(), permanent: true);
  }
}

final class IdentityBinding extends Bindings {
  @override
  void dependencies() {
    registerIdentityDependencies();
    Get.put(
      IdentityOverviewController(
        getCurrent: Get.find<GetCurrentIdentityVerification>(),
        start: Get.find<StartIdentityVerification>(),
        resubmit: Get.find<CreateIdentityResubmission>(),
      ),
    );
  }
}

final class IdentityAccessGateBinding extends Bindings {
  @override
  void dependencies() {
    registerIdentityDependencies();
    Get.put(
      IdentityAccessGateController(
        access: Get.find<IdentityAccessController>(),
      ),
    );
  }
}

final class IdentityConsentBinding extends Bindings {
  @override
  void dependencies() {
    registerIdentityDependencies();
    Get.put(
      IdentityConsentController(
        getCurrent: Get.find<GetCurrentIdentityVerification>(),
        recordConsent: Get.find<RecordIdentityConsent>(),
      ),
    );
  }
}

final class IdentityDocumentBinding extends Bindings {
  @override
  void dependencies() {
    registerIdentityDependencies();
    Get.put(
      DocumentCaptureController(
        getCurrent: Get.find<GetCurrentIdentityVerification>(),
        uploadDocument: Get.find<UploadIdentityDocument>(),
        submitDocuments: Get.find<SubmitDocumentsForOcr>(),
        imagePicker: ImagePicker(),
      ),
    );
  }
}

final class IdentityFaceBinding extends Bindings {
  @override
  void dependencies() {
    registerIdentityDependencies();
    Get.put(
      FaceVerificationController(
        getCurrent: Get.find<GetCurrentIdentityVerification>(),
        startFace: Get.find<StartFaceVerification>(),
        submit: Get.find<SubmitIdentityVerification>(),
      ),
    );
  }
}

final class IdentityStatusBinding extends Bindings {
  @override
  void dependencies() {
    registerIdentityDependencies();
    Get.put(
      IdentityStatusController(
        getCurrent: Get.find<GetCurrentIdentityVerification>(),
        observe: Get.find<ObserveIdentityVerification>(),
      ),
    );
  }
}
