import 'dart:async';

import 'package:get/get.dart';

import '../controllers/groups_controller.dart';
import '../controllers/night_controller.dart';
import '../controllers/packs_controller.dart';
import '../controllers/settings_controller.dart';
import '../services/api_client.dart';
import '../services/audio_service.dart';
import '../services/sound_service.dart';
import '../services/content_picker.dart';
import '../services/content_repository.dart';
import '../services/event_outbox.dart';
import '../services/storage_service.dart';
import '../services/sync_service.dart';

/// Creates every service and controller once, in dependency order, and
/// registers them with GetX. Content loads from the bundled packs first, so the
/// app is playable before any network call; sync then runs in the background.
class Bootstrap {
  static Future<void> init() async {
    final storage = Get.put(await StorageService.create(), permanent: true);

    final settings = Get.put(SettingsController(storage), permanent: true)..load();

    final content = Get.put(ContentRepository(), permanent: true);
    await content.load();

    final api = Get.put(ApiClient(baseUrl: settings.apiBaseUrl.value, installId: storage.installId), permanent: true);
    final outbox = Get.put(EventOutbox(storage), permanent: true);
    Get.put(ContentPicker(content, storage, outbox), permanent: true);
    Get.put(AudioService(), permanent: true);
    // Music and effects; never block start-up on audio.
    unawaited(Get.put(SoundService(settings), permanent: true).init().catchError((_) {}));

    Get.put(GroupsController(storage), permanent: true).load();
    Get.put(NightController(storage, familyMode: settings.familyMode.value), permanent: true).loadHistory();
    final packs = Get.put(PacksController(storage, api, content), permanent: true)..load();
    final sync = Get.put(SyncService(api, content, outbox), permanent: true);

    // Fire and forget: the home screen shows the sync status as it changes.
    unawaited(() async {
      await sync.sync(region: settings.regionCode.value);
      await packs.syncPending();
    }());
  }
}
