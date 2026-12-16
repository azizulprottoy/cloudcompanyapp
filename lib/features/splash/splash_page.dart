import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../core/auth/session_service.dart';
import '../../core/notifications/push_notification_service.dart';
import '../../core/update/app_update_service.dart';

/// Brief brand screen, then straight to the signed-in role's home or to login.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 700), () {
      Get.offAllNamed(SessionService.to.homeRoute);
      AppUpdateService.watch();
      // A notification tap that launched the app opens its screen now.
      Future.delayed(
        const Duration(milliseconds: 300),
        PushNotificationService.to.openPending,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Center(
        child: Image.asset('assets/images/logo_white.png', width: 200),
      ),
    );
  }
}
