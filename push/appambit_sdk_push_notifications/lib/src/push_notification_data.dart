/// Parsed notification payload delivered by AppAmbit push.
///
/// Fields mirror the cross-platform surface used by the .NET SDK
/// (`PushNotificationData`). Platform-specific extras are exposed
/// via [android] and [ios].
class PushNotificationData {
  /// The notification title.
  final String? title;

  /// The notification body text.
  final String? body;

  /// The URL of the image attached to the notification, if any.
  final String? imageUrl;

  /// The custom key-value data sent with the notification. Values are
  /// converted to strings.
  final Map<String, String>? data;

  /// Android-specific fields, when the payload includes them.
  final AndroidPushData? android;

  /// iOS-specific fields, when the payload includes them.
  final IosPushData? ios;

  /// Creates a payload. Payloads normally come from the SDK's listeners, so
  /// this is mainly useful in tests.
  const PushNotificationData({
    this.title,
    this.body,
    this.imageUrl,
    this.data,
    this.android,
    this.ios,
  });

  /// Builds a payload from the map sent by the native SDK.
  factory PushNotificationData.fromMap(Map<dynamic, dynamic> map) {
    Map<String, String>? data;
    final raw = map['data'];
    if (raw is Map) {
      data = <String, String>{
        for (final entry in raw.entries)
          entry.key.toString(): entry.value?.toString() ?? '',
      };
    }
    return PushNotificationData(
      title: map['title'] as String?,
      body: map['body'] as String?,
      imageUrl: map['imageUrl'] as String?,
      data: data,
      android: map['android'] is Map
          ? AndroidPushData.fromMap(map['android'] as Map)
          : null,
      ios: map['ios'] is Map ? IosPushData.fromMap(map['ios'] as Map) : null,
    );
  }
}

/// Android-specific push payload extras.
///
/// The Android SDK already applies these fields to `NotificationCompat.Builder`
/// before posting; they are surfaced here so a customizer or listener can read
/// what the backend sent.
class AndroidPushData {
  /// The notification accent color.
  final String? color;

  /// The name of the drawable resource used as the small icon.
  final String? smallIconName;

  /// The ticker text announced by accessibility services.
  final String? ticker;

  /// Whether the notification stays after the user taps it.
  final bool? sticky;

  /// The lock-screen visibility, such as `public`, `private` or `secret`.
  final String? visibility;

  /// The notification channel the notification was posted to.
  final String? channelId;

  /// The notification priority.
  final String? priority;

  /// The tag that identifies the notification. A new one with the same tag
  /// replaces it.
  final String? tag;

  /// The sound played when the notification arrives.
  final String? sound;

  /// The action launched when the user taps the notification.
  final String? clickAction;

  /// Creates Android extras. They normally come from the SDK.
  const AndroidPushData({
    this.color,
    this.smallIconName,
    this.ticker,
    this.sticky,
    this.visibility,
    this.channelId,
    this.priority,
    this.tag,
    this.sound,
    this.clickAction,
  });

  /// Builds Android extras from the map sent by the native SDK.
  factory AndroidPushData.fromMap(Map<dynamic, dynamic> map) => AndroidPushData(
    color: map['color'] as String?,
    smallIconName: map['smallIconName'] as String?,
    ticker: map['ticker'] as String?,
    sticky: map['sticky'] as bool?,
    visibility: map['visibility'] as String?,
    channelId: map['channelId'] as String?,
    priority: map['priority'] as String?,
    tag: map['tag'] as String?,
    sound: map['sound'] as String?,
    clickAction: map['clickAction'] as String?,
  );
}

/// iOS-specific push payload extras.
///
/// Surfaces the standard `aps` fields the SDK forwards to Dart. The raw `aps`
/// dictionary itself is not copied into [PushNotificationData.data].
class IosPushData {
  /// The app icon badge number (`aps.badge`).
  final int? badge;

  /// The sound played when the notification arrives (`aps.sound`).
  final String? sound;

  /// The notification category, which selects its actions
  /// (`aps.category`).
  final String? category;

  /// The thread used to group related notifications (`aps.thread-id`).
  final String? threadId;

  /// Creates iOS extras. They normally come from the SDK.
  const IosPushData({this.badge, this.sound, this.category, this.threadId});

  /// Builds iOS extras from the map sent by the native SDK.
  factory IosPushData.fromMap(Map<dynamic, dynamic> map) => IosPushData(
    badge: (map['badge'] as num?)?.toInt(),
    sound: map['sound'] as String?,
    category: map['category'] as String?,
    threadId: map['threadId'] as String?,
  );
}
