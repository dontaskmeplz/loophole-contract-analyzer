import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/theme/app_theme.dart';

class ContractDocumentPreview extends StatelessWidget {
  const ContractDocumentPreview({
    required this.sourceUrl,
    required this.fileName,
    required this.mimeType,
    required this.isArabic,
    super.key,
  });

  final Future<String> sourceUrl;
  final String fileName;
  final String? mimeType;
  final bool isArabic;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        isArabic ? 'معاينة العقد' : 'Contract preview',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 9),
      Card(
        clipBehavior: Clip.antiAlias,
        color: AppColors.surface,
        child: FutureBuilder<String>(
          future: sourceUrl,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _message(
                context,
                isArabic ? 'تعذر فتح المعاينة. راجع الاتصال وحاول مرة تانية.' : 'Could not load the preview. Check the connection and try again.',
              );
            }
            final url = snapshot.data;
            if (url == null) {
              return SizedBox(
                height: 220,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.ink),
                ),
              );
            }

            if (mimeType == 'application/pdf') {
              return SizedBox(
                height: 480,
                child: PdfViewer.uri(
                  Uri.parse(url),
                  preferRangeAccess: true,
                  params: PdfViewerParams(
                    backgroundColor: AppColors.surface,
                    loadingBannerBuilder: (context, downloaded, total) =>
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(color: AppColors.ink),
                              const SizedBox(height: 10),
                              Text(
                                isArabic
                                    ? 'جاري تحميل المعاينة...'
                                    : 'Loading preview...',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                    errorBannerBuilder:
                        (context, error, stackTrace, document) => Center(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Text(
                              isArabic
                                  ? 'تعذر عرض ملف PDF. حاول فتحه مرة تانية.'
                                  : 'Could not display this PDF. Try opening it again.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.secondaryInk),
                            ),
                          ),
                        ),
                  ),
                ),
              );
            }

            if (mimeType?.startsWith('image/') == true) {
              return ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 480),
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : SizedBox(
                          height: 260,
                          child: Center(
                            child: CircularProgressIndicator(
                              value: progress.expectedTotalBytes == null
                                  ? null
                                  : progress.cumulativeBytesLoaded /
                                        progress.expectedTotalBytes!,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                  errorBuilder: (context, error, stackTrace) => _message(
                    context,
                    isArabic
                        ? 'تعذر عرض الصورة. حاول مرة تانية.'
                        : 'Could not display the image. Try again.',
                  ),
                ),
              );
            }

            return _message(
              context,
              isArabic
                  ? 'المعاينة متاحة لملفات PDF والصور.'
                  : 'Preview is available for PDF and image files.',
            );
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 5, left: 3, right: 3),
        child: Text(
          fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );

  Widget _message(BuildContext context, String text) => SizedBox(
    height: 180,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.secondaryInk),
        ),
      ),
    ),
  );
}
