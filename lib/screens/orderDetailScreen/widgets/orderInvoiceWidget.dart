import 'dart:io' as io;

import 'package:file_picker/file_picker.dart';
import 'package:project/helper/utils/generalImports.dart';

class OrderInvoiceWidget extends StatelessWidget {
  final Order order;

  const OrderInvoiceWidget({super.key, required this.order});

  /// Characters no file system accepts, and that SAF rejects in its filename
  /// field. Both halves of the name are admin-translated, so either can arrive
  /// with a slash or a colon in it.
  static final RegExp _illegalInFileName = RegExp(r'[\\/:*?"<>|]');

  Future<void> _download(BuildContext context) async {
    final OrderInvoiceProvider provider = context.read<OrderInvoiceProvider>();
    if (provider.orderInvoiceState == OrderInvoiceState.loading) return;

    final Uint8List? pdf = await provider.getOrderInvoiceApiProvider(
      params: {ApiAndParams.orderId: order.id.toString()},
      context: context,
    );
    // The provider has already shown the failure.
    if (!context.mounted || pdf == null) return;

    final String fileName =
        "${getTranslatedValue(context, appNameLabel)}-"
                "${getTranslatedValue(context, invoiceLabel)}-${order.id}.pdf"
            .replaceAll(_illegalInFileName, "_");

    String? savedAs;
    try {
      // The system "Save to…" sheet, not a direct write.
      //
      // This screen used to build a path into the public Downloads folder and
      // call File.writeAsBytes on it. That stopped working at API 30:
      // WRITE_EXTERNAL_STORAGE is no longer granted, requestLegacyExternalStorage
      // is ignored, and the write threw "Permission denied" — which a bare
      // `catch (_) {}` then swallowed, so the invoice downloaded and vanished.
      //
      // SAF has the *system* write the bytes to wherever the user picks, so it
      // needs no storage permission on any version, and the same call opens the
      // Files sheet on iOS.
      savedAs = await FilePicker.platform.saveFile(
        dialogTitle: getTranslatedValue(context, downloadInvoiceLabel),
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: const ["pdf"],
        bytes: pdf,
      );
    } catch (e) {
      debugPrint("Invoice save failed: $e");
      if (!context.mounted) return;
      showMessage(
        context,
        getTranslatedValue(context, somethingWentWrongLabel),
        MessageType.error,
      );
      return;
    }

    // null is the user backing out of the sheet, not a failure.
    if (!context.mounted || savedAs == null) return;

    // "Open" reads a private copy, never [savedAs]. On Android that string is
    // synthesised as Downloads/<name> no matter which folder the user actually
    // chose, and an app cannot open a public path by raw file on API 30+
    // anyway. The copy lives in the cache directory, so the OS reclaims it.
    io.File? openable;
    try {
      openable = io.File("${(await getTemporaryDirectory()).path}/$fileName");
      await openable.writeAsBytes(pdf);
    } catch (e) {
      // Losing the preview copy does not undo the save the user just made, so
      // the message below still stands — only the action is dropped.
      debugPrint("Invoice preview copy failed: $e");
      openable = null;
    }
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        action: openable == null
            ? null
            : SnackBarAction(
                label: getTranslatedValue(context, showFileLabel),
                textColor: context.colors.foregroundPrimary,
                onPressed: () => OpenFile.open(openable!.path),
              ),
        content: CustomTextLabel(
          jsonKey: fileSavedSuccessfullyLabel,
          softWrap: true,
          style: TextStyle(color: context.colors.foregroundPrimary),
        ),
        duration: const Duration(seconds: 5),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<OrderInvoiceProvider>(
      builder: (context, orderInvoiceProvider, child) {
        return Container(
          width: context.width,
          height: 50,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: GestureDetector(
            onTap: () => _download(context),
            child: Row(
              children: [
                CustomTextLabel(jsonKey: downloadInvoiceLabel),
                const Spacer(),
                if (orderInvoiceProvider.orderInvoiceState ==
                    OrderInvoiceState.loading)
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: context.colors.brandBackgroundDefault,
                    ),
                  ),
                if (orderInvoiceProvider.orderInvoiceState !=
                    OrderInvoiceState.loading)
                  Icon(Icons.download_for_offline_outlined),
              ],
            ),
          ),
        );
      },
    );
  }
}
