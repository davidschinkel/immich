import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:immich_mobile/constants/enums.dart';
import 'package:immich_mobile/domain/models/asset/base_asset.model.dart';
import 'package:immich_mobile/extensions/platform_extensions.dart';
import 'package:immich_mobile/generated/translations.g.dart';
import 'package:immich_mobile/platform/external_editor_api.g.dart';
import 'package:immich_mobile/presentation/actions/action.dart';
import 'package:immich_mobile/providers/infrastructure/toast.provider.dart';
import 'package:immich_mobile/repositories/asset_media.repository.dart';
import 'package:immich_mobile/repositories/file_media.repository.dart';
import 'package:immich_mobile/utils/error_handler.dart';

final _stateProvider = Provider.family.autoDispose<RemoteAsset?, ActionSource>((ref, source) {
  final assets = ref.watch(assetsActionProvider(source));
  return assets.remote().where((asset) => asset.hasRemote && asset.isEditable).singleOrNull;
}, dependencies: [assetsActionProvider]);

class EditExternalAction extends AssetActionBuilder {
  const EditExternalAction({required super.source});

  @override
  ActionItem? create(BuildContext context, WidgetRef ref) {
    if (!CurrentPlatform.isAndroid) {
      return null;
    }
    if (!ref.watch(_stateProvider(source).select((asset) => asset != null))) {
      return null;
    }

    return .new(icon: Icons.edit_outlined, label: context.t.edit_in_google_photos, onAction: () => _edit(context, ref));
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final asset = ref.read(_stateProvider(source));
    if (asset == null) {
      return;
    }

    final toastService = ref.read(toastServiceProvider);
    final mediaRepository = ref.read(assetMediaRepositoryProvider);
    final l10n = context.t;
    StagedFile? staged;
    String? stagedUri;
    try {
      staged = await mediaRepository.stageOriginalForExternalEdit(asset);
      if (staged == null) {
        unawaited(Future.value(toastService.error(l10n.scaffold_body_error_occurred)));
        return;
      }

      final entity = await ref
          .read(fileMediaRepositoryProvider)
          .saveImageWithFile(staged.file.path, title: staged.displayName);
      if (entity == null) {
        unawaited(Future.value(toastService.error(l10n.scaffold_body_error_occurred)));
        return;
      }
      stagedUri = 'content://media/external/images/media/${entity.id}';

      final saved = await ExternalEditorApi().openExternalEditor(stagedUri, 'com.google.android.apps.photos');
      if (!context.mounted) {
        return;
      }
      if (saved) {
        unawaited(Future.value(toastService.success(l10n.edit_external_saved)));
      } else {
        unawaited(Future.value(toastService.success(l10n.edit_external_no_changes)));
      }
    } catch (error, stack) {
      handleError(error, stack: stack, description: 'Failed to open the external editor for the asset');
    } finally {
      if (stagedUri != null) {
        await ExternalEditorApi().deleteContentUri(stagedUri).catchError((_) => false);
      }
      if (staged != null) {
        await mediaRepository.cleanupStagedFile(staged);
      }
    }
  }
}
