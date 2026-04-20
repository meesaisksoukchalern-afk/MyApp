// // ignore_for_file: unnecessary_cast

// import 'dart:typed_data';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:pdf/pdf.dart';
// import 'package:pdf/widgets.dart' as pw;
// import 'package:printing/printing.dart';
// import 'package:intl/intl.dart';
// import 'package:flutter/services.dart' show rootBundle;

// // Riverpod Providers
// final ferryDataProvider =
//     StreamProvider<QuerySnapshot<Map<String, dynamic>>>((ref) {
//   return FirebaseFirestore.instance.collection('tb_fer').snapshots().map(
//       (querySnapshot) => querySnapshot as QuerySnapshot<Map<String, dynamic>>);
// });
// final ownerNamesProvider = FutureProvider((ref) async {
//   final snapshot =
//       await FirebaseFirestore.instance.collection('tb_owner').get();
//   return snapshot.docs.map((doc) => doc['name'] as String).toSet().toList();
// });

// final searchTextProvider = StateProvider((ref) => "");

// class Ferry extends ConsumerWidget {
//   const Ferry({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final ferryDataAsync = ref.watch(ferryDataProvider);
//     ref.watch(ownerNamesProvider);
//     final searchText = ref.watch(searchTextProvider);
//     final searchController = TextEditingController(text: searchText);

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text(
//           'ຈັດການເຮືອບັກ',
//           style: TextStyle(
//               fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
//         ),
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
//           onPressed: () {
//             Navigator.pop(context);
//           },
//         ),
//         backgroundColor: const Color.fromARGB(255, 61, 5, 244),
//         actions: [
//           Text(
//             'ລາຍງານ',
//             style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
//           ),
//           IconButton(
//             icon: const Icon(Icons.article_sharp, color: Colors.white),
//             onPressed: () => ferryDataAsync.whenData((snapshot) {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => FerryReportScreen(ferryData: snapshot),
//                 ),
//               );
//             }),
//             tooltip: 'ພິມລາຍງານ',
//           ),
//         ],
//       ),
//       floatingActionButton: FloatingActionButton(
//         onPressed: () => _openAddOrEditDialog(context, ref, isEditMode: false),
//         backgroundColor: Colors.blueAccent,
//         child: const Icon(Icons.add, color: Colors.white),
//       ),
//       body: Column(
//         children: [
//           _buildSearchAndButtons(context, searchController, ref),
//           Expanded(
//             child: ferryDataAsync.when(
//               loading: () => const Center(child: CircularProgressIndicator()),
//               error: (error, _) => Center(child: Text('Error: $error')),
//               data: (snapshot) =>
//                   _buildFerryList(snapshot, searchText, context, ref),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSearchAndButtons(
//     BuildContext context,
//     TextEditingController searchController,
//     WidgetRef ref,
//   ) {
//     return Padding(
//       padding: const EdgeInsets.all(10.0),
//       child: Container(
//         decoration: BoxDecoration(
//           color: Colors.grey.shade200,
//           borderRadius: BorderRadius.circular(10),
//         ),
//         padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
//         child: Row(
//           children: [
//             Expanded(
//               child: TextField(
//                 controller: searchController,
//                 decoration: InputDecoration(
//                   hintText: "ຄົ້ນຫາ...",
//                   border: InputBorder.none,
//                   prefixIcon: const Icon(Icons.search, color: Colors.grey),
//                   suffixIcon: searchController.text.isNotEmpty
//                       ? IconButton(
//                           icon: const Icon(Icons.clear, color: Colors.grey),
//                           onPressed: () {
//                             searchController.clear();
//                             ref.read(searchTextProvider.notifier).state = "";
//                           },
//                         )
//                       : null,
//                 ),
//                 onChanged: (value) {
//                   ref.read(searchTextProvider.notifier).state = value;
//                 },
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildFerryList(
//     QuerySnapshot snapshot,
//     String searchText,
//     BuildContext context,
//     WidgetRef ref,
//   ) {
//     final filteredItems = snapshot.docs.where((doc) {
//       final name = doc['name']?.toString().toLowerCase() ?? '';
//       return name.contains(searchText.toLowerCase());
//     }).toList();

//     if (filteredItems.isEmpty) {
//       return const Center(child: Text("ບໍ່ມີຂໍ້ມູນໃນລະບົບ"));
//     }

//     return ListView.builder(
//       itemCount: filteredItems.length,
//       itemBuilder: (context, index) {
//         final doc = filteredItems[index];
//         final data = doc.data() as Map? ?? {};

//         return Card(
//           color: Colors.grey.shade200,
//           margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 10),
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
//           child: ListTile(
//             title: Text(data['licenseplate']?.toString() ?? 'N/A'),
//             subtitle:
//                 Text("ເຈົ້າຂອງເຮືອ: ${data['name']?.toString() ?? 'N/A'}"),
//             trailing: PopupMenuButton(
//               icon: const Icon(Icons.more_vert),
//               itemBuilder: (context) => [
//                 PopupMenuItem(
//                   child: ListTile(
//                     onTap: () {
//                       Navigator.pop(context);
//                       _openAddOrEditDialog(
//                         context,
//                         ref,
//                         isEditMode: true,
//                         ferryData: doc,
//                       );
//                     },
//                     leading: const Icon(Icons.edit, color: Colors.blue),
//                     title: const Text('ແກ້ໄຂ'),
//                   ),
//                 ),
//                 PopupMenuItem(
//                   child: ListTile(
//                     onTap: () {
//                       Navigator.pop(context);
//                       _deleteFerry(context, doc.id);
//                     },
//                     leading: const Icon(Icons.delete, color: Colors.red),
//                     title: const Text('ລຶບ'),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }

//   void _openAddOrEditDialog(
//     BuildContext context,
//     WidgetRef ref, {
//     required bool isEditMode,
//     QueryDocumentSnapshot? ferryData,
//   }) {
//     final data = ferryData?.data() as Map? ?? {};
//     final licenseplateController =
//         TextEditingController(text: data['licenseplate']?.toString());
//     String? selectedOwner = data['name']?.toString();

//     showDialog(
//       context: context,
//       builder: (context) {
//         return StatefulBuilder(
//           builder: (context, setState) {
//             return AlertDialog(
//               title: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(isEditMode ? 'ແກ້ໄຂເຮືອບັກ' : 'ເພີມເຮືອບັກ'),
//                 ],
//               ),
//               content: SingleChildScrollView(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     _buildTextField(
//                       label: 'ເລກປ້າຍທະບຽນເຮືອບັກ',
//                       controller: licenseplateController,
//                       validator: (value) {
//                         if (value == null || value.isEmpty) {
//                           return 'ກະລຸນາປ້ອນເລກປ້າຍທະບຽນເຮືອບັກ';
//                         }
//                         return null;
//                       },
//                     ),
//                     Text(
//                       'ເຈົ້າຂອງເຮືອ',
//                       style: TextStyle(fontSize: 16),
//                     ),
//                     _buildOwnerDropdown(ref, selectedOwner, (value) {
//                       setState(() {
//                         selectedOwner = value;
//                       });
//                     }, label: 'ເລືອກເຈົ້າຂອງເຮືອ'),
//                   ],
//                 ),
//               ),
//               actions: [
//                 TextButton(
//                   onPressed: () => Navigator.pop(context),
//                   child: const Text('ຍົກເລິກ'),
//                 ),
//                 ElevatedButton(
//                   onPressed: () async {
//                     if (isEditMode && ferryData != null) {
//                       await _updateFerryData(
//                         context,
//                         ferryData.id,
//                         licenseplateController.text,
//                         selectedOwner,
//                       );
//                     } else {
//                       await _saveFerryData(
//                         context,
//                         ref,
//                         licenseplateController,
//                         selectedOwner,
//                       );
//                     }
//                   },
//                   style: ElevatedButton.styleFrom(
//                       backgroundColor: const Color.fromARGB(255, 25, 66, 234)),
//                   child: const Text('ບັນທຶກ',
//                       style: TextStyle(color: Colors.white)),
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }

//   Widget _buildOwnerDropdown(
//       WidgetRef ref, String? value, ValueChanged<String?> onChanged,
//       {required String label}) {
//     return ref.watch(ownerNamesProvider).when(
//           loading: () => const Center(child: CircularProgressIndicator()),
//           error: (_, __) => const Text('Error loading owners'),
//           data: (owners) {
//             final uniqueOwners = owners.toSet().toList();
//             return DropdownButtonFormField<String>(
//               value: uniqueOwners.contains(value) ? value : null,
//               decoration: InputDecoration(
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10.0),
//                   borderSide: BorderSide.none,
//                 ),
//                 filled: true,
//                 fillColor: Colors.grey.shade200,
//                 hintText: label,
//                 hintStyle: const TextStyle(color: Colors.grey),
//                 isDense: true,
//               ),
//               hint: Text(label),
//               items: uniqueOwners
//                   .map((name) => DropdownMenuItem(
//                         value: name,
//                         child: Text(name),
//                       ))
//                   .toList(),
//               onChanged: onChanged,
//               validator: (value) =>
//                   value == null ? 'ກະລຸນາເລືອກເຈົ້າຂອງເຮືອ' : null,
//             );
//           },
//         );
//   }

//   Widget _buildTextField({
//     required String label,
//     required TextEditingController controller,
//     required String? Function(String?) validator,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           label,
//           style: TextStyle(fontSize: 16),
//         ),
//         TextFormField(
//           controller: controller,
//           decoration: InputDecoration(
//               border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10.0),
//                   borderSide: BorderSide.none),
//               filled: true,
//               fillColor: Colors.grey.shade200,
//               hintText: label,
//               hintStyle: const TextStyle(color: Colors.grey),
//               isDense: true),
//           validator: validator,
//         ),
//         const SizedBox(height: 10),
//       ],
//     );
//   }

//   Future<void> _updateFerryData(
//     BuildContext context,
//     String documentId,
//     String licenseplate,
//     String? owner,
//   ) async {
//     if (licenseplate.isEmpty || owner == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('ກະລຸນາປ້ອນຂໍ້ມູນ')),
//       );
//       return;
//     }

//     try {
//       await FirebaseFirestore.instance
//           .collection('tb_fer')
//           .doc(documentId)
//           .update({
//         'licenseplate': licenseplate,
//         'name': owner,
//       });

//       Navigator.pop(context);
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('ອັບເດດສຳເລັດ!')),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Error: $e')),
//       );
//     }
//   }

//   Future<void> _saveFerryData(
//     BuildContext context,
//     WidgetRef ref,
//     TextEditingController licenseplateController,
//     String? owner,
//   ) async {
//     final licenseplate = licenseplateController.text;

//     if (licenseplate.isEmpty || owner == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('ກະລຸນາປ້ອນຂໍ້ມູນ')),
//       );
//       return;
//     }

//     try {
//       await FirebaseFirestore.instance.collection('tb_fer').add({
//         'licenseplate': licenseplate,
//         'name': owner,
//         'timestamp': FieldValue.serverTimestamp(),
//       });

//       Navigator.pop(context);
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('ບັນທຶກແລ້ວ!')),
//       );
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Error: $e')),
//       );
//     }
//   }

//   Future<void> _deleteFerry(BuildContext context, String documentId) async {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: const Text('ຢືນຢັນການລຶບ'),
//         content: const Text('ທ່ານແນ່ໃຈບໍ່ວ່າຕ້ອງການລຶບຂໍ້ມູນນີ້?'),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: const Text('ຍົກເລິກ'),
//           ),
//           TextButton(
//             onPressed: () async {
//               try {
//                 await FirebaseFirestore.instance
//                     .collection('tb_fer')
//                     .doc(documentId)
//                     .delete();

//                 Navigator.pop(context);
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(content: Text('ລຶບຂໍ້ມູນສຳເລັດແລ້ວ!')),
//                 );
//               } catch (e) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(content: Text('Error: $e')),
//                 );
//               }
//             },
//             child: const Text('ລຶບ', style: TextStyle(color: Colors.red)),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class FerryReportScreen extends StatelessWidget {
//   final QuerySnapshot<Map<String, dynamic>> ferryData;

//   const FerryReportScreen({super.key, required this.ferryData});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
//           onPressed: () {
//             Navigator.pop(context);
//           },
//         ),
//         title: const Text('ລາຍງານເຮືອບັກ',style: TextStyle(color: Colors.white),),
//         backgroundColor: const Color.fromARGB(255, 61, 5, 244),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.print,color: Colors.white,),
//             onPressed: () => _printPdf(context),
//             tooltip: 'ພິມລາຍງານ',
//           ),
//         ],
//       ),
//       body: PdfPreview(
//         build: (format) => _generatePdf(format),
//         pdfFileName:
//             'ferry_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
//       ),
//     );
//   }

//   Future<Uint8List> _generatePdf(PdfPageFormat format) async {
//     final pdf = pw.Document();

//     // Load fonts from assets
//     final phetsarathFontData = await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
//     final phetsarathBoldFontData = await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
//     final phetsarathFont = pw.Font.ttf(phetsarathFontData);
//     final phetsarathBoldFont = pw.Font.ttf(phetsarathBoldFontData);
//     final notoSansFontData = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
//     final notoSansFont = pw.Font.ttf(notoSansFontData);

//     // Load logo from assets
//     final logoImageData = await rootBundle.load('images/logoreport.jpg');
//     final logoImage = pw.MemoryImage(logoImageData.buffer.asUint8List());

//     pdf.addPage(
//       pw.MultiPage(
//         pageFormat: format,
//         margin: const pw.EdgeInsets.all(40),
//         header: (context) => _buildReportHeader(phetsarathFont, phetsarathBoldFont, notoSansFont, logoImage),
//         footer: (context) => _buildFooter(context, phetsarathFont, notoSansFont, context.pageNumber, context.pagesCount),
//         build: (context) => [
//           _buildFerryTable(phetsarathFont, phetsarathBoldFont, notoSansFont),
//           pw.SizedBox(height: 20),
//           _buildReportFooter(phetsarathFont, notoSansFont),
//         ],
//       ),
//     );

//     return pdf.save();
//   }

//   Future<void> _printPdf(BuildContext context) async {
//     try {
//       await Printing.layoutPdf(
//         onLayout: (format) => _generatePdf(format),
//         name:
//             'ferry_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
//       );
//     } catch (e) {
//       if (context.mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('ເກີດຂໍ້ຜິດພາດໃນການພິມ: $e'),
//             backgroundColor: Colors.red,
//           ),
//         );
//       }
//     }
//   }

//   pw.Widget _buildReportHeader(pw.Font phetsarathFont, pw.Font phetsarathBoldFont, pw.Font notoSansFont, pw.MemoryImage logoImage) {
//     return pw.Column(
//       crossAxisAlignment: pw.CrossAxisAlignment.center,
//       children: [
//         // Logo at the top center
//         pw.Container(
//           alignment: pw.Alignment.center,
//           child: pw.Image(
//             logoImage,
//             width: 100, // Adjust width as needed
//             height: 100, // Adjust height as needed
//           ),
//         ),
//         pw.SizedBox(height: 10),
//         pw.Text(
//           'ລາຍງານຂໍ້ມູນເຮືອບັກ',
//           style: pw.TextStyle(font: phetsarathBoldFont, fontSize: 24),
//         ),
//         pw.SizedBox(height: 10),
//         pw.Row(
//           mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//           children: [
//             pw.Text(
//               'ວັນທີພິມ: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
//               style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//             ),
//             pw.Text(
//               'ຈຳນວນເຮືອບັກທັງໝົດ: ${ferryData.docs.length} ລຳ',
//               style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//             ),
//           ],
//         ),
//         pw.Divider(),
//       ],
//     );
//   }

//   pw.Widget _buildFerryTable(pw.Font phetsarathFont, pw.Font phetsarathBoldFont, pw.Font notoSansFont) {
//     return pw.Table(
//       border: pw.TableBorder.all(),
//       columnWidths: {
//         0: const pw.FixedColumnWidth(40),
//         1: const pw.FlexColumnWidth(3),
//         2: const pw.FlexColumnWidth(3),
//       },
//       children: [
//         pw.TableRow(
//           decoration: const pw.BoxDecoration(color: PdfColors.grey300),
//           children: [
//             _buildTableCell('ລຳດັບ', phetsarathBoldFont, isHeader: true),
//             _buildTableCell('ເລກປ້າຍທະບຽນ', phetsarathBoldFont, isHeader: true),
//             _buildTableCell('ເຈົ້າຂອງເຮືອ', phetsarathBoldFont, isHeader: true),
//           ],
//         ),
//         ...ferryData.docs.asMap().entries.map((entry) {
//           final data = entry.value.data();
//           return pw.TableRow(
//             children: [
//               _buildTableCell('${entry.key + 1}', notoSansFont), // Numbers in Noto Sans
//               _buildTableCell(data['licenseplate'] ?? 'N/A', phetsarathFont),
//               _buildTableCell(data['name'] ?? 'N/A', phetsarathFont),
//             ],
//           );
//         }),
//       ],
//     );
//   }

//   pw.Widget _buildTableCell(String text, pw.Font font, {bool isHeader = false}) {
//     return pw.Padding(
//       padding: const pw.EdgeInsets.all(8),
//       child: pw.Text(
//         text,
//         style: pw.TextStyle(
//           font: font,
//           fontSize: 12,
//           fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
//         ),
//       ),
//     );
//   }

//   pw.Widget _buildReportFooter(pw.Font phetsarathFont, pw.Font notoSansFont) {
//     return pw.Align(
//       alignment: pw.Alignment.centerRight,
//       child: pw.Text(
//         'ຈຳນວນເຮືອບັກທັງໝົດ: ${ferryData.docs.length} ລຳ',
//         style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//       ),
//     );
//   }

//   pw.Widget _buildFooter(pw.Context context, pw.Font phetsarathFont, pw.Font notoSansFont, int pageNumber, int pageCount) {
//     return pw.Container(
//       alignment: pw.Alignment.centerRight,
//       margin: const pw.EdgeInsets.only(top: 10),
//       child: pw.Text(
//         'ໜ້າທີ $pageNumber ຈາກ $pageCount',
//         style: pw.TextStyle(
//           font: phetsarathFont, // Lao text
//           fontSize: 10,
//         ),
//       ),
//     );
//   }
// }
