## Version 1.2.2

### AppAmbit SDK

* **[Docs]** Added API documentation to every public library, class and member, so it shows in your IDE and on pub.dev.
* **[Docs]** Added an example app (`example/main.dart`) covering analytics, error logging, Remote Config, database, CMS and Cloud Code.

### AppAmbit Push Notifications SDK

* **[Docs]** Added API documentation to every public library, class and member, so it shows in your IDE and on pub.dev.

## Version 1.2.1

### AppAmbit SDK

* **[Bugfix]** Android: added R8 rules (`consumerProguardFiles`) so the SDK keeps working in release builds. Previously data could stop reaching AppAmbit in release while debug builds worked.
* **[Bugfix]** iOS: `addBreadcrumb` now completes its platform call. Before, every route change left a call pending forever.

### AppAmbit Push Notifications SDK

* **[Bugfix]** Android: notifications received with the app in background or closed now reach the Dart handler in release builds. R8 was removing the class the native SDK loads to deliver them; the plugin now ships R8 rules that keep it, including your own subclasses of `AppambitFlutterPushExtension`.

## Version 1.2.0

### AppAmbit SDK

* **[Feature]** Added Cloud Code implementation for Flutter.
* **[Compatibility]** Raised minimum iOS deployment target to iOS 13 (`Package.swift`, podspec).
* **[Compatibility]** Minimum Android SDK is 24.

## Version 1.1.0

### AppAmbit SDK

* **[Feature]** Added database client for executing SQL, running batched/transactional operations, and querying data with a fluent query builder.

## Version 1.0.1

### AppAmbit SDK

* **[Refactor]** Removed `clearCmsCache` and `clearAllCmsCache` APIs across Android, iOS, and Dart layers. Callers must remove usages; cache management is now handled internally by the native SDK.
* **[Refactor]** CMS `inList()` / `notInList()` filters now delegate to native instead of performing client-side filtering. `page` / `perPage` are always forwarded to the platform call regardless of filter state.

## Version 1.0.0

### AppAmbit Push Notifications SDK

* **[Feature]** Added foreground, background, and opened notification listeners with cleanup callbacks (`setForegroundListener`, `setOpenedListener`, `PushNotificationsSdk.Android.setBackgroundListener`).
* **[Feature]** Added `PushNotificationData` model with platform-specific fields (`AndroidPushData`, `IosPushData`) covering color, icon, badge, channel, thread ID, and more.
* **[Feature]** Added Android background handler support via headless Flutter isolate — handles notifications when the app is killed. Handler must be a top-level or static function annotated `@pragma('vm:entry-point')`.
* **[Bugfix]** Fixed `setNotificationsEnabled` / `isNotificationsEnabled` SDK-level toggle with offline state sync to backend.
* **[Feature]** Added `requestNotificationPermissionWithResult` (async, returns granted status) and `hasNotificationPermission` (check the system permission without prompting).
* **[Refactor]** Renamed `hasSystemPermission` → `hasNotificationPermission` for API consistency.
* **[Feature]** Added iOS Notification Service Extension support — subclass `AppAmbitNotificationService` (pod `AppAmbitPushNotificationsExtension`) for rich notifications and image attachments.

## Version 0.3.0

### AppAmbit

* **[Feature]** Added support for CMS (Content Management System) integration, allowing dynamic content updates and management within the app without requiring app updates. Using fluent API design for easy integration and configuration of CMS features.

## Version 0.2.0

### AppAmbit Push Notifications SDK

* **[Feature]** Added Push Notifications support for Android and iOS. This includes handling push notification permissions and receiving notifications.

### AppAmbit SDK

* **[Feature]** Added Remote Config support to AppAmbit, allowing dynamic configuration of app behavior without requiring app updates.
* **[Feature]** Added option to send breadcrumbs only on crashes to improve performance and resource efficiency.

## Version 0.1.0

### AppAmbit SDK

* **[Feature]** Auto populate session timeline with app and page lifecycle event breadcrumbs

## Version 0.0.3

### AppAmbit SDK

* **[Refactor]** Renamed the public SDK interface to improve clarity and consistency across platforms. 
This change simplifies the exposed API surface and aligns naming conventions with the rest of the AppAmbit SDKs.
Consumers must update references to the new interface name when upgrading.

## Version 0.0.2

### AppAmbit SDK

* **[Chore]** AppAmbit update sdk to 0.0.9

## Version 0.0.1

First publish.