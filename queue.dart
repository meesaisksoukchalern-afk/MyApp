import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/date_symbol_data_local.dart';

// Initialize Lao localization
void initializeLocalization() async {
  await initializeDateFormatting('lo_LA', null);
}

// Riverpod Providers
final queueDataProvider = StreamProvider.autoDispose((ref) {
  ref.keepAlive();
  return FirebaseFirestore.instance
      .collection('tb_queue')
      .orderBy('created_at', descending: true)
      .limit(100) // Limit to 100 items for performance
      .snapshots();
});

final ownerNamesProvider = FutureProvider.autoDispose((ref) async {
  ref.keepAlive();
  final snapshot = await FirebaseFirestore.instance.collection('tb_owner').get();
  return snapshot.docs
      .map((doc) => doc['name'] as String?)
      .where((name) => name != null)
      .cast<String>()
      .toSet()
      .toList();
});

final licenseProvider = FutureProvider.autoDispose((ref) async {
  ref.keepAlive();
  final snapshot = await FirebaseFirestore.instance.collection('tb_owner').get();
  return snapshot.docs
      .map((doc) => doc['licenseplate'] as String?)
      .where((license) => license != null)
      .cast<String>()
      .toSet()
      .toList();
});

final searchTextProvider = StateProvider<String>((ref) => "");

class Queue extends ConsumerStatefulWidget {
  const Queue({super.key});

  @override
  ConsumerState<Queue> createState() => _QueueState();
}

class _QueueState extends ConsumerState<Queue> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    // Sync controller with provider
    _searchController.text = ref.read(searchTextProvider);
    _searchController.addListener(() {
      ref.read(searchTextProvider.notifier).state = _searchController.text;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queueDataAsync = ref.watch(queueDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ຈັດການອອກຄິວ',
          style: TextStyle(
            fontSize: 18,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 61, 5, 244),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const QueueReportScreen()),
                );
              },
              icon: const Icon(Icons.article_sharp, color: Colors.white),
              label: const Text(
                'ລາຍງານ',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 25, 28, 242),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAddOrEditDialog(context, ref, isEditMode: false),
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add, color: Colors.white),
        tooltip: 'ເພີ່ມຄິວໃໝ່',
      ),
      body: Column(
        children: [
          _buildSearchBar(context, ref),
          Expanded(
            child: queueDataAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('ຜິດພາດ: $error')),
              data: (snapshot) => _buildQueueList(context, snapshot),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: "ຄົ້ນຫາຊື່, ເລກປ້າຍ, ຫຼືວັນທີ...",
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.grey.shade200,
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    ref.read(searchTextProvider.notifier).state = "";
                  },
                  icon: const Icon(Icons.clear, color: Colors.grey),
                )
              : null,
        ),
        onChanged: (value) => ref.read(searchTextProvider.notifier).state = value,
      ),
    );
  }

  Widget _buildQueueList(BuildContext context, QuerySnapshot snapshot) {
    final searchText = ref.watch(searchTextProvider).toLowerCase();
    final filteredItems = snapshot.docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final name = (data['name'] as String?)?.toLowerCase() ?? '';
      final license = (data['licenseplate'] as String?)?.toLowerCase() ?? '';
      final date = formatQueueDate(data['queue_date']).toLowerCase();
      return name.contains(searchText) ||
          license.contains(searchText) ||
          date.contains(searchText);
    }).toList();

    if (filteredItems.isEmpty) {
      return const Center(child: Text("ບໍ່ມີຂໍ້ມູນໃນລະບົບ"));
    }

    return ListView.builder(
      itemCount: filteredItems.length,
      itemBuilder: (context, index) {
        final doc = filteredItems[index];
        final data = doc.data() as Map<String, dynamic>? ?? {};
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: ListTile(
            title: Text(
              "ຊື່ຜູ້ອອກຄິວ: ${data['name']?.toString() ?? 'N/A'}",
              style: const TextStyle(fontSize: 16),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("ເລກປ້າຍ: ${data['licenseplate']?.toString() ?? 'N/A'}"),
                Text("ວັນທີອອກຄິວ: ${formatQueueDate(data['queue_date'])}"),
              ],
            ),
            trailing: Consumer(
              builder: (context, ref, child) {
                return PopupMenuButton(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      child: ListTile(
                        onTap: () {
                          Navigator.pop(context);
                          _openAddOrEditDialog(
                            context,
                            ref,
                            isEditMode: true,
                            docId: doc.id,
                            initialData: data,
                          );
                        },
                        leading: const Icon(Icons.edit, color: Colors.blue),
                        title: const Text('ແກ້ໄຂ'),
                      ),
                    ),
                    PopupMenuItem(
                      child: ListTile(
                        onTap: () {
                          Navigator.pop(context);
                          _deleteFerry(context, doc.id);
                        },
                        leading: const Icon(Icons.delete, color: Colors.red),
                        title: const Text('ລຶບ'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  String formatQueueDate(dynamic dateData) {
    try {
      if (dateData is String) {
        // Try multiple date formats
        final formats = [
          'dd-MM-yyyy',
          'dd/MM/yyyy',
          'yyyy-MM-dd',
        ];
        for (var format in formats) {
          try {
            final date = DateFormat(format, 'lo_LA').parse(dateData);
            return DateFormat('dd/MM/yyyy', 'lo_LA').format(date);
          } catch (_) {}
        }
      }
      return dateData?.toString() ?? 'N/A';
    } catch (e) {
      return 'N/A';
    }
  }

  void _openAddOrEditDialog(
    BuildContext context,
    WidgetRef ref, {
    required bool isEditMode,
    String? docId,
    Map<String, dynamic>? initialData,
  }) {
    final dateController =
        TextEditingController(text: initialData?['queue_date']?.toString() ?? '');
    String? selectedLicense = initialData?['licenseplate']?.toString();
    String? selectedOwner = initialData?['name']?.toString();

    final formKey = GlobalKey<FormState>();

    InputDecoration buildInputDecoration(String hintText) {
      return InputDecoration(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10.0),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: Colors.grey.shade200,
        hintText: hintText,
        hintStyle: const TextStyle(color: Color.fromARGB(255, 169, 169, 179)),
        isDense: true,
        errorStyle: const TextStyle(color: Colors.redAccent),
      );
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditMode ? 'ແກ້ໄຂຄິວ' : 'ເພີ່ມຄິວໃໝ່'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ຊື່ຜູ້ອອກຄິວ',
                  style: TextStyle(color: Colors.black, fontSize: 16),
                ),
                Consumer(
                  builder: (context, ref, child) {
                    final ownersAsync = ref.watch(ownerNamesProvider);
                    return ownersAsync.when(
                      loading: () => const CircularProgressIndicator(),
                      error: (error, _) => Text('ຜິດພາດ: $error'),
                      data: (owners) {
                        if (selectedOwner != null && !owners.contains(selectedOwner)) {
                          selectedOwner = null;
                          selectedLicense = null;
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DropdownButtonFormField<String>(
                              value: selectedOwner,
                              decoration: buildInputDecoration('ເລືອກຜູ້ອອກຄິວ'),
                              items: owners
                                  .map((owner) => DropdownMenuItem(
                                        value: owner,
                                        child: Text(owner),
                                      ))
                                  .toList(),
                              onChanged: (value) async {
                                selectedOwner = value;
                                // Query licenseplate for selected owner
                                if (value != null) {
                                  final ownerDoc = await FirebaseFirestore.instance
                                      .collection('tb_owner')
                                      .where('name', isEqualTo: value)
                                      .limit(1)
                                      .get();
                                  if (ownerDoc.docs.isNotEmpty) {
                                    selectedLicense =
                                        ownerDoc.docs.first['licenseplate']?.toString();
                                  } else {
                                    selectedLicense = null;
                                  }
                                } else {
                                  selectedLicense = null;
                                }
                                // Force dialog to rebuild
                                (context as Element).markNeedsBuild();
                              },
                              validator: (value) =>
                                  value == null ? 'ກະລຸນາເລືອກເຈົ້າຂອງ' : null,
                            ),
                            const SizedBox(height: 10),
                            const Text('ເລກປ້າຍເຮືອ', style: TextStyle(fontSize: 16)),
                            TextFormField(
                              readOnly: true,
                              controller: TextEditingController(text: selectedLicense ?? ''),
                              decoration: buildInputDecoration('ເລກປ້າຍເຮືອ'),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                      ? 'ກະລຸນາເລືອກເຈົ້າຂອງກ່ອນ'
                                      : null,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 10),
                const Text(
                  'ວັນທີອອກຄິວ',
                  style: TextStyle(color: Colors.black, fontSize: 16),
                ),
                TextFormField(
                  controller: dateController,
                  decoration: buildInputDecoration('ວັນທີອອກຄິວ').copyWith(
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          locale: const Locale('lo', 'LA'),
                        );
                        if (date != null) {
                          dateController.text =
                              DateFormat('dd/MM/yyyy', 'lo_LA').format(date);
                        }
                      },
                    ),
                  ),
                  readOnly: true,
                  validator: (value) =>
                      value?.isEmpty ?? true ? 'ກະລຸນາເລືອກວັນທີ' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ຍົກເລີກ', style: TextStyle(fontSize: 14)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final queueData = {
                  'licenseplate': selectedLicense,
                  'name': selectedOwner,
                  'queue_date': dateController.text,
                  'created_at': FieldValue.serverTimestamp(),
                };
                try {
                  if (isEditMode && docId != null) {
                    await FirebaseFirestore.instance
                        .collection('tb_queue')
                        .doc(docId)
                        .update(queueData);
                  } else {
                    await FirebaseFirestore.instance
                        .collection('tb_queue')
                        .add(queueData);
                  }
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          isEditMode ? 'ແກ້ໄຂສຳເລັດ!' : 'ເພີ່ມຄິວສຳເລັດ!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('ຜິດພາດ: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 25, 28, 242),
            ),
            child: Text(
              isEditMode ? 'ບັນທຶກ' : 'ເພີ່ມ',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteFerry(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ຢືນຢັນການລຶບ'),
        content: const Text('ທ່ານຕ້ອງການລຶບຄິວນີ້ຫຼືບໍ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ຍົກເລີກ'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('tb_queue')
                    .doc(docId)
                    .delete();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("ລຶບຄິວສຳເລັດ!"),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('ຜິດພາດ: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text(
              'ລຶບ',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class QueueReportScreen extends ConsumerWidget {
  const QueueReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueDataAsync = ref.watch(queueDataProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ລາຍງານອອກຄິວ',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print, color: Colors.white),
            onPressed: () => _printPdf(context, queueDataAsync),
            tooltip: 'ພິມລາຍງານ',
          ),
        ],
        backgroundColor: const Color.fromARGB(255, 8, 26, 225),
      ),
      body: queueDataAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('ຜິດພາດ: $error')),
        data: (snapshot) => PdfPreview(
          build: (format) => _generatePdf(format, snapshot),
          pdfFileName:
              'queue_report_${DateFormat('yyyyMMdd_HHmmss', 'lo_LA').format(DateTime.now())}.pdf',
        ),
      ),
    );
  }

  Future<void> _printPdf(
      BuildContext context, AsyncValue<QuerySnapshot> queueDataAsync) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await queueDataAsync.when(
        data: (snapshot) async {
          final pdfData = await _generatePdf(PdfPageFormat.a4, snapshot);
          await Printing.layoutPdf(
            onLayout: (_) => pdfData,
            name:
                'queue_report_${DateFormat('yyyyMMdd_HHmmss', 'lo_LA').format(DateTime.now())}.pdf',
          );
        },
        loading: () => null,
        error: (error, _) => throw Exception('ຜິດພາດຂໍ້ມູນ: $error'),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ເກີດຂໍ້ຜິດພາດໃນການພິມ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (context.mounted) Navigator.pop(context);
    }
  }

  Future<Uint8List> _generatePdf(
      PdfPageFormat format, QuerySnapshot? snapshot) async {
    final pdf = pw.Document();

    // Load fonts
    pw.Font phetsarathFont;
    pw.Font phetsarathBoldFont;
    pw.Font notoSansFont;
    try {
      final phetsarathFontData =
          await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
      // Removed loading of Phetsarath-Bold.ttf because the file does not exist.
      final phetsarathBoldFontData = phetsarathFontData;
      final notoSansFontData =
          await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
      phetsarathFont = pw.Font.ttf(phetsarathFontData);
      phetsarathBoldFont = pw.Font.ttf(phetsarathBoldFontData);
      notoSansFont = pw.Font.ttf(notoSansFontData);
    } catch (e) {
      throw Exception('ຜິດພາດໃນການໂຫຼດຟອນ: $e');
    }

    // Load logo
    pw.MemoryImage? logoImage;
    try {
      final logoImageData = await rootBundle.load('images/logoreport.jpg');
      logoImage = pw.MemoryImage(logoImageData.buffer.asUint8List());
    } catch (e) {
      print('ຜິດພາດໃນການໂຫຼດໂລໂກ້: $e');
    }

    final queueItems =
        snapshot?.docs.map((doc) => doc.data() as Map<String, dynamic>).toList() ??
            [];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => _buildReportHeader(
            phetsarathFont, phetsarathFont, notoSansFont, logoImage),
        footer: (context) => _buildFooter(
            context, phetsarathFont, notoSansFont, context.pageNumber, context.pagesCount),
        build: (context) => [
          _buildQueueTable(
              phetsarathFont, phetsarathBoldFont, notoSansFont, queueItems),
          pw.SizedBox(height: 20),
          _buildReportFooter(phetsarathFont, notoSansFont, queueItems.length),
        ],
      ),
    );
    return pdf.save();
  }

  pw.Widget _buildReportHeader(
      pw.Font phetsarathFont,
      pw.Font phetsarathBoldFont,
      pw.Font notoSansFont,
      pw.MemoryImage? logoImage) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (logoImage != null)
          pw.Container(
            alignment: pw.Alignment.center,
            child: pw.Image(
              logoImage,
              width: 100,
              height: 100,
            ),
          )
        else
          pw.Text(
            'ບໍ່ມີໂລໂກ້',
            style: pw.TextStyle(font: phetsarathFont, fontSize: 12, color: PdfColors.red),
          ),
        pw.SizedBox(height: 10),
        pw.Text(
          'ລາຍງານຂໍ້ມູນອອກຄິວ',
          style: pw.TextStyle(font: phetsarathBoldFont, fontSize: 24),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'ວັນທີພິມ: ${DateFormat('dd/MM/yyyy HH:mm', 'lo_LA').format(DateTime.now())}',
              style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
            ),
          ],
        ),
        pw.Divider(),
      ],
    );
  }

  pw.Widget _buildQueueTable(pw.Font phetsarathFont, pw.Font phetsarathBoldFont,
      pw.Font notoSansFont, List<Map<String, dynamic>> queueItems) {
    return pw.Table(
      border: pw.TableBorder.all(),
      defaultColumnWidth: const pw.FlexColumnWidth(),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey300),
          children: [
            _buildTableCell('ລຳດັບ', phetsarathBoldFont, isHeader: true),
            _buildTableCell('ເລກປ້າຍ', phetsarathBoldFont, isHeader: true),
            _buildTableCell('ຊື່ຜູ້ອອກຄິວ', phetsarathBoldFont, isHeader: true),
            _buildTableCell('ວັນທີອອກຄິວ', phetsarathBoldFont, isHeader: true),
          ],
        ),
        ...queueItems.asMap().entries.map((entry) => pw.TableRow(
              children: [
                _buildTableCell('${entry.key + 1}', notoSansFont),
                _buildTableCell(
                    entry.value['licenseplate']?.toString() ?? 'N/A', phetsarathFont),
                _buildTableCell(
                    entry.value['name']?.toString() ?? 'N/A', phetsarathFont),
                _buildTableCell(
                    formatQueueDate(entry.value['queue_date']), phetsarathFont),
              ],
            )),
      ],
    );
  }

  pw.Widget _buildTableCell(String text, pw.Font font, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: 12,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
        overflow: pw.TextOverflow.clip,
      ),
    );
  }

  String formatQueueDate(dynamic dateData) {
    try {
      if (dateData is String) {
        // Try multiple date formats
        final formats = [
          'dd-MM-yyyy',
          'dd/MM/yyyy',
          'yyyy-MM-dd',
        ];
        for (var format in formats) {
          try {
            final date = DateFormat(format, 'lo_LA').parse(dateData);
            return DateFormat('dd/MM/yyyy', 'lo_LA').format(date);
          } catch (_) {}
        }
      }
      return dateData?.toString() ?? 'N/A';
    } catch (e) {
      return 'N/A';
    }
  }

  pw.Widget _buildReportFooter(pw.Font phetsarathFont, pw.Font notoSansFont, int totalItems) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Text(
        'ຈຳນວນຄິວທັງໝົດ: $totalItems ຄິວ',
        style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context, pw.Font phetsarathFont,
      pw.Font notoSansFont, int pageNumber, int pageCount) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Text(
        'ໜ້າທີ $pageNumber ຈາກ $pageCount',
        style: pw.TextStyle(font: phetsarathFont, fontSize: 10),
      ),
    );
  }
}