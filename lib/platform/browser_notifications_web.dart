import 'dart:js_interop';

import 'package:web/web.dart';

bool _permissionGranted() => Notification.permission == 'granted';

Future<bool> requestBrowserNotificationPermission() async {
  try {
    final result = (await Notification.requestPermission().toDart).toDart;
    return result == 'granted';
  } catch (e) {
    return false;
  }
}

bool get browserNotificationsSupported {
  try {
    // ignore: unnecessary_statements
    Notification.permission;
    return true;
  } catch (_) {
    return false;
  }
}

bool get browserNotificationsGranted => _permissionGranted();

final Map<String, Notification> _openByTag = <String, Notification>{};

void showBrowserNotification({
  required String title,
  required String body,
  String? tag,
  String? payload,
  bool requireInteraction = false,
  void Function(String? payload)? onClick,
}) {
  if (!_permissionGranted()) return;

  final notificationTag = tag ?? payload ?? title;
  _openByTag[notificationTag]?.close();

  final options = NotificationOptions(
    body: body,
    icon: '/icons/Icon-192.png',
    tag: notificationTag,
    requireInteraction: requireInteraction,
    silent: false,
  );

  final notification = Notification(title, options);
  _openByTag[notificationTag] = notification;

  if (onClick != null) {
    notification.onclick = ((Event event) {
      event.preventDefault();
      notification.close();
      _openByTag.remove(notificationTag);
      window.focus();
      onClick(payload);
    }).toJS;
  }

  notification.onclose = ((Event event) {
    _openByTag.remove(notificationTag);
  }).toJS;
}

void closeBrowserNotificationByTag(String tag) {
  _openByTag.remove(tag)?.close();
}
