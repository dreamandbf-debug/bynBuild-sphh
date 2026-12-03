import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StudentProofApp());
}

class StudentProofApp extends StatelessWidget {
  const StudentProofApp({super.key});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF10243A);
    const teal = Color(0xFF16A6A1);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'مُهيّئ إثبات الطالب',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: teal,
          brightness: Brightness.light,
          primary: navy,
          secondary: teal,
          surface: const Color(0xFFF6F8FB),
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F8FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF6F8FB),
          foregroundColor: navy,
          centerTitle: false,
          elevation: 0,
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomePage(),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  PlatformFile? _document;
  bool _busy = false;
  String? _error;
  final List<String> _checks = const [
    'الاسم مطابق لبيانات الحساب أو الهوية',
    'اسم الجامعة ظاهر بوضوح',
    'الحالة توضح أنني طالب/ـة حاليًا',
    'الفصل الدراسي أو العام الدراسي مذكور',
    'تاريخ الإصدار أو مدة صلاحية الإفادة واضحة',
    'الختم أو رمز التحقق ظاهر ويمكن قراءته',
  ];
  late final List<bool> _checked = List<bool>.filled(_checks.length, false);

  int get _completed => _checked.where((value) => value).length;

  Future<void> _pickDocument() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg'],
        allowMultiple: false,
        withData: false,
      );
      if (!mounted) return;
      if (result == null || result.files.isEmpty) {
        setState(() => _busy = false);
        return;
      }
      final file = result.files.single;
      final extension = (file.extension ?? '').toLowerCase();
      if (!const {'pdf', 'png', 'jpg', 'jpeg'}.contains(extension)) {
        setState(() {
          _busy = false;
          _error = 'نوع الملف غير مدعوم. اختر PDF أو صورة JPG أو PNG.';
        });
        return;
      }
      if (file.path == null || file.path!.isEmpty) {
        setState(() {
          _busy = false;
          _error = 'تعذر الوصول إلى الملف. احفظه على الجهاز ثم اختره مرة أخرى.';
        });
        return;
      }
      setState(() {
        _document = file;
        _busy = false;
        _error = null;
        for (var i = 0; i < _checked.length; i++) {
          _checked[i] = false;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'تعذر فتح مستندات الجهاز. أغلق التطبيق وحاول مرة أخرى.';
      });
    }
  }

  Future<void> _shareOriginal() async {
    final file = _document;
    if (file == null || file.path == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path!)],
          text: 'المستند الجامعي الأصلي المرفق. لم يتم تعديل محتواه بواسطة التطبيق.',
          subject: 'إثبات طالب جامعي',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'تعذرت مشاركة الملف. تحقق من وجود تطبيق لمشاركة الملفات.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _removeDocument() {
    setState(() {
      _document = null;
      _error = null;
      for (var i = 0; i < _checked.length; i++) {
        _checked[i] = false;
      }
    });
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes بايت';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} كيلوبايت';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} ميجابايت';
  }

  @override
  Widget build(BuildContext context) {
    final file = _document;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'مُهيّئ إثبات الطالب',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
        ),
        actions: [
          IconButton(
            tooltip: 'معلومات التطبيق',
            onPressed: _showAbout,
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            _buildHero(),
            const SizedBox(height: 18),
            _buildSectionTitle('١. اختر مستندك الأصلي', 'PDF أو صورة صادرة من جامعتك'),
            const SizedBox(height: 10),
            if (file == null) _buildPickerCard() else _buildDocumentCard(file),
            if (_error != null) ...[
              const SizedBox(height: 10),
              _buildError(_error!),
            ],
            const SizedBox(height: 22),
            _buildSectionTitle('٢. راجع وضوح البيانات', 'ضع علامة على كل بند ظاهر في المستند'),
            const SizedBox(height: 10),
            _buildChecklist(),
            const SizedBox(height: 12),
            _buildProgress(),
            const SizedBox(height: 22),
            _buildSectionTitle('٣. شارك الملف كما صدر', 'لا يضيف التطبيق ختمًا أو شعارًا أو بيانات'),
            const SizedBox(height: 10),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: file == null || _busy ? null : _shareOriginal,
                icon: _busy
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.ios_share_rounded),
                label: Text(_busy ? 'جارٍ المعالجة...' : 'مشاركة المستند الأصلي'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF10243A),
                  foregroundColor: Colors.white,
                  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _buildNotice(),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF10243A), Color(0xFF1D4960)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('جهّز إثباتك بثقة',
                    style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                SizedBox(height: 7),
                Text(
                  'راجع المستند الجامعي الرسمي وشاركه دون تغيير محتواه.',
                  style: TextStyle(color: Color(0xFFD8E6EE), height: 1.5, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(19),
            ),
            child: const Icon(Icons.verified_user_outlined, color: Color(0xFF8DE2D8), size: 34),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF142A40))),
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF738294))),
      ],
    );
  }

  Widget _buildPickerCard() {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: _busy ? null : _pickDocument,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFD8E2EA), width: 1.2),
          ),
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(color: const Color(0xFFE7F5F3), borderRadius: BorderRadius.circular(17)),
                child: const Icon(Icons.drive_folder_upload_outlined, color: Color(0xFF138E89), size: 29),
              ),
              const SizedBox(height: 12),
              const Text('اضغط لاختيار الملف', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 5),
              const Text('PDF · JPG · PNG', style: TextStyle(color: Color(0xFF82909D), fontSize: 12)),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: _busy ? null : _pickDocument,
                child: const Text('استعراض الملفات'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentCard(PlatformFile file) {
    final extension = (file.extension ?? '').toUpperCase();
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFDCE6EC)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 52,
            decoration: BoxDecoration(color: const Color(0xFFEAF3F8), borderRadius: BorderRadius.circular(13)),
            child: Icon(extension == 'PDF' ? Icons.picture_as_pdf_rounded : Icons.image_outlined,
                color: const Color(0xFF28566F), size: 27),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(file.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                const SizedBox(height: 4),
                Text('$extension • ${_formatBytes(file.size)}',
                    style: const TextStyle(color: Color(0xFF7B8996), fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'إزالة المستند',
            onPressed: _removeDocument,
            icon: const Icon(Icons.close_rounded, color: Color(0xFF8A98A5)),
          ),
        ],
      ),
    );
  }

  Widget _buildChecklist() {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(19)),
      child: Column(
        children: List.generate(_checks.length, (index) {
          return CheckboxListTile(
            value: _checked[index],
            onChanged: _document == null
                ? null
                : (value) => setState(() => _checked[index] = value ?? false),
            title: Text(_checks[index], style: const TextStyle(fontSize: 12.5, height: 1.4)),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: const Color(0xFF138E89),
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          );
        }),
      ),
    );
  }

  Widget _buildProgress() {
    final progress = _completed / _checks.length;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFEAF3F5), borderRadius: BorderRadius.circular(15)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('اكتمال المراجعة', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              Text('$_completed من ${_checks.length}',
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF138E89), fontSize: 12)),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: const Color(0xFFD5E2E5),
              color: const Color(0xFF138E89),
            ),
          ),
          const SizedBox(height: 7),
          const Text('هذه قائمة مراجعة يدوية وليست تحققًا رسميًا من الجامعة.',
              style: TextStyle(color: Color(0xFF657985), fontSize: 10.5)),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0DFB8)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: Color(0xFF9B6B1E), size: 20),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'لا ينشئ التطبيق شهادات ولا يغيّر بياناتها أو أختامها. استخدم إفادة حديثة صادرة من جامعتك. قبولها في Gemini أو أي خدمة أخرى تحدده جهة التحقق.',
              style: TextStyle(color: Color(0xFF775B2E), fontSize: 11.5, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFFFEEEE), borderRadius: BorderRadius.circular(13)),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFB53D3D), size: 19),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: Color(0xFF963434), fontSize: 12))),
        ],
      ),
    );
  }

  void _showAbout() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('عن التطبيق'),
        content: const Text(
          'مُهيّئ إثبات الطالب يساعدك على مراجعة مستندك الجامعي الرسمي ومشاركته كما هو. لا يصدر شهادات، ولا ينتحل صفة أي جامعة، ولا يضمن قبول المستند لدى Google أو أي جهة تحقق.',
          textDirection: TextDirection.rtl,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إغلاق')),
        ],
      ),
    );
  }
}
