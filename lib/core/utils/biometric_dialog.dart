import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:souq_live_app/core/services/biometric_service.dart';

/// Shows biometric settings toggle dialog for all dashboard AppBars
Future<void> showBiometricSettingsDialog(BuildContext context) async {
  final bioService = context.read<BiometricService>();
  final isSupported = await bioService.isDeviceSupported();

  if (!context.mounted) return;
  final isAr = Localizations.localeOf(context).languageCode == 'ar';

  if (!isSupported) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isAr ? 'البصمة غير مدعومة' : 'Biometrics Not Supported'),
        content: Text(
          isAr
              ? 'هذا الجهاز لا يدعم مصادقة بصمة الإصبع أو الوجه.'
              : 'This device does not support biometric authentication.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(isAr ? 'حسناً' : 'OK'),
          ),
        ],
      ),
    );
    return;
  }

  bool isEnabled = await bioService.isBiometricEnabled();
  if (!context.mounted) return;

  showDialog(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.fingerprint, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(isAr ? 'إعدادات البصمة' : 'Biometric Settings'),
              ],
            ),
            content: SwitchListTile(
              title: Text(isAr ? 'تفعيل الدخول بالبصمة' : 'Enable Biometric Login'),
              subtitle: Text(
                isAr
                    ? 'اطلب بصمة الإصبع/الوجه عند فتح التطبيق'
                    : 'Require fingerprint/face ID on app launch',
              ),
              value: isEnabled,
              onChanged: (val) async {
                if (val) {
                  final authenticated = await bioService.authenticate(
                    localizedReason: isAr
                        ? 'تأكيد تفعيل البصمة'
                        : 'Confirm biometric registration',
                  );
                  if (authenticated) {
                    await bioService.setBiometricEnabled(true);
                    setDialogState(() => isEnabled = true);
                  }
                } else {
                  await bioService.setBiometricEnabled(false);
                  setDialogState(() => isEnabled = false);
                }
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(isAr ? 'إغلاق' : 'Close'),
              ),
            ],
          );
        },
      );
    },
  );
}
