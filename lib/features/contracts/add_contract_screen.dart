import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/jpeg_pdf_builder.dart';

const _maxFileSizeBytes = 25 * 1024 * 1024;
const _allowedExtensions = [
  'pdf',
  'docx',
  'txt',
  'md',
  'png',
  'jpg',
  'jpeg',
  'webp',
];

enum ContractCategory { employment, rental, freelance, nda, partnership, other }

extension ContractCategoryCopy on ContractCategory {
  String label(bool isArabic) {
    if (isArabic) {
      return switch (this) {
        ContractCategory.employment => 'عمل',
        ContractCategory.rental => 'إيجار',
        ContractCategory.freelance => 'عمل حر',
        ContractCategory.nda => 'عدم إفصاح',
        ContractCategory.partnership => 'شراكة',
        ContractCategory.other => 'أخرى',
      };
    }
    return switch (this) {
      ContractCategory.employment => 'Employment',
      ContractCategory.rental => 'Rental',
      ContractCategory.freelance => 'Freelance',
      ContractCategory.nda => 'NDA',
      ContractCategory.partnership => 'Partnership',
      ContractCategory.other => 'Other',
    };
  }
}

class ContractDraft {
  const ContractDraft({
    required this.title,
    required this.category,
    this.file,
    this.pastedText,
  });

  final String title;
  final ContractCategory category;
  final ContractDraftFile? file;
  final String? pastedText;
}

class ContractDraftFile {
  const ContractDraftFile({
    required this.name,
    required this.sizeBytes,
    this.platformFile,
    this.bytes,
  });

  final String name;
  final int sizeBytes;
  final PlatformFile? platformFile;
  final Uint8List? bytes;

  Future<Uint8List> readAsBytes() async {
    if (bytes != null) return bytes!;
    final source = platformFile;
    if (source == null) throw StateError('No file content was supplied.');
    return source.readAsBytes();
  }
}

class AddContractScreen extends StatefulWidget {
  const AddContractScreen({required this.language, super.key});

  final AppLanguage language;

  @override
  State<AddContractScreen> createState() => _AddContractScreenState();
}

class _AddContractScreenState extends State<AddContractScreen> {
  final _titleController = TextEditingController();
  final _textController = TextEditingController();
  ContractDraftFile? _file;
  final List<Uint8List> _scannedPages = [];
  ContractCategory _category = ContractCategory.freelance;
  String? _activeMethod;
  String? _pickingMethod;
  bool _isPicking = false;
  String? _error;

  bool get _isArabic => widget.language.isArabic;

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    setState(() {
      _isPicking = true;
      _pickingMethod = 'file';
      _error = null;
    });
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: _isArabic ? 'اختيار ملف العقد' : 'Choose a contract file',
        type: FileType.custom,
        allowedExtensions: _allowedExtensions,
      );
      if (file == null || !mounted) return;
      final size = file.lengthSync() ?? await file.length();
      if (size == null || size > _maxFileSizeBytes) {
        setState(() {
          _error = _isArabic
              ? 'الحد الأقصى لحجم الملف 25 ميجابايت.'
              : 'The maximum file size is 25 MB.';
        });
        return;
      }
      setState(() {
        _scannedPages.clear();
        _file = ContractDraftFile(
          name: file.name,
          sizeBytes: size,
          platformFile: file,
        );
        _activeMethod = 'file';
        if (_titleController.text.trim().isEmpty) {
          _titleController.text = _titleFromFileName(file.name);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = _isArabic
            ? 'ماقدرناش نفتح مستعرض الملفات. جرّب مرة تانية.'
            : 'Could not open the file picker. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPicking = false;
          _pickingMethod = null;
        });
      }
    }
  }

  Future<void> _scanWithCamera() async {
    setState(() {
      _isPicking = true;
      _pickingMethod = 'camera';
      _error = null;
    });
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
      );
      if (photo == null || !mounted) return;
      final bytes = await photo.readAsBytes();
      final startingNewScan = _activeMethod != 'camera';
      final scannedBytes = startingNewScan
          ? bytes.length
          : _scannedPages.fold<int>(0, (total, page) => total + page.length) +
                bytes.length;
      if (scannedBytes > _maxFileSizeBytes) {
        setState(() {
          _error = _isArabic
              ? 'حجم الصفحات تعدى 25 ميجابايت. ارفعها كملف PDF أصغر.'
              : 'The captured pages exceed 25 MB. Use a smaller PDF.';
        });
        return;
      }
      final pages = startingNewScan
          ? <Uint8List>[bytes]
          : [..._scannedPages, bytes];
      final pdf = buildJpegPdf(pages);
      if (pdf.length > _maxFileSizeBytes) {
        setState(() {
          _error = _isArabic
              ? 'ملف المسح تعدى 25 ميجابايت. صوّر بجودة أقل أو ارفع PDF أصغر.'
              : 'The scan PDF exceeds 25 MB. Retake at lower quality or import a smaller PDF.';
        });
        return;
      }
      setState(() {
        _scannedPages
          ..clear()
          ..addAll(pages);
        _file = ContractDraftFile(
          name: 'contract_scan_${DateTime.now().millisecondsSinceEpoch}.pdf',
          sizeBytes: pdf.length,
          bytes: pdf,
        );
        _activeMethod = 'camera';
        if (_titleController.text.trim().isEmpty) {
          _titleController.text = _isArabic
              ? 'عقد ممسوح بالكاميرا'
              : 'Camera scan';
        }
      });
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _error = _isArabic
            ? 'تعذر تجهيز الصور كملف PDF. صوّر الصفحات بالكاميرا وحاول تاني.'
            : 'Could not prepare the scans as a PDF. Retake the pages and try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = _isArabic
            ? 'تعذر فتح الكاميرا. راجع صلاحياتها وحاول تاني.'
            : 'Could not open the camera. Check its permission and try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPicking = false;
          _pickingMethod = null;
        });
      }
    }
  }

  void _openPasteForm() {
    setState(() {
      _activeMethod = 'paste';
      _file = null;
      _scannedPages.clear();
      _error = null;
    });
  }

  void _clearScannedPages() {
    setState(() {
      _scannedPages.clear();
      _file = null;
      _activeMethod = null;
      _error = null;
    });
  }

  void _continue() {
    final pastedText = _textController.text.trim();
    final isPaste = _activeMethod == 'paste';
    if (isPaste && pastedText.isEmpty) {
      setState(
        () => _error = _isArabic
            ? 'الصق نص العقد الأول.'
            : 'Paste the contract text first.',
      );
      return;
    }
    if (!isPaste && _file == null) {
      setState(
        () => _error = _isArabic
            ? 'اختار ملف أو صوّر العقد الأول.'
            : 'Choose a file or scan the contract first.',
      );
      return;
    }

    final title = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : _isArabic
        ? 'عقد جديد'
        : 'New contract';
    Navigator.of(context).pop(
      ContractDraft(
        title: title,
        category: _category,
        file: isPaste ? null : _file,
        pastedText: isPaste ? pastedText : null,
      ),
    );
  }

  String _titleFromFileName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot > 0 ? fileName.substring(0, dot) : fileName;
  }

  String _formatBytes(int? bytes) {
    if (bytes == null) return _isArabic ? 'حجم غير معروف' : 'Unknown size';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final ar = _isArabic;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ar ? 'إضافة عقد' : 'Add contract',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          ar
                              ? 'اختار طريقة إضافة المستند'
                              : 'Choose how to import your document',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: ar ? 'إغلاق' : 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    style: IconButton.styleFrom(
                      side: BorderSide(color: AppColors.border),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
                children: [
                  _ImportOption(
                    icon: Icons.upload_file_outlined,
                    title: ar
                        ? 'رفع ملف (PDF / Word)'
                        : 'Upload file (PDF / Word)',
                    subtitle: ar
                        ? 'PDF أو DOCX أو TXT حتى 25 ميجابايت'
                        : 'Import PDF or DOCX up to 25 MB',
                    selected: _activeMethod == 'file',
                    busy: _pickingMethod == 'file',
                    onTap: _isPicking ? null : _pickDocument,
                  ),
                  const SizedBox(height: 10),
                  _ImportOption(
                    icon: Icons.camera_alt_outlined,
                    title: ar
                        ? 'مسح بالكاميرا (OCR)'
                        : 'Scan with camera (OCR)',
                    subtitle: ar
                        ? _scannedPages.isEmpty
                              ? 'صوّر صفحات العقد واحدة واحدة، وهتتحفظ كملف PDF واحد.'
                              : 'تم تصوير ${_scannedPages.length} صفحة. اضغط لإضافة صفحة أخرى.'
                        : _scannedPages.isEmpty
                        ? 'Capture each page; they are saved together as one PDF.'
                        : '${_scannedPages.length} page(s) captured. Tap to add another.',
                    selected: _activeMethod == 'camera',
                    busy: _pickingMethod == 'camera',
                    onTap: _isPicking ? null : _scanWithCamera,
                  ),
                  const SizedBox(height: 10),
                  _ImportOption(
                    icon: Icons.content_paste_outlined,
                    title: ar ? 'لصق نص العقد' : 'Paste contract text',
                    subtitle: ar
                        ? 'انسخ البنود من بريد أو موقع'
                        : 'Copy clauses directly from email or web',
                    selected: _activeMethod == 'paste',
                    onTap: _isPicking ? null : _openPasteForm,
                  ),
                  if (_file != null) ...[
                    const SizedBox(height: 18),
                    Card(
                      color: AppColors.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.description_outlined),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    _file!.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                Text(
                                  _formatBytes(_file!.sizeBytes),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (_activeMethod == 'camera') ...[
                              Row(
                                children: [
                                  Icon(
                                    Icons.layers_outlined,
                                    size: 18,
                                    color: AppColors.secondaryInk,
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      ar
                                          ? '${_scannedPages.length} صفحة في ملف PDF واحد'
                                          : '${_scannedPages.length} pages in one PDF',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _clearScannedPages,
                                    child: Text(
                                      ar ? 'مسح الصفحات' : 'Clear pages',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                            ],
                            _metadataFields(),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (_activeMethod == 'paste') ...[
                    const SizedBox(height: 18),
                    _pasteForm(),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _ErrorNote(message: _error!),
                  ],
                  const SizedBox(height: 22),
                  _privacyNote(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: FilledButton(
            onPressed: _isPicking ? null : _continue,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: AppColors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(ar ? 'حفظ العقد' : 'Save contract'),
          ),
        ),
      ),
    );
  }

  Widget _pasteForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _FieldLabel(text: _isArabic ? 'اسم العقد' : 'Contract name'),
      TextField(
        controller: _titleController,
        decoration: InputDecoration(
          hintText: _isArabic ? 'اسم واضح للعقد' : 'Give this contract a name',
        ),
        maxLength: 200,
      ),
      const SizedBox(height: 12),
      _metadataFields(),
      const SizedBox(height: 12),
      _FieldLabel(text: _isArabic ? 'نص العقد' : 'Contract text'),
      TextField(
        controller: _textController,
        minLines: 7,
        maxLines: 12,
        onChanged: (_) => setState(() => _error = null),
        decoration: InputDecoration(
          alignLabelWithHint: true,
          hintText: _isArabic
              ? 'الصق نص العقد أو البنود هنا...'
              : 'Paste the contract or clauses here...',
        ),
      ),
    ],
  );

  Widget _metadataFields() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_file == null) ...[
        _FieldLabel(text: _isArabic ? 'اسم العقد' : 'Contract name'),
        TextField(
          controller: _titleController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: _isArabic
                ? 'اسم واضح للعقد'
                : 'Give this contract a name',
          ),
          maxLength: 200,
        ),
        const SizedBox(height: 12),
      ],
      _FieldLabel(text: _isArabic ? 'نوع العقد' : 'Contract type'),
      DropdownButtonFormField<ContractCategory>(
        initialValue: _category,
        decoration: const InputDecoration(),
        items: ContractCategory.values
            .map(
              (category) => DropdownMenuItem(
                value: category,
                child: Text(category.label(_isArabic)),
              ),
            )
            .toList(),
        onChanged: (category) {
          if (category != null) setState(() => _category = category);
        },
      ),
    ],
  );

  Widget _privacyNote() => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 17,
          color: AppColors.secondaryInk,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            _isArabic
                ? 'الملف الأصلي بيتخزن في مساحة خاصة بحسابك. نسخة معالجة بتتبعت لـ Gemini وقت التحليل.'
                : 'Your original stays in private storage. A processing copy is sent to Gemini when you analyze it.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}

class _ImportOption extends StatelessWidget {
  const _ImportOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: selected ? AppColors.surface : AppColors.white,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected ? AppColors.ink : AppColors.softSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: selected ? AppColors.white : AppColors.ink,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 3),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.chevron_right_rounded, color: AppColors.mutedInk),
          ],
        ),
      ),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: AppColors.ink),
    ),
  );
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFEF2F2),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.errorBorder),
    ),
    child: Row(
      children: [
        Icon(Icons.error_outline_rounded, color: AppColors.red, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: AppColors.red, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}
