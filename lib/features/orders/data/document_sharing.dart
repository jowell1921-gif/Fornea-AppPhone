import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

final documentSharingProvider = Provider<DocumentSharing>(
  (_) => const SystemDocumentSharing(),
);

/// Entrega un PDF al sistema para verlo o compartirlo. Interfaz para poder sustituirla en las
/// pruebas (allí no hay sistema de archivos ni hoja de compartir).
abstract interface class DocumentSharing {
  Future<void> sharePdf(Uint8List bytes, {required String fileName});
}

/// Guarda el PDF en la caché de la app (el sistema la limpia cuando necesita espacio; no ocupa la
/// galería ni pide permisos) y abre la hoja de compartir: desde ahí se puede ver, guardar en
/// Archivos o enviar.
class SystemDocumentSharing implements DocumentSharing {
  const SystemDocumentSharing();

  @override
  Future<void> sharePdf(Uint8List bytes, {required String fileName}) async {
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        title: fileName,
      ),
    );
  }
}
