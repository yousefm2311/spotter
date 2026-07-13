import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

final class NetworkStatusController extends GetxController {
  NetworkStatusController(this._connectivity);
  NetworkStatusController.alwaysOnline() : _connectivity = null;

  final Connectivity? _connectivity;
  final isOnline = true.obs;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  @override
  Future<void> onInit() async {
    super.onInit();
    final connectivity = _connectivity;
    if (connectivity == null) {
      isOnline.value = true;
      return;
    }
    _apply(await connectivity.checkConnectivity());
    _subscription = connectivity.onConnectivityChanged.listen(_apply);
  }

  void _apply(List<ConnectivityResult> results) {
    isOnline.value = !results.contains(ConnectivityResult.none);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
