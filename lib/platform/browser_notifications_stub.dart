/// Implementação vazia fora da web (Android, iOS, desktop nativo).
Future<bool> requestBrowserNotificationPermission() async => false;

bool get browserNotificationsSupported => false;

bool get browserNotificationsGranted => false;

void showBrowserNotification({
  required String title,
  required String body,
  String? tag,
  String? payload,
  bool requireInteraction = false,
  void Function(String? payload)? onClick,
}) {}

void closeBrowserNotificationByTag(String tag) {}
