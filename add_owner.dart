// ignore_for_file: unnecessary_cast

import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:photo_view/photo_view.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;

/// Riverpod Providers
final ownersProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance.collection('tb_owner').snapshots().map(
    (snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          ...data,
          'id': doc.id,
        };
      }).toList();
    },
  );
});

final searchTextProvider = StateProvider<String>((ref) => '');

class AddOwner extends ConsumerStatefulWidget {
  const AddOwner({Key? key}) : super(key: key);

  @override
  _AddOwnerState createState() => _AddOwnerState();
}

class _AddOwnerState extends ConsumerState<AddOwner> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    debugPrint('Disposing _AddOwnerState...');
    _searchController.dispose();
    super.dispose();
  }

  void _generateOwnerReport() async {
    debugPrint('Generating owner report...');
    final reportGenerator = OwnerReportGenerator();
    await reportGenerator.generateOwnerReport(context);
  }

  void _editOwner(String documentId, Map<String, dynamic> currentData,
      BuildContext context) async {
    debugPrint('Editing owner: $documentId');
    final updatedOwner = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            RegisterOwnerPage(initialData: currentData, isEditMode: true),
      ),
    );
    if (updatedOwner != null && mounted) {
      try {
        await FirebaseFirestore.instance
            .collection('tb_owner')
            .doc(documentId)
            .update(updatedOwner);
        debugPrint('Owner updated successfully: $documentId');
      } catch (e) {
        debugPrint('Error updating owner: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error updating owner: $e')),
          );
        }
      }
    }
  }

  void _deleteOwner(BuildContext context, String documentId) {
    debugPrint('Deleting owner: $documentId');
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: const Text('Are you sure you want to delete this owner?'),
          actions: [
            TextButton(
              onPressed: () {
                if (mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  // Fetch the owner document
                  final doc = await FirebaseFirestore.instance
                      .collection('tb_owner')
                      .doc(documentId)
                      .get();
                  final data = doc.data() as Map<String, dynamic>?;

                  if (data != null) {
                    // Delete profile image from Storage if it exists
                    if (data['profileImage'] != null &&
                        data['profileImage'].toString().isNotEmpty) {
                      try {
                        await FirebaseStorage.instance
                            .refFromURL(data['profileImage'].toString())
                            .delete();
                        debugPrint('AddOwner: Profile image deleted from Storage');
                      } catch (e) {
                        debugPrint('AddOwner: Error deleting profile image: $e');
                      }
                    }
                    // Delete card image from Storage if it exists
                    if (data['cardImage'] != null &&
                        data['cardImage'].toString().isNotEmpty) {
                      try {
                        await FirebaseStorage.instance
                            .refFromURL(data['cardImage'].toString())
                            .delete();
                        debugPrint('AddOwner: Card image deleted from Storage');
                      } catch (e) {
                        debugPrint('AddOwner: Error deleting card image: $e');
                      }
                    }
                  }

                  // Delete the owner document from Firestore
                  await FirebaseFirestore.instance
                      .collection('tb_owner')
                      .doc(documentId)
                      .delete();
                  debugPrint('AddOwner: Owner deleted from Firestore: $documentId');

                  if (mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Owner deleted successfully')),
                    );
                  }
                } catch (e) {
                  debugPrint('AddOwner: Error deleting owner: $e');
                  if (mounted) {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error deleting owner: $e')),
                    );
                  }
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchText = ref.watch(searchTextProvider);
    final ownersAsyncValue = ref.watch(ownersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ຈັດການເຈົ້າຂອງເຮືອບັກ',
          style: TextStyle(
              fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
          textAlign: TextAlign.start,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        backgroundColor: const Color.fromARGB(255, 61, 5, 244),
        centerTitle: false,
        actions: [
          const Text(
            'ລາຍງານ',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
          ),
          IconButton(
            icon: const Icon(
              Icons.article_sharp,
              color: Colors.white,
            ),
            onPressed: _generateOwnerReport,
            tooltip: 'ສ້າງPDF',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  const RegisterOwnerPage(initialData: {}, isEditMode: false),
            ),
          );
        },
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'ຄົ້ນຫາ...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                suffixIcon: searchText.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchTextProvider.notifier).state = '';
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey.shade200,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12.0),
              ),
              onChanged: (value) =>
                  ref.read(searchTextProvider.notifier).state = value,
            ),
          ),
          Expanded(
            child: ownersAsyncValue.when(
              data: (owners) {
                final filteredOwners = owners.where((owner) {
                  final name = owner['name']?.toString() ?? '';
                  final phone = owner['phone']?.toString() ?? '';
                  final licensePlate = owner['licenseplate']?.toString() ?? '';
                  return name
                          .toLowerCase()
                          .contains(searchText.toLowerCase()) ||
                      phone.toLowerCase().contains(searchText.toLowerCase()) ||
                      licensePlate
                          .toLowerCase()
                          .contains(searchText.toLowerCase());
                }).toList();

                if (filteredOwners.isEmpty) {
                  return const Center(
                    child: Text(
                      'ບໍ່ພົບຜູ້ຈັດການເຮືອ',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filteredOwners.length,
                  itemBuilder: (context, index) {
                    final owner = filteredOwners[index];
                    return Card(
                      color: Colors.grey[100],
                      margin: const EdgeInsets.symmetric(
                          vertical: 2, horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: ListTile(
                        leading: GestureDetector(
                          onTap: () {
                            if (owner['profileImage'] != null &&
                                owner['profileImage'].toString().isNotEmpty) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => FullScreenImageViewer(
                                      imageUrl:
                                          owner['profileImage'].toString()),
                                ),
                              );
                            }
                          },
                          child: CircleAvatar(
                            backgroundImage: owner['profileImage'] != null &&
                                    owner['profileImage'].toString().isNotEmpty
                                ? NetworkImage(owner['profileImage'].toString())
                                : null,
                            child: owner['profileImage'] == null ||
                                    owner['profileImage'].toString().isEmpty
                                ? const Icon(Icons.person, color: Colors.grey)
                                : null,
                          ),
                        ),
                        title: Text(
                            'ຊື່: ${owner['name']?.toString() ?? 'No Name'}'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ເພດ: ${owner['gender']?.toString() ?? ''}'),
                            Text(
                                'ວັນເດືອນປີເກີດ: ${owner['birthday']?.toString() ?? ''}'),
                            Text('ບ້ານ: ${owner['village']?.toString() ?? ''}'),
                            Text(
                                'ເມືອງ: ${owner['district']?.toString() ?? ''}'),
                            Text(
                                'ແຂວງ: ${owner['province']?.toString() ?? ''}'),
                            Text('ເບີໂທ: ${owner['phone']?.toString() ?? ''}'),
                            Text(
                                'ເລກທະບຽນເຮືອ: ${owner['licenseplate']?.toString() ?? ''}'),
                            if (owner['cardImage'] != null &&
                                owner['cardImage'].toString().isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          FullScreenImageViewer(
                                              imageUrl: owner['cardImage']
                                                  .toString()),
                                    ),
                                  );
                                },
                                child: const Padding(
                                  padding: EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    'View Card',
                                    style: TextStyle(
                                      color: Colors.blue,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        trailing: PopupMenuButton(
                          icon: const Icon(Icons.more_vert),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: ListTile(
                                onTap: () {
                                  Navigator.pop(context);
                                  _editOwner(owner['id']?.toString() ?? '',
                                      owner, context);
                                },
                                leading: const Icon(
                                  Icons.edit_square,
                                  color: Colors.blueAccent,
                                ),
                                title: const Text('ແກ້ໄຂ'),
                              ),
                            ),
                            PopupMenuItem(
                              child: ListTile(
                                onTap: () {
                                  Navigator.pop(context);
                                  _deleteOwner(
                                      context, owner['id']?.toString() ?? '');
                                },
                                leading:
                                    const Icon(Icons.delete, color: Colors.red),
                                title: const Text('ລຶບ'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  Center(child: Text('Error: $error')),
            ),
          ),
        ],
      ),
    );
  }
}

class OwnerReportGenerator {
  Future<void> generateOwnerReport(BuildContext context) async {
    debugPrint('Generating owner report in OwnerReportGenerator...');
    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance.collection('tb_owner').get();
      final List<Map<String, dynamic>> owners =
          snapshot.docs.map((doc) => doc.data()).toList();
      if (context.mounted) {
        OwnerReportGenerator.showReport(context, owners);
      }
    } catch (e) {
      debugPrint('Error generating report: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating report: $e')),
        );
      }
    }
  }

  static void showReport(
      BuildContext context, List<Map<String, dynamic>> owners) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdfPreviewScreen(owners: owners),
      ),
    );
  }
}

class PdfPreviewScreen extends StatefulWidget {
  final List<Map<String, dynamic>> owners;
  const PdfPreviewScreen({
    Key? key,
    required this.owners,
  }) : super(key: key);

  @override
  _PdfPreviewScreenState createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  @override
  void dispose() {
    debugPrint('Disposing _PdfPreviewScreenState...');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ພິມລາຍງານເຈົ້າຂອງເຮືອ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            onPressed: () => _printPdf(),
            tooltip: 'ພິມລາຍງານ',
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => _generatePdf(format),
        pdfFileName:
            'owner_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
      ),
    );
  }

  Future<Uint8List> _generatePdf(PdfPageFormat format) async {
    debugPrint('Generating PDF...');
    final pdf = pw.Document();

    final phetsarathFontData =
        await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
    final phetsarathBoldFontData =
        await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
    final phetsarathFont = pw.Font.ttf(phetsarathFontData);
    final phetsarathBoldFont = pw.Font.ttf(phetsarathBoldFontData);

    final notoSansFontData =
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final notoSansFont = pw.Font.ttf(notoSansFontData);

    final logoImageData = await rootBundle.load('images/logoreport.jpg');
    final logoImage = pw.MemoryImage(logoImageData.buffer.asUint8List());

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => _buildHeader(
            context, phetsarathFont, phetsarathBoldFont, notoSansFont, logoImage),
        footer: (context) => _buildFooter(context, phetsarathFont, notoSansFont,
            context.pageNumber, context.pagesCount),
        build: (context) => [
          _buildContent(phetsarathFont, phetsarathBoldFont, notoSansFont),
        ],
      ),
    );

    debugPrint('PDF generation completed.');
    return pdf.save();
  }

  pw.Widget _buildHeader(pw.Context context, pw.Font phetsarathFont,
      pw.Font phetsarathBoldFont, pw.Font notoSansFont, pw.MemoryImage logoImage) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          alignment: pw.Alignment.center,
          child: pw.Image(
            logoImage,
            width: 100,
            height: 100,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Text(
          'ລາຍງານຂໍ້ມູນເຈົ້າຂອງເຮືອ',
          style: pw.TextStyle(
            font: phetsarathBoldFont,
            fontSize: 24,
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'ວັນທີພິມ: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
              style: pw.TextStyle(
                font: phetsarathFont,
                fontSize: 12,
              ),
            ),
            pw.Text(
              'ຈຳນວນເຈົ້າຂອງເຮືອ: ${widget.owners.length} ຄົນ',
              style: pw.TextStyle(
                font: phetsarathFont,
                fontSize: 12,
              ),
            ),
          ],
        ),
        pw.Divider(),
      ],
    );
  }

  pw.Widget _buildContent(pw.Font phetsarathFont, pw.Font phetsarathBoldFont,
      pw.Font notoSansFont) {
    return pw.Column(
      children: [
        pw.Table(
          border: pw.TableBorder.all(),
          columnWidths: {
            0: const pw.FlexColumnWidth(0.8), // ລຳດັບ
            1: const pw.FlexColumnWidth(2.5), // ຊື່
            2: const pw.FlexColumnWidth(2), // ວັນເດືອນປີເກີດ
            3: const pw.FlexColumnWidth(2), // ບ້ານ
            4: const pw.FlexColumnWidth(2), // ເມືອງ
            5: const pw.FlexColumnWidth(2), // ແຂວງ
            6: const pw.FlexColumnWidth(1.5), // ເບີໂທ
            7: const pw.FlexColumnWidth(1.5), // ທະບຽນ
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: PdfColors.grey300,
              ),
              children: [
                _buildTableHeader('ລຳດັບ', phetsarathBoldFont),
                _buildTableHeader('ຊື່ ແລະ ນາມສະກຸນ', phetsarathBoldFont),
                _buildTableHeader('ວັນເດືອນປີເກີດ', phetsarathBoldFont),
                _buildTableHeader('ບ້ານ', phetsarathBoldFont),
                _buildTableHeader('ເມືອງ', phetsarathBoldFont),
                _buildTableHeader('ແຂວງ', phetsarathBoldFont),
                _buildTableHeader('ເບີໂທ', phetsarathBoldFont),
                _buildTableHeader('ເລກທະບຽນເຮືອ', phetsarathBoldFont),
              ],
            ),
            ...widget.owners.asMap().entries.map((entry) {
              final index = entry.key;
              final owner = entry.value;
              return pw.TableRow(
                children: [
                  _buildTableCell('${index + 1}', notoSansFont),
                  _buildTableCell(
                      owner['name']?.toString() ?? '', phetsarathFont),
                  _buildTableCell(
                      owner['birthday']?.toString() ?? '', phetsarathFont),
                  _buildTableCell(
                      owner['village']?.toString() ?? '', phetsarathFont),
                  _buildTableCell(
                      owner['district']?.toString() ?? '', phetsarathFont),
                  _buildTableCell(
                      owner['province']?.toString() ?? '', phetsarathFont),
                  _buildTableCell(
                      owner['phone']?.toString() ?? '', phetsarathFont),
                  _buildTableCell(
                      owner['licenseplate']?.toString() ?? '', phetsarathFont),
                ],
              );
            }).toList(),
          ],
        ),
        pw.SizedBox(height: 20),
      ],
    );
  }

  pw.Widget _buildTableHeader(String text, pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      alignment: pw.Alignment.center,
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: 12,
        ),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildTableCell(String text, pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: 10,
        ),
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
        style: pw.TextStyle(
          font: phetsarathFont,
          fontSize: 10,
        ),
      ),
    );
  }

  Future<Uint8List> _printPdf() async {
    debugPrint('Printing PDF...');
    try {
      final pdfData = await _generatePdf(PdfPageFormat.a4);
      await Printing.layoutPdf(
        onLayout: (format) => Future.value(pdfData),
        name:
            'owner_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
      );
      debugPrint('PDF printed successfully.');
      return pdfData;
    } catch (e) {
      debugPrint('Error printing PDF: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ເກີດຂໍ້ຜິດພາດໃບການພິມ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      rethrow;
    }
  }
}

class FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;

  const FullScreenImageViewer({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: PhotoView(
          imageProvider: NetworkImage(imageUrl),
          minScale: PhotoViewComputedScale.contained,
          maxScale: PhotoViewComputedScale.covered * 2,
        ),
      ),
    );
  }
}

class RegisterOwnerPage extends StatefulWidget {
  final Map<String, dynamic> initialData;
  final bool isEditMode;

  const RegisterOwnerPage({
    Key? key,
    required this.initialData,
    required this.isEditMode,
  }) : super(key: key);

  @override
  State<RegisterOwnerPage> createState() => _RegisterOwnerPageState();
}

class _RegisterOwnerPageState extends State<RegisterOwnerPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _birthdayController = TextEditingController();
  final TextEditingController _villageController = TextEditingController();
  final TextEditingController _districtController = TextEditingController();
  final TextEditingController _licensePlateController = TextEditingController();
  String? _gender;
  String? _province;
  File? _profileImageFile;
  File? _cardImageFile;
  String? documentId;

  bool _isDisposed = false;
  bool _isLoading = false;
  UploadTask? _profileUploadTask;
  UploadTask? _cardUploadTask;

  final List<String> provinces = [
    'ວຽງຈັນ',
    'ອຸດົມໄຊ',
    'ໄຊຍະບູລີ',
    'ຜົງສາລີ',
    'ຊຽງຂວາງ',
    'ບໍລິຄຳໄຊ',
    'ຫຼວງພະບາງ',
    'ຄຳມວນ',
    'ບໍແກ້ວ',
    'ຈຳປາສັກ'
  ];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  @override
  void initState() {
    super.initState();
    debugPrint('RegisterOwnerPage: Initializing _RegisterOwnerPageState...');
    if (widget.isEditMode) {
      _populateFields(widget.initialData);
    }
  }

  @override
  void dispose() {
    debugPrint('RegisterOwnerPage: Disposing _RegisterOwnerPageState...');
    _isDisposed = true;
    // Safely cancel upload tasks only if they exist and are not completed
    if (_profileUploadTask != null &&
        (_profileUploadTask!.snapshot.state != TaskState.success &&
            _profileUploadTask!.snapshot.state != TaskState.canceled)) {
      _profileUploadTask?.cancel();
      debugPrint('RegisterOwnerPage: Cancelled _profileUploadTask');
    }
    if (_cardUploadTask != null &&
        (_cardUploadTask!.snapshot.state != TaskState.success &&
            _cardUploadTask!.snapshot.state != TaskState.canceled)) {
      _cardUploadTask?.cancel();
      debugPrint('RegisterOwnerPage: Cancelled _cardUploadTask');
    }
    _profileUploadTask = null;
    _cardUploadTask = null;
    _nameController.dispose();
    _phoneController.dispose();
    _birthdayController.dispose();
    _villageController.dispose();
    _districtController.dispose();
    _licensePlateController.dispose();
    super.dispose();
  }

  void _populateFields(Map<String, dynamic> data) {
    if (_isDisposed) {
      debugPrint('RegisterOwnerPage: Aborted _populateFields due to disposal');
      return;
    }
    debugPrint('RegisterOwnerPage: Populating fields with initial data...');
    _nameController.text = data['name']?.toString() ?? '';
    _phoneController.text = data['phone']?.toString() ?? '';
    _birthdayController.text = data['birthday']?.toString() ?? '';
    _villageController.text = data['village']?.toString() ?? '';
    _districtController.text = data['district']?.toString() ?? '';
    _licensePlateController.text = data['licenseplate']?.toString() ?? '';
    _province = data['province']?.toString();
    _gender = data['gender']?.toString();
    documentId = widget.initialData['id']?.toString() ?? '';
    debugPrint('RegisterOwnerPage: Document ID set to: $documentId');
  }

  void _showSnackBar(String message) {
    if (!mounted || _isDisposed) {
      debugPrint(
          'RegisterOwnerPage: Cannot show snackbar - widget unmounted: $message');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _safeSetState(VoidCallback fn) {
    if (!mounted || _isDisposed) {
      debugPrint('RegisterOwnerPage: Cannot update state - widget unmounted');
      return;
    }
    setState(fn);
  }

  Future<void> _pickImage(File? currentImage, String imageType) async {
    debugPrint('RegisterOwnerPage: Picking image for $imageType...');
    if (!mounted || _isDisposed) {
      debugPrint('RegisterOwnerPage: Aborted _pickImage due to disposal');
      return Future.value();
    }
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      if (!mounted || _isDisposed) {
        debugPrint(
            'RegisterOwnerPage: Aborted _pickImage after picking due to disposal');
        return Future.value();
      }
      if (pickedFile != null) {
        _safeSetState(() {
          if (imageType == 'profile') {
            _profileImageFile = File(pickedFile.path);
          } else if (imageType == 'card') {
            _cardImageFile = File(pickedFile.path);
          }
        });
        debugPrint(
            'RegisterOwnerPage: Image picked for $imageType: ${pickedFile.path}');
      } else {
        debugPrint('RegisterOwnerPage: No image picked for $imageType');
      }
    } catch (e) {
      debugPrint('RegisterOwnerPage: Error picking image for $imageType: $e');
      if (!mounted || _isDisposed) {
        return Future.value();
      }
      _showSnackBar('Error picking image: $e');
    }
    return Future.value();
  }

  Future<String?> _uploadImage(File image, String imageType) async {
    debugPrint('RegisterOwnerPage: Uploading $imageType image...');
    if (!mounted || _isDisposed) {
      debugPrint('RegisterOwnerPage: Aborted _uploadImage due to disposal');
      return null;
    }
    try {
      final storageRef = _storage
          .ref()
          .child('${imageType}_images/${DateTime.now().toIso8601String()}');
      final uploadTask = storageRef.putFile(image);
      if (imageType == 'profile') {
        _profileUploadTask = uploadTask;
      } else if (imageType == 'card') {
        _cardUploadTask = uploadTask;
      }
      final snapshot = await uploadTask;
      if (!mounted || _isDisposed) {
        debugPrint(
            'RegisterOwnerPage: Aborted _uploadImage after upload due to disposal');
        return null;
      }
      final downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('RegisterOwnerPage: $imageType image uploaded: $downloadUrl');
      // Clear the task reference after successful upload
      if (imageType == 'profile') {
        _profileUploadTask = null;
      } else if (imageType == 'card') {
        _cardUploadTask = null;
      }
      return downloadUrl;
    } catch (e) {
      if (e.toString().contains('canceled') ||
          e.toString().contains('cancelled')) {
        debugPrint('RegisterOwnerPage: $imageType upload was cancelled');
        return null;
      }
      debugPrint('RegisterOwnerPage: Error uploading $imageType image: $e');
      if (!mounted || _isDisposed) return null;
      _showSnackBar('Image upload failed: $e');
      // Clear the task reference on error
      if (imageType == 'profile') {
        _profileUploadTask = null;
      } else if (imageType == 'card') {
        _cardUploadTask = null;
      }
      return null;
    }
  }

  Future<void> _saveOwnerToFirestore() async {
    debugPrint('RegisterOwnerPage: Saving owner to Firestore...');
    if (!mounted || _isDisposed) {
      debugPrint(
          'RegisterOwnerPage: Aborted _saveOwnerToFirestore due to disposal');
      return;
    }
    if (_isLoading) {
      debugPrint('RegisterOwnerPage: Save operation already in progress');
      return;
    }
    if (_formKey.currentState!.validate()) {
      if (_gender == null) {
        _showSnackBar('ກະລຸນາເລືອກເພດ');
        return;
      }
      if (!widget.isEditMode && _cardImageFile == null) {
        _showSnackBar('ກະລຸນາອັບໂຫຼດຮູບພາບບັດ');
        return;
      }
      try {
        _safeSetState(() {
          _isLoading = true;
        });
        String? profileImageUrl;
        String? cardImageUrl;
        if (_profileImageFile != null) {
          profileImageUrl = await _uploadImage(_profileImageFile!, 'profile');
          if (profileImageUrl == null) {
            debugPrint(
                'RegisterOwnerPage: Profile image upload failed, aborting save');
            _safeSetState(() {
              _isLoading = false;
            });
            return;
          }
        }
        if (!mounted || _isDisposed) {
          debugPrint(
              'RegisterOwnerPage: Aborted _saveOwnerToFirestore during image uploads');
          return;
        }
        if (_cardImageFile != null) {
          cardImageUrl = await _uploadImage(_cardImageFile!, 'card');
          if (cardImageUrl == null) {
            debugPrint(
                'RegisterOwnerPage: Card image upload failed, aborting save');
            _safeSetState(() {
              _isLoading = false;
            });
            return;
          }
        }
        if (!mounted || _isDisposed) {
          debugPrint(
              'RegisterOwnerPage: Aborted _saveOwnerToFirestore after image uploads');
          return;
        }
        final ownerData = {
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'birthday': _birthdayController.text.trim(),
          'gender': _gender,
          'village': _villageController.text.trim(),
          'district': _districtController.text.trim(),
          'province': _province,
          'licenseplate': _licensePlateController.text.trim(),
          'profileImage': profileImageUrl ??
              (widget.initialData['profileImage']?.toString() ?? ''),
          'cardImage': cardImageUrl ??
              (widget.initialData['cardImage']?.toString() ?? ''),
        };
        if (widget.isEditMode && documentId != null && documentId!.isNotEmpty) {
          await _firestore
              .collection('tb_owner')
              .doc(documentId)
              .update(ownerData);
          debugPrint(
              'RegisterOwnerPage: Owner updated in Firestore: $documentId');
        } else {
          final docRef = await _firestore.collection('tb_owner').add(ownerData);
          debugPrint(
              'RegisterOwnerPage: New owner created in Firestore: ${docRef.id}');
        }
        if (!mounted || _isDisposed) {
          debugPrint(
              'RegisterOwnerPage: Aborted _saveOwnerToFirestore after Firestore operation');
          return;
        }
        _safeSetState(() {
          _isLoading = false;
        });
        _showSnackBar('Owner saved successfully');
        Navigator.pop(context, ownerData);
      } catch (e) {
        debugPrint('RegisterOwnerPage: Error saving owner to Firestore: $e');
        if (!mounted || _isDisposed) return;
        _safeSetState(() {
          _isLoading = false;
        });
        _showSnackBar('Error: $e');
      }
    } else {
      debugPrint('RegisterOwnerPage: Form validation failed');
      _showSnackBar('Please fill in all required fields');
    }
  }

  Future<void> _deleteOwner() async {
    debugPrint('RegisterOwnerPage: Deleting owner: $documentId...');
    if (!mounted || _isDisposed) {
      debugPrint('RegisterOwnerPage: Aborted _deleteOwner due to disposal');
      return;
    }
    if (_isLoading) {
      debugPrint('RegisterOwnerPage: Delete operation already in progress');
      return;
    }
    if (widget.isEditMode && documentId != null && documentId!.isNotEmpty) {
      try {
        _safeSetState(() {
          _isLoading = true;
        });
        // Fetch the owner document
        final doc = await _firestore.collection('tb_owner').doc(documentId).get();
        if (!mounted || _isDisposed) {
          debugPrint('RegisterOwnerPage: Aborted _deleteOwner after Firestore get');
          return;
        }
        final data = doc.data();
        if (data != null) {
          // Delete profile image from Storage if it exists
          if (data['profileImage'] != null &&
              data['profileImage'].toString().isNotEmpty) {
            try {
              await _storage.refFromURL(data['profileImage'].toString()).delete();
              debugPrint('RegisterOwnerPage: Profile image deleted from Storage');
            } catch (e) {
              debugPrint('RegisterOwnerPage: Error deleting profile image: $e');
            }
          }
          if (!mounted || _isDisposed) {
            debugPrint('RegisterOwnerPage: Aborted _deleteOwner after profile image delete');
            return;
          }
          // Delete card image from Storage if it exists
          if (data['cardImage'] != null && data['cardImage'].toString().isNotEmpty) {
            try {
              await _storage.refFromURL(data['cardImage'].toString()).delete();
              debugPrint('RegisterOwnerPage: Card image deleted from Storage');
            } catch (e) {
              debugPrint('RegisterOwnerPage: Error deleting card image: $e');
            }
          }
        }
        if (!mounted || _isDisposed) {
          debugPrint('RegisterOwnerPage: Aborted _deleteOwner after Storage delete');
          return;
        }
        // Delete the owner document from Firestore
        await _firestore.collection('tb_owner').doc(documentId).delete();
        debugPrint('RegisterOwnerPage: Owner deleted from Firestore: $documentId');
        if (!mounted || _isDisposed) {
          debugPrint('RegisterOwnerPage: Aborted _deleteOwner after Firestore delete');
          return;
        }
        _safeSetState(() {
          _isLoading = false;
        });
        _showSnackBar('Owner deleted successfully');
        Navigator.pop(context);
      } catch (e) {
        debugPrint('RegisterOwnerPage: Error deleting owner: $e');
        if (!mounted || _isDisposed) return;
        _safeSetState(() {
          _isLoading = false;
        });
        _showSnackBar('Error deleting owner: $e');
      }
    } else {
      debugPrint('RegisterOwnerPage: Cannot delete - invalid document ID or not in edit mode');
      _showSnackBar('Unable to delete non-existent owner');
    }
  }

  InputDecoration _buildInputDecoration(String hintText) {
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
    );
  }

  void _cancel() {
    debugPrint('RegisterOwnerPage: Cancelling operation...');
    if (mounted && !_isDisposed) {
      Navigator.pop(context);
    }
  }

  Future<void> _showDatePicker() async {
    if (!mounted || _isDisposed) {
      debugPrint('RegisterOwnerPage: Aborted date picker due to disposal');
      return;
    }
    try {
      final DateTime? pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(1900),
        lastDate: DateTime.now(),
      );
      if (!mounted || _isDisposed) {
        debugPrint('RegisterOwnerPage: Aborted date picker after selection');
        return;
      }
      if (pickedDate != null) {
        _safeSetState(() {
          _birthdayController.text =
              pickedDate.toIso8601String().split('T').first;
        });
        debugPrint(
            'RegisterOwnerPage: Date picked: ${_birthdayController.text}');
      }
    } catch (e) {
      debugPrint('RegisterOwnerPage: Error showing date picker: $e');
      if (!mounted || _isDisposed) return;
      _showSnackBar('Error selecting date: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            backgroundColor: const Color.fromARGB(255, 22, 6, 239),
            title: Text(
              widget.isEditMode ? 'ແກ້ໄຂເຈົ້າຂອງເຮືອ' : 'ເພີມເຈົ້າຂອງເຮືອ',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: _isLoading ? null : _cancel,
            ),
            actions: widget.isEditMode
                ? [
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.white),
                      onPressed: _isLoading ? null : _deleteOwner,
                      tooltip: 'Delete Owner',
                    ),
                  ]
                : [],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _isLoading
                        ? null
                        : () => _pickImage(_profileImageFile, 'profile'),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundImage: _profileImageFile != null
                              ? FileImage(_profileImageFile!)
                              : (widget.initialData['profileImage']
                                          ?.toString()
                                          .isNotEmpty ==
                                      true
                                  ? NetworkImage(
                                      widget.initialData['profileImage']
                                          .toString())
                                  : null) as ImageProvider?,
                          child: _profileImageFile == null &&
                                  (widget.initialData['profileImage']
                                          ?.toString()
                                          .isEmpty !=
                                      false)
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        const Text(
                          'ຮູບພາບ',
                          style: TextStyle(
                              fontSize: 20,
                              color: Color.fromARGB(255, 161, 155, 155)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: _isLoading
                        ? null
                        : () => _pickImage(_cardImageFile, 'card'),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundImage: _cardImageFile != null
                              ? FileImage(_cardImageFile!)
                              : (widget.initialData['cardImage']
                                          ?.toString()
                                          .isNotEmpty ==
                                      true
                                  ? NetworkImage(
                                      widget.initialData['cardImage'].toString())
                                  : null) as ImageProvider?,
                          child: _cardImageFile == null &&
                                  (widget.initialData['cardImage']
                                          ?.toString()
                                          .isEmpty !=
                                      false)
                              ? const Icon(Icons.credit_card)
                              : null,
                        ),
                        const Text(
                          'ຮູບພາບບັດປະຈຳຕົວ',
                          style: TextStyle(
                              fontSize: 20,
                              color: Color.fromARGB(255, 161, 155, 155)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ຊື່ ແລະ ນາມສະກຸນ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: _nameController,
                        decoration:
                            _buildInputDecoration('ຊື່ ແລະ ນາມສະກຸນ'),
                        enabled: !_isLoading,
                        validator: (value) => value!.isEmpty
                            ? 'ກະລຸນາປ້ອນຊື່ ແລະ ນາມສະກຸນ'
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ເບີໂທ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: _phoneController,
                        decoration: _buildInputDecoration('ເບີໂທ'),
                        keyboardType: TextInputType.phone,
                        enabled: !_isLoading,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'ກະລຸນາປ້ອນເບີໂທ';
                          } else if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
                            return 'ກະລຸນາປ້ອນເບີໂທທີ່ຖືກຕ້ອງ';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ເລກທະບຽນເຮືອ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: _licensePlateController,
                        decoration: _buildInputDecoration('ທະບຽນ'),
                        enabled: !_isLoading,
                        validator: (value) =>
                            value!.isEmpty ? 'ກະລຸນາປ້ອນທະບຽນ' : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ບ້ານ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: _villageController,
                        decoration: _buildInputDecoration('ບ້ານ'),
                        enabled: !_isLoading,
                        validator: (value) =>
                            value!.isEmpty ? 'ກະລຸນາປ້ອນບ້ານ' : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ເມືອງ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: _districtController,
                        decoration: _buildInputDecoration('ເມືອງ'),
                        enabled: !_isLoading,
                        validator: (value) =>
                            value!.isEmpty ? 'ກະລຸນາປ້ອນເມືອງ' : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ແຂວງ',
                        style: TextStyle(fontSize: 16),
                      ),
                      DropdownButtonFormField<String>(
                        value: _province,
                        decoration: _buildInputDecoration('ແຂວງ'),
                        items: provinces.map((province) {
                          return DropdownMenuItem<String>(
                            value: province,
                            child: Text(province),
                          );
                        }).toList(),
                        onChanged: _isLoading
                            ? null
                            : (value) {
                                _safeSetState(() {
                                  _province = value;
                                });
                              },
                        validator: (value) =>
                            value == null ? 'ກະລຸນາເລືອກແຂວງ' : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        'ເພດ:',
                        style: TextStyle(fontSize: 16),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('ຊາຍ'),
                          value: 'ຊາຍ',
                          groupValue: _gender,
                          onChanged: _isLoading
                              ? null
                              : (value) {
                                  _safeSetState(() {
                                    _gender = value;
                                  });
                                },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('ຍິງ'),
                          value: 'ຍິງ',
                          groupValue: _gender,
                          onChanged: _isLoading
                              ? null
                              : (value) {
                                  _safeSetState(() {
                                    _gender = value;
                                  });
                                },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ວັນເດືອນປີເກີດ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: _birthdayController,
                        decoration: _buildInputDecoration('ວັນເດືອນປີເກີດ')
                            .copyWith(
                          prefixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today),
                            onPressed: _isLoading ? null : _showDatePicker,
                          ),
                        ),
                        readOnly: true,
                        onTap: _isLoading ? null : _showDatePicker,
                        validator: (value) => value!.isEmpty
                            ? 'ກະລຸນາເລືອກວັນເດືອນປີເກີດ'
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: _isLoading ? null : _saveOwnerToFirestore,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.isEditMode
                              ? const Color.fromARGB(255, 90, 114, 235)
                              : const Color.fromARGB(255, 8, 39, 239),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                        ),
                        child: Text(
                          widget.isEditMode ? 'ແກ້ໄຂ' : 'ບັນທຶກ',
                          style:
                              const TextStyle(fontSize: 16, color: Colors.white),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _isLoading ? null : _cancel,
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              const Color.fromARGB(255, 170, 167, 167),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                        ),
                        child: const Text(
                          'ຍົກເລິກ',
                          style: TextStyle(
                              fontSize: 16,
                              color: Color.fromARGB(255, 58, 57, 57)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
        if (_isLoading)
          Container(
            color: Colors.black54,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }
}