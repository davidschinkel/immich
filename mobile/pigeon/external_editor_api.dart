import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/external_editor_api.g.dart',
    kotlinOut: 'android/app/src/main/kotlin/app/alextran/immich/editor/ExternalEditorApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'app.alextran.immich.editor'),
    dartOptions: DartOptions(),
    dartPackageName: 'immich_mobile',
  ),
)
@HostApi()
abstract class ExternalEditorApi {
  @async
  bool openExternalEditor(String contentUri, String? packageName);

  @async
  bool deleteContentUri(String contentUri);
}
