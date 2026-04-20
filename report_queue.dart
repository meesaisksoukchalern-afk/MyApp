// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/services.dart' show rootBundle;
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:intl/intl.dart';
// import 'package:intl/date_symbol_data_local.dart';
// import 'package:pdf/pdf.dart';
// import 'package:pdf/widgets.dart' as pw;
// import 'package:printing/printing.dart';

// // Filter Type Enum
// enum FilterType { day, month, year, custom }

// // Filter providers (default to today)
// final filterTypeProvider = StateProvider((ref) => FilterType.day);
// final startDateProvider = StateProvider((ref) {
//   final now = DateTime.now();
//   return DateTime(now.year, now.month, now.day);
// });
// final endDateProvider = StateProvider((ref) {
//   final now = DateTime.now();
//   return DateTime(now.year, now.month, now.day);
// });
// final searchNameProvider = StateProvider<String>((ref) => '');
// final selectedTicketsProvider = StateProvider<List<String>>((ref) => []);

// // Class to hold ticket data with queue name, employee name, and licensePlate
// class TicketWithQueueName {
//   final QueryDocumentSnapshot ticketDoc;
//   final String name; // From tb_queue
//   final String employeeName; // From tb_ticket
//   final String licensePlate; // From tb_ticket

//   TicketWithQueueName({
//     required this.ticketDoc,
//     required this.name,
//     required this.employeeName,
//     required this.licensePlate,
//   });

//   Map<String, dynamic> get ticketData => ticketDoc.data() as Map<String, dynamic>;
//   String get id => ticketDoc.id;
// }

// // Filtered tickets provider to fetch from both tb_ticket and tb_queue
// final filteredTicketsProvider = StreamProvider<List<TicketWithQueueName>>((ref) {
//   final filterType = ref.watch(filterTypeProvider);
//   final startDate = ref.watch(startDateProvider);
//   final endDate = ref.watch(endDateProvider);
//   final searchName = ref.watch(searchNameProvider).toLowerCase();

//   // Step 1: Query tb_ticket collection
//   Query query = FirebaseFirestore.instance.collection('tb_ticket');

//   return query.snapshots().asyncMap((snapshot) async {
//     List<QueryDocumentSnapshot> tickets = snapshot.docs;

//     // Filter tickets based on date
//     List<QueryDocumentSnapshot> filteredTickets = tickets.where((ticket) {
//       final ticketData = ticket.data() as Map<String, dynamic>? ?? {};
//       DateTime ticketDate;

//       if (ticketData.containsKey('date') && ticketData['date'] is String) {
//         try {
//           ticketDate = DateFormat('dd.MM.yyyy HH:mm').parse(ticketData['date']);
//         } catch (e) {
//           return false;
//         }
//       } else if (ticketData.containsKey('createdAt') && ticketData['createdAt'] is Timestamp) {
//         ticketDate = (ticketData['createdAt'] as Timestamp).toDate();
//       } else {
//         return false;
//       }

//       switch (filterType) {
//         case FilterType.day:
//           final today = DateTime(startDate.year, startDate.month, startDate.day);
//           final tomorrow = today.add(const Duration(days: 1));
//           return ticketDate.isAfter(today) && ticketDate.isBefore(tomorrow);
//         case FilterType.month:
//           final firstDayOfMonth = DateTime(startDate.year, startDate.month, 1);
//           final lastDayOfMonth = (startDate.month < 12)
//               ? DateTime(startDate.year, startDate.month + 1, 1)
//               : DateTime(startDate.year + 1, 1, 1);
//           return ticketDate.isAfter(firstDayOfMonth) && ticketDate.isBefore(lastDayOfMonth);
//         case FilterType.year:
//           final firstDayOfYear = DateTime(startDate.year, 1, 1);
//           final lastDayOfYear = DateTime(startDate.year + 1, 1, 1);
//           return ticketDate.isAfter(firstDayOfYear) && ticketDate.isBefore(lastDayOfYear);
//         case FilterType.custom:
//           final adjustedEndDate = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
//           return ticketDate.isAfter(startDate) &&
//               (ticketDate.isBefore(adjustedEndDate) || ticketDate.isAtSameMomentAs(adjustedEndDate));
//       }
//     }).toList();

//     // Step 2: Fetch name from tb_queue for each ticket using licensePlate from tb_ticket
//     List<TicketWithQueueName> ticketsWithQueueNames = [];
//     for (var ticket in filteredTickets) {
//       final ticketData = ticket.data() as Map<String, dynamic>? ?? {};
//       String employeeName = ticketData['employeeName']?.toString() ?? 'N/A';
//       String licensePlate = ticketData['licensePlate']?.toString() ?? 'ຫຼາກຫຼາຍ';
//       String name = 'N/A'; // Default if no name is found

//       // Step 3: Query tb_queue using licensePlate to get the name
//       if (licensePlate != 'ຫຼາກຫຼາຍ') {
//         try {
//           QuerySnapshot queueSnapshot = await FirebaseFirestore.instance
//               .collection('tb_queue')
//               .where('licenseplate', isEqualTo: licensePlate)
//               .limit(1)
//               .get();

//           if (queueSnapshot.docs.isNotEmpty) {
//             final queueData = queueSnapshot.docs.first.data() as Map<String, dynamic>;
//             name = queueData['name']?.toString() ?? 'N/A';
//           }
//         } catch (e) {
//           name = 'N/A';
//         }
//       }

//       // Apply name filter
//       if (searchName.isNotEmpty && !name.toLowerCase().contains(searchName)) {
//         continue;
//       }

//       ticketsWithQueueNames.add(TicketWithQueueName(
//         ticketDoc: ticket,
//         name: name,
//         employeeName: employeeName,
//         licensePlate: licensePlate,
//       ));
//     }

//     // Sort tickets by date (descending)
//     ticketsWithQueueNames.sort((a, b) {
//       final ticketDataA = a.ticketData;
//       final ticketDataB = b.ticketData;
//       DateTime dateA = ticketDataA.containsKey('date') && ticketDataA['date'] is String
//           ? DateFormat('dd.MM.yyyy HH:mm').parse(ticketDataA['date'])
//           : (ticketDataA['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
//       DateTime dateB = ticketDataB.containsKey('date') && ticketDataB['date'] is String
//           ? DateFormat('dd.MM.yyyy HH:mm').parse(ticketDataB['date'])
//           : (ticketDataB['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
//       return dateB.compareTo(dateA);
//     });

//     return ticketsWithQueueNames;
//   }).handleError((error) {
//     return <TicketWithQueueName>[];
//   });
// });

// // Summary data provider with carType counts and totals
// final summaryDataProvider = Provider((ref) {
//   final ticketsAsync = ref.watch(filteredTicketsProvider);

//   return ticketsAsync.maybeWhen(
//     data: (tickets) {
//       double totalIncome = 0;
//       Map<String, Map<String, dynamic>> carTypeStats = {};
//       Map<DateTime, double> dailyIncome = {};

//       for (var ticket in tickets) {
//         final ticketData = ticket.ticketData;
//         final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0;
//         final carType = ticketData['carType']?.toString() ?? 'Unknown';
//         totalIncome += price;

//         carTypeStats.putIfAbsent(carType, () => {'count': 0, 'totalPrice': 0.0});
//         carTypeStats[carType]!['count'] += 1;
//         carTypeStats[carType]!['totalPrice'] += price;

//         DateTime date;
//         if (ticketData.containsKey('date') && ticketData['date'] is String) {
//           try {
//             date = DateFormat('dd.MM.yyyy HH:mm').parse(ticketData['date']);
//           } catch (e) {
//             continue;
//           }
//         } else if (ticketData.containsKey('createdAt') && ticketData['createdAt'] is Timestamp) {
//           date = (ticketData['createdAt'] as Timestamp).toDate();
//         } else {
//           continue;
//         }

//         final dateOnly = DateTime(date.year, date.month, date.day);
//         dailyIncome[dateOnly] = (dailyIncome[dateOnly] ?? 0) + price;
//       }

//       DateTime? maxDay;
//       double maxIncome = 0;
//       DateTime? minDay;
//       double minIncome = dailyIncome.isEmpty ? 0 : double.infinity;

//       dailyIncome.forEach((date, amount) {
//         if (amount > maxIncome) {
//           maxIncome = amount;
//           maxDay = date;
//         }
//         if (amount < minIncome) {
//           minIncome = amount;
//           minDay = date;
//         }
//       });
//       final avgIncome = dailyIncome.isEmpty ? 0.0 : totalIncome / dailyIncome.length;

//       return {
//         'totalIncome': totalIncome,
//         'avgIncome': avgIncome,
//         'maxDay': maxDay,
//         'maxIncome': maxIncome,
//         'minDay': minDay,
//         'minIncome': minIncome,
//         'dailyIncome': dailyIncome,
//         'ticketCount': tickets.length,
//         'carTypeStats': carTypeStats,
//         'totalCarTypeCount': carTypeStats.length,
//       };
//     },
//     orElse: () => {
//       'totalIncome': 0.0,
//       'avgIncome': 0.0,
//       'maxDay': null,
//       'maxIncome': 0.0,
//       'minDay': null,
//       'minIncome': 0.0,
//       'dailyIncome': {},
//       'ticketCount': 0,
//       'carTypeStats': <String, Map<String, dynamic>>{},
//       'totalCarTypeCount': 0,
//     },
//   );
// });

// class ReportQueue extends ConsumerWidget {
//   const ReportQueue({Key? key}) : super(key: key);
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     initializeDateFormatting('lo_LA');
//     final filterType = ref.watch(filterTypeProvider);
//     final startDate = ref.watch(startDateProvider);
//     final endDate = ref.watch(endDateProvider);
//     final searchName = ref.watch(searchNameProvider);

//     final dateFormat = DateFormat('dd/MM/yyyy', 'lo_LA');
//     final monthFormat = DateFormat('MMMM yyyy', 'lo_LA');
//     final currencyFormat = NumberFormat('#,###', 'lo_LA');

//     String periodTitle = '';
//     switch (filterType) {
//       case FilterType.day:
//         periodTitle = 'ວັນທີ ${dateFormat.format(startDate)}';
//         break;
//       case FilterType.month:
//         periodTitle = monthFormat.format(startDate);
//         break;
//       case FilterType.year:
//         periodTitle = 'ປີ ${startDate.year}';
//         break;
//       case FilterType.custom:
//         periodTitle = '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}';
//         break;
//     }

//     final ticketsAsync = ref.watch(filteredTicketsProvider);
//     final summary = ref.watch(summaryDataProvider);
//     final selectedTickets = ref.watch(selectedTicketsProvider);

//     return Scaffold(
//       appBar: AppBar(
//         flexibleSpace: Container(
//           decoration: const BoxDecoration(
//             gradient: LinearGradient(
//               colors: [Color.fromARGB(255, 20, 6, 216), Color.fromARGB(255, 30, 7, 236)],
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//             ),
//           ),
//         ),
//         title: const Text(
//           'ລາຍງານການອອກຄິວ',
//           style: TextStyle(
//             color: Colors.white,
//             fontWeight: FontWeight.bold,
//             fontSize: 20,
//             fontFamily: 'NotoSansLao',
//           ),
//         ),
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
//           onPressed: () => Navigator.pop(context),
//         ),
//         actions: [
//           // IconButton(
//           //   icon: const Icon(Icons.refresh, color: Colors.white),
//           //   onPressed: () => ref.refresh(filteredTicketsProvider),
//           // ),
//           IconButton(
//             icon: const Icon(Icons.print, color: Colors.white),
//             onPressed: () => _showPrintOptions(
//                 context, ref, ticketsAsync, summary, periodTitle),
//           ),
//         ],
//       ),
//       body: Container(
//         color: Colors.grey[100],
//         child: SingleChildScrollView(
//           child: Column(
//             children: [
//               _buildFilterControls(context, ref),
//               _buildSearchBar(context, ref),
//               Padding(
//                 padding: const EdgeInsets.all(16.0),
//                 child: Row(
//                   children: [
//                     const Icon(Icons.calendar_today, color: Color(0xFF1E88E5)),
//                     const SizedBox(width: 12.0),
//                     Text(
//                       periodTitle,
//                       style: const TextStyle(
//                         fontSize: 20,
//                         fontWeight: FontWeight.bold,
//                         color: Color(0xFF1E88E5),
//                         fontFamily: 'NotoSansLao',
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               if (searchName.isNotEmpty)
//                 Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 16.0),
//                   child: Text(
//                     'ຄົ້ນຫາ: $searchName',
//                     style: const TextStyle(
//                       fontSize: 16,
//                       color: Colors.grey,
//                       fontFamily: 'NotoSansLao',
//                     ),
//                   ),
//                 ),
//               if ((summary['totalIncome'] as num) > 0)
//                 _buildSummaryCard(context, summary, currencyFormat, dateFormat),
//               _buildCarTypeStats(context, summary, currencyFormat),
//               ticketsAsync.when(
//                 data: (tickets) => tickets.isEmpty
//                     ? const Padding(
//                         padding: EdgeInsets.all(20.0),
//                         child: Text(
//                           'ບໍ່ມີຂໍ້ມູນໃນຊ່ວງເວລາທີ່ເລືອກ',
//                           style: TextStyle(
//                             fontSize: 16,
//                             color: Colors.grey,
//                             fontFamily: 'NotoSansLao',
//                           ),
//                         ),
//                       )
//                     : _buildDataTable(context, ref, tickets, currencyFormat, selectedTickets),
//                 loading: () => const Center(
//                     child: CircularProgressIndicator(color: Color(0xFF1E88E5))),
//                 error: (error, stack) => Center(
//                   child: Text(
//                     'ເກີດຂໍ້ຜິດພາດ: $error\nກະລຸນາກວດສອບການເຊື່ອມຕໍ່ Firestore ແລະສິດການເຂົ້າເຖິງ',
//                     style: const TextStyle(
//                       color: Colors.red,
//                       fontFamily: 'NotoSansLao',
//                     ),
//                     textAlign: TextAlign.center,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildFilterControls(BuildContext context, WidgetRef ref) {
//     final filterType = ref.watch(filterTypeProvider);
//     final startDate = ref.watch(startDateProvider);
//     final endDate = ref.watch(endDateProvider);
//     final dateFormat = DateFormat('dd/MM/yyyy', 'lo_LA');

//     return Card(
//       margin: const EdgeInsets.all(16.0),
//       elevation: 6,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: Padding(
//         padding: const EdgeInsets.all(20.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Text(
//               'ເລືອກຊ່ວງເວລາ',
//               style: TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//                 color: Color(0xFF1E88E5),
//                 fontFamily: 'NotoSansLao',
//               ),
//             ),
//             const SizedBox(height: 16.0),
//             DropdownButtonFormField<FilterType>(
//               value: filterType,
//               decoration: InputDecoration(
//                 filled: true,
//                 fillColor: Colors.grey[200],
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(12),
//                   borderSide: BorderSide.none,
//                 ),
//               ),
//               items: FilterType.values
//                   .map((type) => DropdownMenuItem(
//                         value: type,
//                         child: Text(
//                           {
//                             FilterType.day: 'ວັນ',
//                             FilterType.month: 'ເດືອນ',
//                             FilterType.year: 'ປີ',
//                             FilterType.custom: 'ກຳນົດເອງ',
//                           }[type]!,
//                           style: const TextStyle(fontFamily: 'NotoSansLao'),
//                         ),
//                       ))
//                   .toList(),
//               onChanged: (value) {
//                 if (value != null) {
//                   ref.read(filterTypeProvider.notifier).state = value;
//                   final now = DateTime.now();
//                   switch (value) {
//                     case FilterType.day:
//                       ref.read(startDateProvider.notifier).state =
//                           DateTime(now.year, now.month, now.day);
//                       ref.read(endDateProvider.notifier).state =
//                           DateTime(now.year, now.month, now.day);
//                       break;
//                     case FilterType.month:
//                       ref.read(startDateProvider.notifier).state =
//                           DateTime(now.year, now.month, 1);
//                       ref.read(endDateProvider.notifier).state =
//                           DateTime(now.year, now.month + 1, 0);
//                       break;
//                     case FilterType.year:
//                       ref.read(startDateProvider.notifier).state =
//                           DateTime(now.year, 1, 1);
//                       ref.read(endDateProvider.notifier).state =
//                           DateTime(now.year, 12, 31);
//                       break;
//                     case FilterType.custom:
//                       ref.read(startDateProvider.notifier).state =
//                           DateTime(now.year, now.month, 1);
//                       ref.read(endDateProvider.notifier).state = now;
//                       break;
//                   }
//                 }
//               },
//             ),
//             const SizedBox(height: 16.0),
//             if (filterType == FilterType.day)
//               _buildDateSelector(
//                   context,
//                   ref,
//                   'ວັນທີ: ${dateFormat.format(startDate)}',
//                   startDate, (pickedDate) {
//                 ref.read(startDateProvider.notifier).state = pickedDate;
//                 ref.read(endDateProvider.notifier).state = pickedDate;
//               }),
//             if (filterType == FilterType.month)
//               _buildDateSelector(
//                   context,
//                   ref,
//                   'ເດືອນ: ${DateFormat('MMMM yyyy', 'lo_LA').format(startDate)}',
//                   startDate, (pickedDate) {
//                 final firstDayOfMonth = DateTime(pickedDate.year, pickedDate.month, 1);
//                 ref.read(startDateProvider.notifier).state = firstDayOfMonth;
//                 final lastDayOfMonth = (pickedDate.month < 12)
//                     ? DateTime(pickedDate.year, pickedDate.month + 1, 0)
//                     : DateTime(pickedDate.year + 1, 1, 0);
//                 ref.read(endDateProvider.notifier).state = lastDayOfMonth;
//               }, mode: DatePickerMode.year),
//             if (filterType == FilterType.year)
//               _buildDateSelector(
//                   context, ref, 'ປີ: ${startDate.year}', startDate,
//                   (pickedDate) {
//                 final firstDayOfYear = DateTime(pickedDate.year, 1, 1);
//                 ref.read(startDateProvider.notifier).state = firstDayOfYear;
//                 final lastDayOfYear = DateTime(pickedDate.year, 12, 31);
//                 ref.read(endDateProvider.notifier).state = lastDayOfYear;
//               }, mode: DatePickerMode.year),
//             if (filterType == FilterType.custom)
//               Row(
//                 children: [
//                   Expanded(
//                     child: _buildDateSelector(
//                         context,
//                         ref,
//                         'ແຕ່: ${dateFormat.format(startDate)}',
//                         startDate, (pickedDate) {
//                       ref.read(startDateProvider.notifier).state = pickedDate;
//                     }),
//                   ),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: _buildDateSelector(
//                         context,
//                         ref,
//                         'ເຖິງ: ${dateFormat.format(endDate)}',
//                         endDate, (pickedDate) {
//                       ref.read(endDateProvider.notifier).state = pickedDate;
//                     }),
//                   ),
//                 ],
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildSearchBar(BuildContext context, WidgetRef ref) {
//     final TextEditingController _searchController = TextEditingController();

//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       elevation: 6,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Row(
//           children: [
//             Expanded(
//               child: TextField(
//                 controller: _searchController,
//                 decoration: InputDecoration(
//                   hintText: 'ຄົ້ນຫາຊື່ຜູ້ອອກຄິວ',
//                   hintStyle: const TextStyle(fontFamily: 'NotoSansLao'),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: BorderSide.none,
//                   ),
//                   filled: true,
//                   fillColor: Colors.grey[200],
//                 ),
//                 style: const TextStyle(fontFamily: 'NotoSansLao'),
//                 onSubmitted: (value) {
//                   ref.read(searchNameProvider.notifier).state = value;
//                 },
//               ),
//             ),
//             const SizedBox(width: 8.0),
//             ElevatedButton(
//               onPressed: () {
//                 ref.read(searchNameProvider.notifier).state = _searchController.text;
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: const Color(0xFF1E88E5),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//               ),
//               child: const Text(
//                 'ຄົ້ນຫາ',
//                 style: TextStyle(
//                   color: Colors.white,
//                   fontFamily: 'NotoSansLao',
//                 ),
//               ),
//             ),
//             if (ref.watch(searchNameProvider).isNotEmpty)
//               IconButton(
//                 icon: const Icon(Icons.clear, color: Color(0xFF1E88E5)),
//                 onPressed: () {
//                   _searchController.clear();
//                   ref.read(searchNameProvider.notifier).state = '';
//                 },
//               ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildDateSelector(
//     BuildContext context,
//     WidgetRef ref,
//     String label,
//     DateTime initialDate,
//     Function(DateTime) onDateSelected, {
//     DatePickerMode mode = DatePickerMode.day,
//   }) {
//     return GestureDetector(
//       onTap: () async {
//         final pickedDate = await showDatePicker(
//           context: context,
//           initialDate: initialDate,
//           firstDate: DateTime(2020),
//           lastDate: DateTime.now(),
//           initialDatePickerMode: mode,
//           builder: (context, child) => Theme(
//             data: ThemeData.light().copyWith(
//               colorScheme: const ColorScheme.light(
//                 primary: Color(0xFF1E88E5),
//                 onPrimary: Colors.white,
//               ),
//             ),
//             child: child!,
//           ),
//         );
//         if (pickedDate != null) onDateSelected(pickedDate);
//       },
//       child: Container(
//         padding: const EdgeInsets.all(10),
//         margin: const EdgeInsets.only(top: 8),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(10),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.grey.withOpacity(0.1),
//               spreadRadius: 2,
//               blurRadius: 5,
//             ),
//           ],
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Text(
//               label,
//               style: const TextStyle(
//                 fontSize: 14,
//                 color: Color(0xFF1E88E5),
//                 fontFamily: 'NotoSansLao',
//               ),
//             ),
//             const Icon(Icons.calendar_today, size: 15, color: Color(0xFF1E88E5)),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildSummaryCard(
//       BuildContext context, Map summary, NumberFormat currencyFormat, DateFormat dateFormat) {
//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       elevation: 6,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: Padding(
//         padding: const EdgeInsets.all(20.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Text(
//               'ສະຫຼຸບລາຍຮັບ',
//               style: TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//                 color: Color(0xFF1E88E5),
//                 fontFamily: 'NotoSansLao',
//               ),
//             ),
//             const SizedBox(height: 16),
//             _buildSummaryRow(
//                 'ລາຍຮັບທັງໝົດ:',
//                 '${currencyFormat.format(summary['totalIncome'])} ກີບ',
//                 Colors.green),
//             const SizedBox(height: 12),
//             _buildSummaryRow(
//               'ຈຳນວນປີ້:',
//               '${summary['ticketCount']} ໃບ',
//               Colors.blue,
//             ),
//             const SizedBox(height: 12),
//             _buildSummaryRow(
//               'ຈຳນວນປະເພດລົດ:',
//               '${summary['totalCarTypeCount']} ປະເພດ',
//               Colors.blue,
//             ),
//             // if (summary['maxDay'] != null) ...[
//             //   const SizedBox(height: 12),
//             //   _buildSummaryRow(
//             //     'ວັນທີ່ມີລາຍຮັບສູງສຸດ:',
//             //     '${dateFormat.format(summary['maxDay'])}\n${currencyFormat.format(summary['maxIncome'])} ກີບ',
//             //     Colors.green,
//             //   ),
//             // ],
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildSummaryRow(String label, String value, Color valueColor) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(
//           label,
//           style: const TextStyle(fontSize: 16, fontFamily: 'NotoSansLao'),
//         ),
//         Text(
//           value,
//           style: TextStyle(
//             fontWeight: FontWeight.bold,
//             color: valueColor,
//             fontSize: 16,
//             fontFamily: 'NotoSansLao',
//           ),
//           textAlign: TextAlign.right,
//         ),
//       ],
//     );
//   }

//   Widget _buildCarTypeStats(
//       BuildContext context, Map summary, NumberFormat currencyFormat) {
//     final carTypeStats = summary['carTypeStats'] as Map<String, Map<String, dynamic>>;
//     if (carTypeStats.isEmpty) return const SizedBox.shrink();

//     return Card(
//       margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
//       elevation: 6,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: Padding(
//         padding: const EdgeInsets.all(20.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const Text(
//               'ສະຖິຕິຕາມປະເພດລົດ',
//               style: TextStyle(
//                 fontSize: 20,
//                 fontWeight: FontWeight.bold,
//                 color: Color(0xFF1E88E5),
//                 fontFamily: 'NotoSansLao',
//               ),
//             ),
//             const SizedBox(height: 16),
//             ...carTypeStats.entries.map((entry) => Padding(
//                   padding: const EdgeInsets.only(bottom: 8.0),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Expanded(
//                         child: Text(
//                           entry.key,
//                           style: const TextStyle(fontSize: 16, fontFamily: 'NotoSansLao'),
//                         ),
//                       ),
//                       Row(
//                         children: [
//                           Text(
//                             '${entry.value['count']} ໃບ',
//                             style: const TextStyle(
//                               fontSize: 16,
//                               color: Colors.blue,
//                               fontWeight: FontWeight.bold,
//                               fontFamily: 'NotoSansLao',
//                             ),
//                           ),
//                           const SizedBox(width: 16),
//                           Text(
//                             '${currencyFormat.format(entry.value['totalPrice'])} ກີບ',
//                             style: const TextStyle(
//                               fontSize: 16,
//                               fontWeight: FontWeight.bold,
//                               color: Colors.green,
//                               fontFamily: 'NotoSansLao',
//                             ),
//                           ),
//                         ],
//                       ),
//                     ],
//                   ),
//                 )),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildDataTable(
//       BuildContext context,
//       WidgetRef ref,
//       List<TicketWithQueueName> tickets,
//       NumberFormat currencyFormat,
//       List<String> selectedTickets) {
//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       child: DataTable(
//         columns: const [
//           DataColumn(
//               label: Text('ເລືອກ', style: TextStyle(fontFamily: 'NotoSansLao'))),
//           DataColumn(
//               label: Text('ລຳດັບ', style: TextStyle(fontFamily: 'NotoSansLao'))),
//           DataColumn(
//               label: Text('ປະເພດລົດ', style: TextStyle(fontFamily: 'NotoSansLao'))),
//           DataColumn(
//               label: Text('ວັນທີອອກປີ້', style: TextStyle(fontFamily: 'NotoSansLao'))),
//           DataColumn(
//               label: Text('ຜູ້ອອກປີ້', style: TextStyle(fontFamily: 'NotoSansLao'))),
//           DataColumn(
//               label: Text('ປ້າຍທະບຽນ', style: TextStyle(fontFamily: 'NotoSansLao'))),
//           DataColumn(
//               label: Text('ຊື່ຜູ້ອອກຄິວ', style: TextStyle(fontFamily: 'NotoSansLao'))),
//           DataColumn(
//               label: Text('ລາຄາ (ກີບ)', style: TextStyle(fontFamily: 'NotoSansLao'))),
//         ],
//         rows: tickets.asMap().entries.map((entry) {
//           final index = entry.key;
//           final ticket = entry.value;
//           final ticketData = ticket.ticketData;
//           final ticketId = ticket.id;
//           final carType = ticketData['carType']?.toString() ?? 'N/A';
//           final employeeName = ticket.employeeName;
//           final licensePlate = ticket.licensePlate;
//           final name = ticket.name;
//           final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0.0;
//           final ticketDate = _formatDate(ticketData['date'] ?? ticketData['createdAt']);

//           return DataRow(
//             selected: selectedTickets.contains(ticketId),
//             onSelectChanged: (selected) {
//               final currentSelection = ref.read(selectedTicketsProvider.notifier);
//               if (selected == true) {
//                 currentSelection.state = [...selectedTickets, ticketId];
//               } else {
//                 currentSelection.state = selectedTickets.where((id) => id != ticketId).toList();
//               }
//             },
//             cells: [
//               DataCell(Checkbox(
//                 value: selectedTickets.contains(ticketId),
//                 onChanged: (value) {
//                   final currentSelection = ref.read(selectedTicketsProvider.notifier);
//                   if (value == true) {
//                     currentSelection.state = [...selectedTickets, ticketId];
//                   } else {
//                     currentSelection.state = selectedTickets.where((id) => id != ticketId).toList();
//                   }
//                 },
//               )),
//               DataCell(Text('${index + 1}', style: const TextStyle(fontFamily: 'NotoSans'))),
//               DataCell(Text(carType, style: const TextStyle(fontFamily: 'NotoSansLao'))),
//               DataCell(Text(ticketDate, style: const TextStyle(fontFamily: 'NotoSansLao'))),
//               DataCell(Text(employeeName, style: const TextStyle(fontFamily: 'NotoSans'))),
//               DataCell(Text(licensePlate, style: const TextStyle(fontFamily: 'NotoSansLao'))),
//               DataCell(Text(name, style: const TextStyle(fontFamily: 'NotoSansLao'))),
//               DataCell(Text('${currencyFormat.format(price)} ກີບ',
//                   style: const TextStyle(fontFamily: 'NotoSans'))),
//             ],
//           );
//         }).toList(),
//       ),
//     );
//   }

//   String _formatDate(dynamic dateData) {
//     try {
//       if (dateData == null) return 'N/A';
//       DateTime date;
//       if (dateData is Timestamp) {
//         date = dateData.toDate();
//       } else if (dateData is String) {
//         date = DateFormat('dd.MM.yyyy HH:mm').parse(dateData);
//       } else {
//         return 'N/A';
//       }
//       return DateFormat('dd/MM/yyyy HH:mm', 'lo_LA').format(date);
//     } catch (e) {
//       return 'N/A';
//     }
//   }

//   void _showPrintOptions(
//       BuildContext context,
//       WidgetRef ref,
//       AsyncValue<List<TicketWithQueueName>> ticketsAsync,
//       Map<String, dynamic> summary,
//       String periodTitle) {
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         title: const Text(
//           'ເລືອກປະເພດການພິມ',
//           style: TextStyle(fontFamily: 'NotoSansLao'),
//         ),
//         content: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             ListTile(
//               title: const Text(
//                 'ພິມລາຍງານທັງໝົດ',
//                 style: TextStyle(fontFamily: 'NotoSansLao'),
//               ),
//               onTap: () {
//                 Navigator.pop(context);
//                 ticketsAsync.maybeWhen(
//                   data: (tickets) =>
//                       _printReport(context, tickets, summary, periodTitle, false),
//                   orElse: () => ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                         content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ',
//                             style: TextStyle(fontFamily: 'NotoSansLao'))),
//                   ),
//                 );
//               },
//             ),
//             ListTile(
//               title: const Text(
//                 'ພິມສະຖິຕິຕາມປະເພດລົດ',
//                 style: TextStyle(fontFamily: 'NotoSansLao'),
//               ),
//               onTap: () {
//                 Navigator.pop(context);
//                 ticketsAsync.maybeWhen(
//                   data: (tickets) =>
//                       _printReport(context, tickets, summary, periodTitle, true),
//                   orElse: () => ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                         content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ',
//                             style: TextStyle(fontFamily: 'NotoSansLao'))),
//                   ),
//                 );
//               },
//             ),
//             ListTile(
//               title: const Text(
//                 'ພິມລາຍການທີ່ເລືອກ',
//                 style: TextStyle(fontFamily: 'NotoSansLao'),
//               ),
//               onTap: () {
//                 Navigator.pop(context);
//                 ticketsAsync.maybeWhen(
//                   data: (tickets) {
//                     final selectedIds = ref.read(selectedTicketsProvider);
//                     final selectedTickets = tickets
//                         .where((ticket) => selectedIds.contains(ticket.id))
//                         .toList();
//                     if (selectedTickets.isEmpty) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         const SnackBar(
//                             content: Text('ກະລຸນາເລືອກລາຍການທີ່ຕ້ອງການພິມ',
//                                 style: TextStyle(fontFamily: 'NotoSansLao'))),
//                       );
//                     } else {
//                       _printSelectedReport(context, selectedTickets, periodTitle);
//                     }
//                   },
//                   orElse: () => ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                         content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ',
//                             style: TextStyle(fontFamily: 'NotoSansLao'))),
//                   ),
//                 );
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Future<void> _printReport(
//   BuildContext context,
//   List<TicketWithQueueName> tickets,
//   Map<String, dynamic> summary,
//   String periodTitle,
//   bool carTypeOnly,
// ) async {
//   final pdf = pw.Document();

//   // Load fonts with error handling
//   final fontDataNotoSans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
//   final notoSansFont = pw.Font.ttf(fontDataNotoSans);

//   pw.Font phetsarathFont;
//   try {
//     final fontDataPhetsarath = await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
//     phetsarathFont = pw.Font.ttf(fontDataPhetsarath);
//   } catch (e) {
//     print('Failed to load Phetsarath font: $e');
//     phetsarathFont = notoSansFont; // Fallback to NotoSans
//   }

//   pw.MemoryImage? logo;
//   try {
//     final logoImage = await rootBundle.load('images/logoreport.jpg');
//     logo = pw.MemoryImage(logoImage.buffer.asUint8List());
//   } catch (e) {
//     print('Failed to load logo: $e');
//   }

//   final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'lo_LA');
//   final currencyFormat = NumberFormat('#,###', 'lo_LA');

//   pdf.addPage(
//     pw.MultiPage(
//       pageFormat: PdfPageFormat.a4,
//       margin: const pw.EdgeInsets.all(40),
//       header: (context) => pw.Column(
//         children: [
//           if (logo != null) pw.Center(child: pw.Image(logo, width: 150)),
//           pw.SizedBox(height: 10),
//           pw.Center(
//             child: pw.Text(
//               'ສາມາຄົມເຮືອບັກຫຼວງພະບາງ-ຊຽງແມນ',
//               style: pw.TextStyle(
//                 fontSize: 24,
//                 fontWeight: pw.FontWeight.bold,
//                 font: phetsarathFont, // Use Phetsarath for Lao text
//               ),
//             ),
//           ),
//           pw.SizedBox(height: 5),
//           pw.Center(
//             child: pw.Text(
//               carTypeOnly ? 'ສະຖິຕິຕາມປະເພດລົດ' : 'ລາຍງານລາຍຮັບການອອກປີ້',
//               style: pw.TextStyle(
//                 fontSize: 20,
//                 fontWeight: pw.FontWeight.bold,
//                 font: phetsarathFont, // Use Phetsarath for Lao text
//               ),
//             ),
//           ),
//           pw.SizedBox(height: 10),
//           pw.Center(
//             child: pw.Text(
//               periodTitle,
//               style: pw.TextStyle(
//                 fontSize: 16,
//                 fontWeight: pw.FontWeight.bold,
//                 font: phetsarathFont, // Use Phetsarath for Lao text
//               ),
//             ),
//           ),
//           pw.SizedBox(height: 5),
//           pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.end,
//             children: [
//               pw.Text(
//                 'ວັນທີພິມ: ${dateFormat.format(DateTime.now())}',
//                 style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//               ),
//             ],
//           ),
//           pw.SizedBox(height: 20),
//         ],
//       ),
//       footer: (context) => pw.Container(
//         alignment: pw.Alignment.centerRight,
//         margin: const pw.EdgeInsets.only(top: 10),
//         child: pw.Text(
//           'ໜ້າ ${context.pageNumber}/${context.pagesCount}',
//           style: pw.TextStyle(font: phetsarathFont, fontSize: 10),
//         ),
//       ),
//       build: (pw.Context context) => [
//         pw.Container(
//           padding: const pw.EdgeInsets.all(10),
//           decoration: pw.BoxDecoration(
//             border: pw.Border.all(),
//             borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
//           ),
//           child: pw.Column(
//             crossAxisAlignment: pw.CrossAxisAlignment.start,
//             children: [
//               pw.Text(
//                 'ສະຫຼຸບລາຍຮັບ',
//                 style: pw.TextStyle(
//                   fontSize: 16,
//                   fontWeight: pw.FontWeight.bold,
//                   font: phetsarathFont, // Use Phetsarath for Lao text
//                 ),
//               ),
//               pw.SizedBox(height: 10),
//               pw.Row(
//                 mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                 children: [
//                   pw.Text(
//                     'ລາຍຮັບທັງໝົດ:',
//                     style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//                   ),
//                   pw.Text(
//                     '${currencyFormat.format(summary['totalIncome'])} ກີບ',
//                     style: pw.TextStyle(
//                       fontWeight: pw.FontWeight.bold,
//                       fontSize: 12,
//                       font: phetsarathFont, // Use NotoSans for numbers
//                     ),
//                   ),
//                 ],
//               ),
//               pw.Row(
//                 mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                 children: [
//                   pw.Text(
//                     'ປີ້ທັງໝົດ:',
//                     style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//                   ),
//                   pw.Text(
//                     '${summary['ticketCount']} ໃບ',
//                     style: pw.TextStyle(
//                       fontWeight: pw.FontWeight.bold,
//                       fontSize: 12,
//                       font: phetsarathFont, // Use NotoSans for numbers
//                     ),
//                   ),
//                 ],
//               ),
//               pw.Row(
//                 mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                 children: [
//                   pw.Text(
//                     'ຈຳນວນປະເພດລົດ:',
//                     style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//                   ),
//                   pw.Text(
//                     '${summary['totalCarTypeCount']} ປະເພດ',
//                     style: pw.TextStyle(
//                       fontWeight: pw.FontWeight.bold,
//                       fontSize: 12,
//                       font: phetsarathFont, // Use NotoSans for numbers
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//         pw.SizedBox(height: 20),
//         if (carTypeOnly) ...[
//           pw.Table(
//             border: pw.TableBorder.all(),
//             columnWidths: {
//               0: const pw.FlexColumnWidth(3),
//               1: const pw.FlexColumnWidth(2),
//               2: const pw.FlexColumnWidth(2),
//             },
//             children: [
//               pw.TableRow(
//                 decoration: const pw.BoxDecoration(color: PdfColors.grey300),
//                 children: [
//                   _buildTableCell('ປະເພດລົດ', phetsarathFont, isHeader: true),
//                   _buildTableCell('ຈຳນວນ (ໃບ)', phetsarathFont, isHeader: true, align: pw.TextAlign.right),
//                   _buildTableCell('ລາຍຮັບ (ກີບ)', phetsarathFont, isHeader: true, align: pw.TextAlign.right),
//                 ],
//               ),
//               ...(summary['carTypeStats'] as Map<String, Map<String, dynamic>>)
//                   .entries
//                   .map((entry) => pw.TableRow(
//                         children: [
//                           _buildTableCellWithDynamicFont(
//                             entry.key,
//                             phetsarathFont,
//                             notoSansFont,
//                           ),
//                           _buildTableCellWithDynamicFont(
//                             '${entry.value['count']}',
//                             phetsarathFont,
//                             notoSansFont,
//                             align: pw.TextAlign.right,
//                           ),
//                           _buildTableCellWithDynamicFont(
//                             currencyFormat.format(entry.value['totalPrice']),
//                             phetsarathFont,
//                             notoSansFont,
//                             align: pw.TextAlign.right,
//                           ),
//                         ],
//                       ))
//                   .toList(),
//             ],
//           ),
//         ] else ...[
//           pw.Table(
//             border: pw.TableBorder.all(),
//             columnWidths: {
//               0: const pw.FixedColumnWidth(40),
//               1: const pw.FlexColumnWidth(2),
//               2: const pw.FlexColumnWidth(2),
//               3: const pw.FlexColumnWidth(2),
//               4: const pw.FlexColumnWidth(2),
//               5: const pw.FlexColumnWidth(2),
//               6: const pw.FlexColumnWidth(2),
//               7: const pw.FlexColumnWidth(2),
//             },
//             children: [
//               pw.TableRow(
//                 decoration: const pw.BoxDecoration(color: PdfColors.grey300),
//                 children: [
//                   _buildTableCell('ລຳດັບ', phetsarathFont, isHeader: true),
//                   _buildTableCell('ປະເພດລົດ', phetsarathFont, isHeader: true),
//                   _buildTableCell('ວັນທີອອກປີ້', phetsarathFont, isHeader: true),
//                   _buildTableCell('ຜູ້ອອກປີ້', phetsarathFont, isHeader: true),
//                   _buildTableCell('ປ້າຍທະບຽນ', phetsarathFont, isHeader: true),
//                   _buildTableCell('ຊື່ຜູ້ອອກຄິວ', phetsarathFont, isHeader: true),
//                   _buildTableCell('ລາຄາ (ກີບ)', phetsarathFont, isHeader: true, align: pw.TextAlign.right),
//                 ],
//               ),
//               ...tickets.asMap().entries.map((entry) {
//                 final i = entry.key;
//                 final ticket = entry.value;
//                 final ticketData = ticket.ticketData;
//                 final carType = ticketData['carType']?.toString() ?? 'N/A';
//                 final ticketDate = _formatDate(ticketData['date'] ?? ticketData['createdAt']);
//                 final employeeName = ticket.employeeName;
//                 final licensePlate = ticket.licensePlate;
//                 final name = ticket.name;
//                 final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0.0;

//                 return pw.TableRow(
//                   children: [
//                     _buildTableCellWithDynamicFont(
//                       '${i + 1}',
//                       phetsarathFont,
//                       notoSansFont,
//                     ),
//                     _buildTableCellWithDynamicFont(
//                       carType,
//                       phetsarathFont,
//                       notoSansFont,
//                     ),
//                     _buildTableCellWithDynamicFont(
//                       ticketDate,
//                       phetsarathFont,
//                       notoSansFont,
//                     ),
//                     _buildTableCellWithDynamicFont(
//                       employeeName,
//                       phetsarathFont,
//                       notoSansFont,
//                     ),
//                     _buildTableCellWithDynamicFont(
//                       licensePlate,
//                       phetsarathFont,
//                       notoSansFont,
//                     ),
//                     _buildTableCellWithDynamicFont(
//                       name,
//                       phetsarathFont,
//                       notoSansFont,
//                     ),
//                     _buildTableCellWithDynamicFont(
//                       currencyFormat.format(price),
//                       phetsarathFont,
//                       notoSansFont,
//                       align: pw.TextAlign.right,
//                     ),
//                   ],
//                 );
//               }),
//             ],
//           ),
//           pw.SizedBox(height: 20),
//           pw.Align(
//             alignment: pw.Alignment.centerRight,
//             child: pw.Text(
//               'ຈຳນວນປີ້ທັງໝົດ: ${tickets.length} ໃບ, ລາຍຮັບທັງໝົດ: ${currencyFormat.format(summary['totalIncome'])} ກີບ',
//               style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//             ),
//           ),
//         ],
//       ],
//     ),
//   );

//   await Printing.layoutPdf(
//     onLayout: (PdfPageFormat format) async => pdf.save(),
//     name: 'ticket_report_${carTypeOnly ? 'car_type_' : ''}${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
//   );
// }

// Future<void> _printSelectedReport(
//   BuildContext context,
//   List<TicketWithQueueName> selectedTickets,
//   String periodTitle,
// ) async {
//   final pdf = pw.Document();

//   // Load fonts with error handling
//   final fontDataNotoSans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
//   final notoSansFont = pw.Font.ttf(fontDataNotoSans);

//   pw.Font phetsarathFont;
//   try {
//     final fontDataPhetsarath = await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
//     phetsarathFont = pw.Font.ttf(fontDataPhetsarath);
//   } catch (e) {
//     print('Failed to load Phetsarath font: $e');
//     phetsarathFont = notoSansFont; // Fallback to NotoSans
//   }

//   pw.MemoryImage? logo;
//   try {
//     final logoImage = await rootBundle.load('images/logoreport.jpg');
//     logo = pw.MemoryImage(logoImage.buffer.asUint8List());
//   } catch (e) {
//     print('Failed to load logo: $e');
//   }

//   final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'lo_LA');
//   final currencyFormat = NumberFormat('#,###', 'lo_LA');

//   double totalIncome = selectedTickets.fold(
//       0.0,
//       (sum, ticket) =>
//           sum + (double.tryParse((ticket.ticketData)['price']?.toString() ?? '0') ?? 0.0));

//   pdf.addPage(
//     pw.MultiPage(
//       pageFormat: PdfPageFormat.a4,
//       margin: const pw.EdgeInsets.all(40),
//       header: (context) => pw.Column(
//         children: [
//           if (logo != null) pw.Center(child: pw.Image(logo, width: 150)),
//           pw.SizedBox(height: 10),
//           pw.Center(
//             child: pw.Text(
//               'ສາມາຄົມເຮືອບັກຫຼວງພະບາງ-ຊຽງແມນ',
//               style: pw.TextStyle(
//                 fontSize: 24,
//                 fontWeight: pw.FontWeight.bold,
//                 font: phetsarathFont, // Use Phetsarath for Lao text
//               ),
//             ),
//           ),
//           pw.SizedBox(height: 5),
//           pw.Center(
//             child: pw.Text(
//               'ລາຍງານລາຍຮັບການອອກປີ້ (ທີ່ເລືອກ)',
//               style: pw.TextStyle(
//                 fontSize: 20,
//                 fontWeight: pw.FontWeight.bold,
//                 font: phetsarathFont, // Use Phetsarath for Lao text
//               ),
//             ),
//           ),
//           pw.SizedBox(height: 10),
//           pw.Center(
//             child: pw.Text(
//               periodTitle,
//               style: pw.TextStyle(
//                 fontSize: 16,
//                 fontWeight: pw.FontWeight.bold,
//                 font: phetsarathFont, // Use Phetsarath for Lao text
//               ),
//             ),
//           ),
//           pw.SizedBox(height: 5),
//           pw.Row(
//             mainAxisAlignment: pw.MainAxisAlignment.end,
//             children: [
//               pw.Text(
//                 'ວັນທີພິມ: ${dateFormat.format(DateTime.now())}',
//                 style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//               ),
//             ],
//           ),
//           pw.SizedBox(height: 20),
//         ],
//       ),
//       footer: (context) => pw.Container(
//         alignment: pw.Alignment.centerRight,
//         margin: const pw.EdgeInsets.only(top: 10),
//         child: pw.Text(
//           'ໜ້າ ${context.pageNumber}/${context.pagesCount}',
//           style: pw.TextStyle(font: phetsarathFont, fontSize: 10),
//         ),
//       ),
//       build: (pw.Context context) => [
//         pw.Container(
//           padding: const pw.EdgeInsets.all(10),
//           decoration: pw.BoxDecoration(
//             border: pw.Border.all(),
//             borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
//           ),
//           child: pw.Column(
//             crossAxisAlignment: pw.CrossAxisAlignment.start,
//             children: [
//               pw.Text(
//                 'ສະຫຼຸບລາຍຮັບ (ທີ່ເລືອກ)',
//                 style: pw.TextStyle(
//                   fontSize: 16,
//                   fontWeight: pw.FontWeight.bold,
//                   font: phetsarathFont, // Use Phetsarath for Lao text
//                 ),
//               ),
//               pw.SizedBox(height: 10),
//               pw.Row(
//                 mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                 children: [
//                   pw.Text(
//                     'ລາຍຮັບທັງໝົດ:',
//                     style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//                   ),
//                   pw.Text(
//                     '${currencyFormat.format(totalIncome)} ກີບ',
//                     style: pw.TextStyle(
//                       fontWeight: pw.FontWeight.bold,
//                       fontSize: 12,
//                       font: phetsarathFont, // Use NotoSans for numbers
//                     ),
//                   ),
//                 ],
//               ),
//               pw.Row(
//                 mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
//                 children: [
//                   pw.Text(
//                     'ປີ້ທັງໝົດ:',
//                     style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//                   ),
//                   pw.Text(
//                     '${selectedTickets.length} ໃບ',
//                     style: pw.TextStyle(
//                       fontWeight: pw.FontWeight.bold,
//                       fontSize: 12,
//                       font: phetsarathFont, // Use NotoSans for numbers
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//         pw.SizedBox(height: 20),
//         pw.Table(
//           border: pw.TableBorder.all(),
//           columnWidths: {
//             0: const pw.FixedColumnWidth(40),
//             1: const pw.FlexColumnWidth(2),
//             2: const pw.FlexColumnWidth(2),
//             3: const pw.FlexColumnWidth(2),
//             4: const pw.FlexColumnWidth(2),
//             5: const pw.FlexColumnWidth(2),
//             6: const pw.FlexColumnWidth(2),
//             7: const pw.FlexColumnWidth(2),
//           },
//           children: [
//             pw.TableRow(
//               decoration: const pw.BoxDecoration(color: PdfColors.grey300),
//               children: [
//                 _buildTableCell('ລຳດັບ', phetsarathFont, isHeader: true),
//                 _buildTableCell('ປະເພດລົດ', phetsarathFont, isHeader: true),
//                 _buildTableCell('ວັນທີອອກປີ້', phetsarathFont, isHeader: true),
//                 _buildTableCell('ຜູ້ອອກປີ້', phetsarathFont, isHeader: true),
//                 _buildTableCell('ປ້າຍທະບຽນ', phetsarathFont, isHeader: true),
//                 _buildTableCell('ຊື່ຜູ້ອອກຄິວ', phetsarathFont, isHeader: true),
//                 _buildTableCell('ລາຄາ (ກີບ)', phetsarathFont, isHeader: true, align: pw.TextAlign.right),
//               ],
//             ),
//             ...selectedTickets.asMap().entries.map((entry) {
//               final i = entry.key;
//               final ticket = selectedTickets[entry.key];
//               final ticketData = ticket.ticketData;
//               final carType = ticketData['carType']?.toString() ?? 'N/A';
//               final ticketDate = _formatDate(ticketData['date'] ?? ticketData['createdAt']);
//               final employeeName = ticket.employeeName;
//               final licensePlate = ticket.licensePlate;
//               final name = ticket.name;
//               final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0.0;

//               return pw.TableRow(
//                 children: [
//                   _buildTableCellWithDynamicFont(
//                     '${i + 1}',
//                     phetsarathFont,
//                     notoSansFont,
//                   ),
//                   _buildTableCellWithDynamicFont(
//                     carType,
//                     phetsarathFont,
//                     notoSansFont,
//                   ),
//                   _buildTableCellWithDynamicFont(
//                     ticketDate,
//                     phetsarathFont,
//                     notoSansFont,
//                   ),
//                   _buildTableCellWithDynamicFont(
//                     employeeName,
//                     phetsarathFont,
//                     notoSansFont,
//                   ),
//                   _buildTableCellWithDynamicFont(
//                     licensePlate,
//                     phetsarathFont,
//                     notoSansFont,
//                   ),
//                   _buildTableCellWithDynamicFont(
//                     name,
//                     phetsarathFont,
//                     notoSansFont,
//                   ),
//                   _buildTableCellWithDynamicFont(
//                     currencyFormat.format(price),
//                     phetsarathFont,
//                     notoSansFont,
//                     align: pw.TextAlign.right,
//                   ),
//                 ],
//               );
//             }),
//           ],
//         ),
//         pw.SizedBox(height: 20),
//         pw.Align(
//           alignment: pw.Alignment.centerRight,
//           child: pw.Text(
//             'ຈຳນວນປີ້ທັງໝົດ: ${selectedTickets.length} ໃບ, ລາຍຮັບທັງໝົດ: ${currencyFormat.format(totalIncome)} ກີບ',
//             style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
//           ),
//         ),
//       ],
//     ),
//   );

//   await Printing.layoutPdf(
//     onLayout: (PdfPageFormat format) async => pdf.save(),
//     name: 'selected_ticket_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
//   );
// }
//   pw.Widget _buildTableCell(String text, pw.Font font,
//       {bool isHeader = false, pw.TextAlign align = pw.TextAlign.left}) {
//     return pw.Padding(
//       padding: const pw.EdgeInsets.all(8),
//       child: pw.Text(
//         text,
//         style: pw.TextStyle(
//           font: font,
//           fontSize: 12,
//           fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
//         ),
//         textAlign: align,
//       ),
//     );
//   }

//   pw.Widget _buildTableCellWithDynamicFont(
//       String text, pw.Font notoSansLaoFont, pw.Font notoSansFont,
//       {bool isHeader = false, pw.TextAlign align = pw.TextAlign.left}) {
//     final laoRegExp = RegExp(r'[\u0E80-\u0EFF]');
//     final font = laoRegExp.hasMatch(text) ? notoSansLaoFont : notoSansFont;

// ignore_for_file: unused_local_variable

//     return pw.Padding(
//       padding: const pw.EdgeInsets.all(8),
//       child: pw.Text(
//         text,
//         style: pw.TextStyle(
//           font: font,
//           fontSize: 12,
//           fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
//         ),
//         textAlign: align,
//       ),
//     );
//   }
// }
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:month_picker_dialog/month_picker_dialog.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:async';

// Filter Type Enum
enum FilterType { day, month, year, custom }

// Filter providers (default to today)
final filterTypeProvider = StateProvider((ref) => FilterType.day);
final startDateProvider = StateProvider((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});
final endDateProvider = StateProvider((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});
final searchNameProvider = StateProvider<String>((ref) => '');
final selectedTicketsProvider = StateProvider<List<String>>((ref) => []);
final selectedLicensePlateProvider = StateProvider<String?>((ref) => null);
final selectedCarTypeProvider = StateProvider<String?>((ref) => null);

// Provider to fetch unique license plates
final uniqueLicensePlatesProvider = FutureProvider<List<String>>((ref) async {
  try {
    QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('tb_ticket').get();
    List<String> licensePlates = snapshot.docs
        .map((doc) => (doc.data() as Map<String, dynamic>)['licensePlate']?.toString() ?? 'ຫຼາກຫຼາຍ')
        .toSet()
        .toList();
    licensePlates.sort();
    return licensePlates;
  } catch (e) {
    print('Error fetching license plates: $e');
    return [];
  }
});

// Provider to fetch unique car types
final uniqueCarTypesProvider = FutureProvider<List<String>>((ref) async {
  try {
    QuerySnapshot snapshot = await FirebaseFirestore.instance.collection('tb_ticket').get();
    List<String> carTypes = snapshot.docs
        .map((doc) => (doc.data() as Map<String, dynamic>)['carType']?.toString() ?? 'Unknown')
        .toSet()
        .toList();
    carTypes.sort();
    return carTypes;
  } catch (e) {
    print('Error fetching car types: $e');
    return [];
  }
});

// Class to hold ticket data
class TicketWithQueueName {
  final QueryDocumentSnapshot ticketDoc;
  final String name;
  final String employeeName;
  final String licensePlate;

  TicketWithQueueName({
    required this.ticketDoc,
    required this.name,
    required this.employeeName,
    required this.licensePlate,
  });

  Map<String, dynamic> get ticketData => ticketDoc.data() as Map<String, dynamic>;
  String get id => ticketDoc.id;
}

// Filtered tickets provider
final filteredTicketsProvider = StreamProvider<List<TicketWithQueueName>>((ref) {
  final filterType = ref.watch(filterTypeProvider);
  final startDate = ref.watch(startDateProvider);
  final endDate = ref.watch(endDateProvider);
  final searchName = ref.watch(searchNameProvider).toLowerCase();
  final selectedLicensePlate = ref.watch(selectedLicensePlateProvider);
  final selectedCarType = ref.watch(selectedCarTypeProvider);

  Query query = FirebaseFirestore.instance.collection('tb_ticket');

  return query.snapshots().asyncMap((snapshot) async {
    List<QueryDocumentSnapshot> tickets = snapshot.docs;

    List<QueryDocumentSnapshot> filteredTickets = tickets.where((ticket) {
      final ticketData = ticket.data() as Map<String, dynamic>? ?? {};
      DateTime ticketDate;

      if (ticketData.containsKey('date') && ticketData['date'] is String) {
        try {
          ticketDate = DateFormat('dd.MM.yyyy HH:mm').parse(ticketData['date']);
        } catch (e) {
          return false;
        }
      } else if (ticketData.containsKey('createdAt') && ticketData['createdAt'] is Timestamp) {
        ticketDate = (ticketData['createdAt'] as Timestamp).toDate();
      } else {
        return false;
      }

      final licensePlate = ticketData['licensePlate']?.toString() ?? 'ຫຼາກຫຼາຍ';
      if (selectedLicensePlate != null && licensePlate != selectedLicensePlate) {
        return false;
      }

      final carType = ticketData['carType']?.toString() ?? 'Unknown';
      if (selectedCarType != null && carType != selectedCarType) {
        return false;
      }

      switch (filterType) {
        case FilterType.day:
          final today = DateTime(startDate.year, startDate.month, startDate.day);
          final tomorrow = today.add(const Duration(days: 1));
          return ticketDate.isAfter(today) && ticketDate.isBefore(tomorrow);
        case FilterType.month:
          final firstDayOfMonth = DateTime(startDate.year, startDate.month, 1);
          final lastDayOfMonth = (startDate.month < 12)
              ? DateTime(startDate.year, startDate.month + 1, 1)
              : DateTime(startDate.year + 1, 1, 1);
          return ticketDate.isAfter(firstDayOfMonth) && ticketDate.isBefore(lastDayOfMonth);
        case FilterType.year:
          final firstDayOfYear = DateTime(startDate.year, 1, 1);
          final lastDayOfYear = DateTime(startDate.year + 1, 1, 1);
          return ticketDate.isAfter(firstDayOfYear) && ticketDate.isBefore(lastDayOfYear);
        case FilterType.custom:
          final adjustedEndDate = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
          return ticketDate.isAfter(startDate) &&
              (ticketDate.isBefore(adjustedEndDate) || ticketDate.isAtSameMomentAs(adjustedEndDate));
      }
    }).toList();

    if ((selectedLicensePlate != null || selectedCarType != null) && filteredTickets.isEmpty) {
      return <TicketWithQueueName>[];
    }

    List<TicketWithQueueName> ticketsWithQueueNames = [];
    for (var ticket in filteredTickets) {
      final ticketData = ticket.data() as Map<String, dynamic>? ?? {};
      String employeeName = ticketData['employeeName']?.toString() ?? 'N/A';
      String licensePlate = ticketData['licensePlate']?.toString() ?? 'ຫຼາກຫຼາຍ';
      String name = 'N/A';

      if (licensePlate != 'ຫຼາກຫຼາຍ') {
        try {
          QuerySnapshot queueSnapshot = await FirebaseFirestore.instance
              .collection('tb_queue')
              .where('licenseplate', isEqualTo: licensePlate)
              .limit(1)
              .get();

          if (queueSnapshot.docs.isNotEmpty) {
            final queueData = queueSnapshot.docs.first.data() as Map<String, dynamic>;
            name = queueData['name']?.toString() ?? 'N/A';
          }
        } catch (e) {
          name = 'N/A';
        }
      }

      if (searchName.isNotEmpty &&
          !name.toLowerCase().contains(searchName) &&
          !licensePlate.toLowerCase().contains(searchName)) {
        continue;
      }

      ticketsWithQueueNames.add(TicketWithQueueName(
        ticketDoc: ticket,
        name: name,
        employeeName: employeeName,
        licensePlate: licensePlate,
      ));
    }

    ticketsWithQueueNames.sort((a, b) {
      final ticketDataA = a.ticketData;
      final ticketDataB = b.ticketData;
      DateTime dateA = ticketDataA.containsKey('date') && ticketDataA['date'] is String
          ? DateFormat('dd.MM.yyyy HH:mm').parse(ticketDataA['date'])
          : (ticketDataA['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      DateTime dateB = ticketDataB.containsKey('date') && ticketDataB['date'] is String
          ? DateFormat('dd.MM.yyyy HH:mm').parse(ticketDataB['date'])
          : (ticketDataB['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
      return dateB.compareTo(dateA);
    });

    return ticketsWithQueueNames;
  }).handleError((error) {
    return <TicketWithQueueName>[];
  });
});

// Summary data provider
final summaryDataProvider = Provider((ref) {
  final ticketsAsync = ref.watch(filteredTicketsProvider);

  return ticketsAsync.maybeWhen(
    data: (tickets) {
      double totalIncome = 0;
      Map<String, Map<String, dynamic>> carTypeStats = {};
      Map<DateTime, double> dailyIncome = {};

      for (var ticket in tickets) {
        final ticketData = ticket.ticketData;
        final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0;
        final carType = ticketData['carType']?.toString() ?? 'Unknown';
        totalIncome += price;

        carTypeStats.putIfAbsent(carType, () => {'count': 0, 'totalPrice': 0.0});
        carTypeStats[carType]!['count'] += 1;
        carTypeStats[carType]!['totalPrice'] += price;

        DateTime date;
        if (ticketData.containsKey('date') && ticketData['date'] is String) {
          try {
            date = DateFormat('dd.MM.yyyy HH:mm').parse(ticketData['date']);
          } catch (e) {
            continue;
          }
        } else if (ticketData.containsKey('createdAt') && ticketData['createdAt'] is Timestamp) {
          date = (ticketData['createdAt'] as Timestamp).toDate();
        } else {
          continue;
        }

        final dateOnly = DateTime(date.year, date.month, date.day);
        dailyIncome[dateOnly] = (dailyIncome[dateOnly] ?? 0) + price;
      }

      DateTime? maxDay;
      double maxIncome = 0;
      DateTime? minDay;
      double minIncome = dailyIncome.isEmpty ? 0 : double.infinity;

      dailyIncome.forEach((date, amount) {
        if (amount > maxIncome) {
          maxIncome = amount;
          maxDay = date;
        }
        if (amount < minIncome) {
          minIncome = amount;
          minDay = date;
        }
      });
      final avgIncome = dailyIncome.isEmpty ? 0.0 : totalIncome / dailyIncome.length;

      return {
        'totalIncome': totalIncome,
        'avgIncome': avgIncome,
        'maxDay': maxDay,
        'maxIncome': maxIncome,
        'minDay': minDay,
        'minIncome': minIncome,
        'dailyIncome': dailyIncome,
        'ticketCount': tickets.length,
        'carTypeStats': carTypeStats,
        'totalCarTypeCount': carTypeStats.length,
      };
    },
    orElse: () => {
      'totalIncome': 0.0,
      'avgIncome': 0.0,
      'maxDay': null,
      'maxIncome': 0.0,
      'minDay': null,
      'minIncome': 0.0,
      'dailyIncome': {},
      'ticketCount': 0,
      'carTypeStats': <String, Map<String, dynamic>>{},
      'totalCarTypeCount': 0,
    },
  );
});

class ReportQueue extends ConsumerWidget {
  const ReportQueue({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    initializeDateFormatting('lo_LA');
    final filterType = ref.watch(filterTypeProvider);
    final startDate = ref.watch(startDateProvider);
    final endDate = ref.watch(endDateProvider);
    final searchName = ref.watch(searchNameProvider);
    final selectedLicensePlate = ref.watch(selectedLicensePlateProvider);
    final selectedCarType = ref.watch(selectedCarTypeProvider);

    final dateFormat = DateFormat('dd/MM/yyyy', 'lo_LA');
    final monthFormat = DateFormat('MMMM yyyy', 'lo_LA');
    final currencyFormat = NumberFormat('#,###', 'lo_LA');

    String periodTitle = '';
    switch (filterType) {
      case FilterType.day:
        periodTitle = 'ວັນທີ ${dateFormat.format(startDate)}';
        break;
      case FilterType.month:
        periodTitle = monthFormat.format(startDate);
        break;
      case FilterType.year:
        periodTitle = 'ປີ ${startDate.year}';
        break;
      case FilterType.custom:
        periodTitle = '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}';
        break;
    }

    final ticketsAsync = ref.watch(filteredTicketsProvider);
    final summary = ref.watch(summaryDataProvider);
    final selectedTickets = ref.watch(selectedTicketsProvider);

    bool hasTickets = ticketsAsync.maybeWhen(
      data: (tickets) => tickets.isNotEmpty,
      orElse: () => false,
    );

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            color: Color.fromARGB(255, 13, 31, 230),
          ),
        ),
        title: const Text(
          'ລາຍງານການອອກຄິວ',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 22,
            fontFamily: 'NotoSansLao',
          ),
        ),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (hasTickets || selectedLicensePlate == null)
            IconButton(
              icon: const Icon(Icons.print, color: Colors.white),
              onPressed: () => _showPrintOptions(
                  context, ref, ticketsAsync, summary, periodTitle),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(),
        child: Column(
          children: [
        _buildFilterControls(context, ref),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
          children: [
            _buildSearchBar(context, ref),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
            children: [
              const Icon(Icons.calendar_today, color: Color(0xFF0288D1)),
              const SizedBox(width: 12.0),
              Text(
                periodTitle,
                style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0288D1),
              fontFamily: 'NotoSansLao',
                ),
              ),
            ],
              ),
            ),
            if (selectedLicensePlate != null)
              Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              children: [
                const Icon(Icons.directions_car, color: Color(0xFF0288D1)),
                const SizedBox(width: 12.0),
                Text(
              'ປ້າຍທະບຽນ: $selectedLicensePlate',
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF0288D1),
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansLao',
              ),
                ),
              ],
            ),
              ),
            if (selectedCarType != null)
              Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              children: [
                const Icon(Icons.directions_car, color: Color(0xFF0288D1)),
                const SizedBox(width: 12.0),
                Text(
              'ປະເພດລົດ: $selectedCarType',
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF0288D1),
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansLao',
              ),
                ),
              ],
            ),
              ),
            if (searchName.isNotEmpty)
              Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              children: [
                const Icon(Icons.search, color: Color(0xFF0288D1)),
                const SizedBox(width: 12.0),
                Text(
              'ຄົ້ນຫາ: $searchName',
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF0288D1),
                fontWeight: FontWeight.w600,
                fontFamily: 'NotoSansLao',
              ),
                ),
              ],
            ),
              ),
            if ((summary['totalIncome'] as num) > 0 && hasTickets)
              _buildSummaryCard(context, summary, currencyFormat, dateFormat),
            if (hasTickets) _buildCarTypeStats(context, summary, currencyFormat),
            ticketsAsync.when(
              data: (tickets) => tickets.isEmpty
              ? const Padding(
              padding: EdgeInsets.all(20.0),
              child: Text(
                'ບໍ່ມີຂໍ້ມູນໃນຊ່ວງເວລາທີ່ເລືອກ',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                  fontFamily: 'NotoSansLao',
                ),
              ),
                )
              : _buildDataTable(context, ref, tickets, currencyFormat, selectedTickets),
              loading: () => const Center(
              child: CircularProgressIndicator(color: Color(0xFF0288D1))),
              error: (error, stack) => Center(
            child: Text(
              'ເກີດຂໍ້ຜິດພາດ: $error\nກະລຸນາກວດສອບການເຊື່ອມຕໍ່ Firestore ແລະສິດການເຂົ້າເຖິງ',
              style: const TextStyle(
                color: Colors.red,
                fontFamily: 'NotoSansLao',
              ),
              textAlign: TextAlign.center,
            ),
              ),
            ),
          ],
            ),
          ),
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterControls(BuildContext context, WidgetRef ref) {
    final filterType = ref.watch(filterTypeProvider);
    final startDate = ref.watch(startDateProvider);
    final endDate = ref.watch(endDateProvider);
    final selectedLicensePlate = ref.watch(selectedLicensePlateProvider);
    final licensePlatesAsync = ref.watch(uniqueLicensePlatesProvider);
    final dateFormat = DateFormat('dd/MM/yyyy', 'lo_LA');

    return Card(
      margin: const EdgeInsets.all(16.0),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ເລືອກຊ່ວງເວລາ',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0288D1),
                fontFamily: 'NotoSansLao',
              ),
            ),
            const SizedBox(height: 16.0),
            DropdownButtonFormField<FilterType>(
              value: filterType,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              items: FilterType.values
                  .map((type) => DropdownMenuItem(
                        value: type,
                        child: Text(
                          {
                            FilterType.day: 'ວັນ',
                            FilterType.month: 'ເດືອນ',
                            FilterType.year: 'ປີ',
                            FilterType.custom: 'ກຳນົດເອງ',
                          }[type]!,
                          style: const TextStyle(fontFamily: 'NotoSansLao'),
                        ),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  ref.read(filterTypeProvider.notifier).state = value;
                  final now = DateTime.now();
                  switch (value) {
                    case FilterType.day:
                      ref.read(startDateProvider.notifier).state =
                          DateTime(now.year, now.month, now.day);
                      ref.read(endDateProvider.notifier).state =
                          DateTime(now.year, now.month, now.day);
                      break;
                    case FilterType.month:
                      ref.read(startDateProvider.notifier).state =
                          DateTime(now.year, now.month, 1);
                      ref.read(endDateProvider.notifier).state =
                          DateTime(now.year, now.month + 1, 0);
                      break;
                    case FilterType.year:
                      ref.read(startDateProvider.notifier).state =
                          DateTime(now.year, 1, 1);
                      ref.read(endDateProvider.notifier).state =
                          DateTime(now.year, 12, 31);
                      break;
                    case FilterType.custom:
                      ref.read(startDateProvider.notifier).state =
                          DateTime(now.year, now.month, 1);
                      ref.read(endDateProvider.notifier).state = now;
                      break;
                  }
                }
              },
            ),
            const SizedBox(height: 16.0),
            if (filterType == FilterType.day)
              _buildDateSelector(
                  context,
                  ref,
                  'ວັນທີ: ${dateFormat.format(startDate)}',
                  startDate, (pickedDate) {
                ref.read(startDateProvider.notifier).state = pickedDate;
                ref.read(endDateProvider.notifier).state = pickedDate;
              }),
            if (filterType == FilterType.month)
              _buildMonthSelector(
                  context,
                  ref,
                  'ເດືອນ: ${DateFormat('MMMM yyyy', 'lo_LA').format(startDate)}',
                  startDate, (pickedDate) {
                final firstDayOfMonth = DateTime(pickedDate.year, pickedDate.month, 1);
                ref.read(startDateProvider.notifier).state = firstDayOfMonth;
                final lastDayOfMonth = (pickedDate.month < 12)
                    ? DateTime(pickedDate.year, pickedDate.month + 1, 0)
                    : DateTime(pickedDate.year + 1, 1, 0);
                ref.read(endDateProvider.notifier).state = lastDayOfMonth;
              }),
            if (filterType == FilterType.year)
              _buildYearSelector(
                  context,
                  ref,
                  'ປີ: ${startDate.year}',
                  startDate, (pickedYear) {
                final firstDayOfYear = DateTime(pickedYear, 1, 1);
                ref.read(startDateProvider.notifier).state = firstDayOfYear;
                final lastDayOfYear = DateTime(pickedYear, 12, 31);
                ref.read(endDateProvider.notifier).state = lastDayOfYear;
              }),
            if (filterType == FilterType.custom)
              Row(
                children: [
                  Expanded(
                    child: _buildDateSelector(
                        context,
                        ref,
                        'ແຕ່: ${dateFormat.format(startDate)}',
                        startDate, (pickedDate) {
                      ref.read(startDateProvider.notifier).state = pickedDate;
                    }),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildDateSelector(
                        context,
                        ref,
                        'ເຖິງ: ${dateFormat.format(endDate)}',
                        endDate, (pickedDate) {
                      ref.read(endDateProvider.notifier).state = pickedDate;
                    }),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, WidgetRef ref) {
    final TextEditingController _searchController = TextEditingController();
    final selectedCarType = ref.watch(selectedCarTypeProvider);
    final carTypesAsync = ref.watch(uniqueCarTypesProvider);
    Timer? _debounce;

    void _onSearchChanged(String value) {
      if (_debounce?.isActive ?? false) _debounce!.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), () {
        ref.read(searchNameProvider.notifier).state = value.trim();
      });
    }

    final selectedLicensePlate = ref.watch(selectedLicensePlateProvider);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController
                        ..text = ref.watch(searchNameProvider)
                        ..selection = TextSelection.fromPosition(
                            TextPosition(offset: _searchController.text.length)),
                      decoration: InputDecoration(
                        hintText: 'ຄົ້ນຫາຊື່ຜູ້ອອກຄິວ ຫຼື ປ້າຍທະບຽນ',
                        hintStyle:
                            const TextStyle(fontFamily: 'NotoSansLao', color: Colors.grey),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        prefixIcon: const Icon(Icons.search, color: Color(0xFF0288D1)),
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      style: const TextStyle(fontFamily: 'NotoSansLao'),
                      onChanged: _onSearchChanged,
                      onSubmitted: (value) {
                        ref.read(searchNameProvider.notifier).state = value.trim();
                      },
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    child: ElevatedButton(
                      onPressed: () {
                        ref.read(searchNameProvider.notifier).state =
                            _searchController.text.trim();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0288D1),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        elevation: 4,
                      ),
                      child: const Text(
                        'ຄົ້ນຫາ',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'NotoSansLao',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (ref.watch(searchNameProvider).isNotEmpty)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      child: IconButton(
                        icon: const Icon(Icons.clear, color: Color(0xFF0288D1)),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(searchNameProvider.notifier).state = '';
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20.0),
              ref.watch(uniqueLicensePlatesProvider).when(
                    data: (licensePlates) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ແຍກປະເພດເຮືອ',style: TextStyle(fontFamily: 'NotoSansLao',fontSize: 16),),
                        SizedBox(height: 10,),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String?>(
                                value: selectedLicensePlate,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.grey[100],
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  contentPadding:
                                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                                // Add a SizedBox(height: 10) below the dropdown
                                // (You can't use a named parameter 'sizebox', just add a widget)
                                items: [
                                  const DropdownMenuItem<String?>(
                                    value: null,
                                    child: Text(
                                      'ທັງໝົດ',
                                      style: TextStyle(fontFamily: 'NotoSansLao'),
                                    ),
                                  ),
                                  ...licensePlates.map((plate) => DropdownMenuItem<String?>(
                                        value: plate,
                                        child: Text(
                                          plate,
                                          style: const TextStyle(fontFamily: 'NotoSansLao'),
                                        ),
                                      )),
                                ],
                                onChanged: (value) {
                                  ref.read(selectedLicensePlateProvider.notifier).state = value;
                                },
                              ),
                            ),
                            if (selectedLicensePlate != null)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                child: IconButton(
                                  icon: const Icon(Icons.clear, color: Color(0xFF0288D1)),
                                  onPressed: () {
                                    ref.read(selectedLicensePlateProvider.notifier).state = null;
                                  },
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    loading: () =>
                        const Center(child: CircularProgressIndicator(color: Color(0xFF0288D1))),
                    error: (error, stack) => Text(
                      'ຂໍ້ຜິດພາດ: $error',
                      style: const TextStyle(fontFamily: 'NotoSansLao', color: Colors.red),
                    ),
                  ),
              const SizedBox(height: 16.0),
              carTypesAsync.when(
                data: (carTypes) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                     Text('ເລຶອກປະເພດລົດ',style: TextStyle(fontFamily: 'NotoSansLao',fontSize: 16),),
                        SizedBox(height: 10,),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            value: selectedCarType,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: Colors.grey[100],
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            items: [
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text(
                                  'ທັງໝົດ',
                                  style: TextStyle(fontFamily: 'NotoSansLao'),
                                ),
                              ),
                              ...carTypes.map((type) => DropdownMenuItem<String?>(
                                    value: type,
                                    child: Text(
                                      type,
                                      style: const TextStyle(fontFamily: 'NotoSansLao'),
                                    ),
                                  )),
                            ],
                            onChanged: (value) {
                              ref.read(selectedCarTypeProvider.notifier).state = value;
                            },
                          ),
                        ),
                        if (selectedCarType != null)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            child: IconButton(
                              icon: const Icon(Icons.clear, color: Color(0xFF0288D1)),
                              onPressed: () {
                                ref.read(selectedCarTypeProvider.notifier).state = null;
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                loading: () =>
                    const Center(child: CircularProgressIndicator(color: Color(0xFF0288D1))),
                error: (error, stack) => Text(
                  'ຂໍ້ຜິດພາດ: $error',
                  style: const TextStyle(fontFamily: 'NotoSansLao', color: Colors.red),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateSelector(
    BuildContext context,
    WidgetRef ref,
    String label,
    DateTime initialDate,
    Function(DateTime) onDateSelected,
  ) {
    return GestureDetector(
      onTap: () async {
        final pickedDate = await showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          initialDatePickerMode: DatePickerMode.day,
          builder: (context, child) => Theme(
            data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFF0288D1),
                onPrimary: Colors.white,
              ),
            ),
            child: child!,
          ),
        );
        if (pickedDate != null) onDateSelected(pickedDate);
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF0288D1),
                fontFamily: 'NotoSansLao',
              ),
            ),
            const Icon(Icons.calendar_today, size: 16, color: Color(0xFF0288D1)),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthSelector(
    BuildContext context,
    WidgetRef ref,
    String label,
    DateTime initialDate,
    Function(DateTime) onDateSelected,
  ) {
    return GestureDetector(
      onTap: () async {
        final pickedDate = await showMonthPicker(
          context: context,
          initialDate: initialDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
        );
        if (pickedDate != null) onDateSelected(pickedDate);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF0288D1),
                fontFamily: 'NotoSansLao',
              ),
            ),
            const Icon(Icons.calendar_today, size: 16, color: Color(0xFF0288D1)),
          ],
        ),
      ),
    );
  }

  Widget _buildYearSelector(
    BuildContext context,
    WidgetRef ref,
    String label,
    DateTime initialDate,
    Function(int) onYearSelected,
  ) {
    return GestureDetector(
      onTap: () async {
        final pickedYear = await showDialog<int>(
          context: context,
          builder: (context) {
            int selectedYear = initialDate.year;
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text(
                'ເລືອກປີ',
                style: TextStyle(fontFamily: 'NotoSansLao'),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: YearPicker(
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now(),
                  selectedDate: initialDate,
                  onChanged: (DateTime dateTime) {
                    selectedYear = dateTime.year;
                    Navigator.pop(context, selectedYear);
                  },
                ),
              ),
            );
          },
        );
        if (pickedYear != null) onYearSelected(pickedYear);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF0288D1),
                fontFamily: 'NotoSansLao',
              ),
            ),
            const Icon(Icons.calendar_today, size: 16, color: Color(0xFF0288D1)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
      BuildContext context, Map summary, NumberFormat currencyFormat, DateFormat dateFormat) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ສະຫຼຸບລາຍຮັບ',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0288D1),
                  fontFamily: 'NotoSansLao',
                ),
              ),
              const SizedBox(height: 16),
              _buildSummaryRow(
                  'ລາຍຮັບທັງໝົດ:',
                  '${currencyFormat.format(summary['totalIncome'])} ກີບ',
                  const Color(0xFF388E3C)),
              const SizedBox(height: 12),
              _buildSummaryRow(
                'ຈຳນວນປີ້:',
                '${summary['ticketCount']} ໃບ',
                const Color(0xFF0288D1),
              ),
              const SizedBox(height: 12),
              _buildSummaryRow(
                'ຈຳນວນປະເພດລົດ:',
                '${summary['totalCarTypeCount']} ປະເພດ',
                const Color(0xFF0288D1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 16, fontFamily: 'NotoSansLao'),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: valueColor,
            fontSize: 16,
            fontFamily: 'NotoSansLao',
          ),
          textAlign: TextAlign.right,
        ),
      ],
    );
  }

  Widget _buildCarTypeStats(
      BuildContext context, Map summary, NumberFormat currencyFormat) {
    final carTypeStats = summary['carTypeStats'] as Map<String, Map<String, dynamic>>;
    if (carTypeStats.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(20.0),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: ExpansionTile(
            title: const Text(
              'ສະຖິຕິຕາມປະເພດລົດ',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0288D1),
                fontFamily: 'NotoSansLao',
              ),
            ),
            children: [
              ...carTypeStats.entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            entry.key,
                            style: const TextStyle(fontSize: 16, fontFamily: 'NotoSansLao'),
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              '${entry.value['count']} ໃບ',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF0288D1),
                                fontWeight: FontWeight.w600,
                                fontFamily: 'NotoSansLao',
                              ),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              '${currencyFormat.format(entry.value['totalPrice'])} ກີບ',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF388E3C),
                                fontFamily: 'NotoSansLao',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDataTable(
      BuildContext context,
      WidgetRef ref,
      List<TicketWithQueueName> tickets,
      NumberFormat currencyFormat,
      List<String> selectedTickets) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFF0288D1).withOpacity(0.1)),
            columns: const [
              DataColumn(
                  label: Text('ເລືອກ',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
              DataColumn(
                  label: Text('ລຳດັບ',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
              DataColumn(
                  label: Text('ປະເພດລົດ',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
              DataColumn(
                  label: Text('ວັນທີອອກປີ້',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
              DataColumn(
                  label: Text('ຜູ້ອອກປີ້',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
              DataColumn(
                  label: Text('ປ້າຍທະບຽນ',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
              DataColumn(
                  label: Text('ຊື່ຜູ້ອອກຄິວ',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
              DataColumn(
                  label: Text('ລາຄາ (ກີບ)',
                      style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600))),
            ],
            rows: tickets.asMap().entries.map((entry) {
              final index = entry.key;
              final ticket = entry.value;
              final ticketData = ticket.ticketData;
              final ticketId = ticket.id;
              final carType = ticketData['carType']?.toString() ?? 'N/A';
              final employeeName = ticket.employeeName;
              final licensePlate = ticket.licensePlate;
              final name = ticket.name;
              final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0.0;
              final ticketDate = _formatDate(ticketData['date'] ?? ticketData['createdAt']);

              return DataRow(
                selected: selectedTickets.contains(ticketId),
                onSelectChanged: (selected) {
                  final currentSelection = ref.read(selectedTicketsProvider.notifier);
                  if (selected == true) {
                    currentSelection.state = [...selectedTickets, ticketId];
                  } else {
                    currentSelection.state =
                        selectedTickets.where((id) => id != ticketId).toList();
                  }
                },
                cells: [
                  DataCell(Checkbox(
                    value: selectedTickets.contains(ticketId),
                    onChanged: (value) {
                      final currentSelection = ref.read(selectedTicketsProvider.notifier);
                      if (value == true) {
                        currentSelection.state = [...selectedTickets, ticketId];
                      } else {
                        currentSelection.state =
                            selectedTickets.where((id) => id != ticketId).toList();
                      }
                    },
                    activeColor: const Color(0xFF0288D1),
                  )),
                  DataCell(
                      Text('${index + 1}', style: const TextStyle(fontFamily: 'NotoSans'))),
                  DataCell(
                      Text(carType, style: const TextStyle(fontFamily: 'NotoSansLao'))),
                  DataCell(
                      Text(ticketDate, style: const TextStyle(fontFamily: 'NotoSansLao'))),
                  DataCell(
                      Text(employeeName, style: const TextStyle(fontFamily: 'NotoSans'))),
                  DataCell(
                      Text(licensePlate, style: const TextStyle(fontFamily: 'NotoSansLao'))),
                  DataCell(
                      Text(name, style: const TextStyle(fontFamily: 'NotoSansLao'))),
                  DataCell(Text('${currencyFormat.format(price)} ກີບ',
                      style: const TextStyle(fontFamily: 'NotoSans'))),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  String _formatDate(dynamic dateData) {
    try {
      if (dateData == null) return 'N/A';
      DateTime date;
      if (dateData is Timestamp) {
        date = dateData.toDate();
      } else if (dateData is String) {
        date = DateFormat('dd.MM.yyyy HH:mm').parse(dateData);
      } else {
        return 'N/A';
      }
      return DateFormat('dd/MM/yyyy HH:mm', 'lo_LA').format(date);
    } catch (e) {
      return 'N/A';
    }
  }

  void _showPrintOptions(
      BuildContext context,
      WidgetRef ref,
      AsyncValue<List<TicketWithQueueName>> ticketsAsync,
      Map<String, dynamic> summary,
      String periodTitle) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'ເລືອກປະເພດການພິມ',
          style: TextStyle(fontFamily: 'NotoSansLao', fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.print, color: Color(0xFF0288D1)),
              title: const Text(
                'ພິມລາຍງານທັງໝົດ',
                style: TextStyle(fontFamily: 'NotoSansLao'),
              ),
              onTap: () {
                Navigator.pop(context);
                ticketsAsync.maybeWhen(
                  data: (tickets) =>
                      _printReport(context, tickets, summary, periodTitle, false),
                  orElse: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ',
                            style: TextStyle(fontFamily: 'NotoSansLao'))),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart, color: Color(0xFF0288D1)),
              title: const Text(
                'ພິມສະຖິຕິຕາມປະເພດລົດ',
                style: TextStyle(fontFamily: 'NotoSansLao'),
              ),
              onTap: () {
                Navigator.pop(context);
                ticketsAsync.maybeWhen(
                  data: (tickets) =>
                      _printReport(context, tickets, summary, periodTitle, true),
                  orElse: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ',
                            style: TextStyle(fontFamily: 'NotoSansLao'))),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.check_box, color: Color(0xFF0288D1)),
              title: const Text(
                'ພິມລາຍການທີ່ເລືອກ',
                style: TextStyle(fontFamily: 'NotoSansLao'),
              ),
              onTap: () {
                Navigator.pop(context);
                ticketsAsync.maybeWhen(
                  data: (tickets) {
                    final selectedIds = ref.read(selectedTicketsProvider);
                    final selectedTickets = tickets
                        .where((ticket) => selectedIds.contains(ticket.id))
                        .toList();
                    if (selectedTickets.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('ກະລຸນາເລືອກລາຍການທີ່ຕ້ອງການພິມ',
                                style: TextStyle(fontFamily: 'NotoSansLao'))),
                      );
                    } else {
                      _printSelectedReport(context, selectedTickets, periodTitle);
                    }
                  },
                  orElse: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ',
                            style: TextStyle(fontFamily: 'NotoSansLao'))),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _printReport(
      BuildContext context,
      List<TicketWithQueueName> tickets,
      Map<String, dynamic> summary,
      String periodTitle,
      bool carTypeOnly) async {
    final pdf = pw.Document();

    final fontDataNotoSans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final notoSansFont = pw.Font.ttf(fontDataNotoSans);

    pw.Font phetsarathFont;
    try {
      final fontDataPhetsarath = await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
      phetsarathFont = pw.Font.ttf(fontDataPhetsarath);
    } catch (e) {
      print('Failed to load Phetsarath font: $e');
      phetsarathFont = notoSansFont;
    }

    pw.MemoryImage? logo;
    try {
      final logoImage = await rootBundle.load('images/logoreport.jpg');
      logo = pw.MemoryImage(logoImage.buffer.asUint8List());
    } catch (e) {
      print('Failed to load logo: $e');
    }

    final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'lo_LA');
    final currencyFormat = NumberFormat('#,###', 'lo_LA');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => pw.Column(
          children: [
            if (logo != null) pw.Center(child: pw.Image(logo, width: 150)),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                'ສາມາຄົມເຮືອບັກຫຼວງພະບາງ-ຊຽງແມນ',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  font: phetsarathFont,
                ),
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Center(
              child: pw.Text(
                carTypeOnly ? 'ສະຖິຕິຕາມປະເພດລົດ' : 'ລາຍງານລາຍຮັບການອອກຄິວ',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  font: phetsarathFont,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                periodTitle,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  font: phetsarathFont,
                ),
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text(
                  'ວັນທີພິມ: ${dateFormat.format(DateTime.now())}',
                  style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
                ),
              ],
            ),
            pw.SizedBox(height: 20),
          ],
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'ໜ້າ ${context.pageNumber}/${context.pagesCount}',
            style: pw.TextStyle(font: phetsarathFont, fontSize: 10),
          ),
        ),
        build: (pw.Context context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'ສະຫຼຸບລາຍຮັບ',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    font: phetsarathFont,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'ລາຍຮັບທັງໝົດ:',
                      style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
                    ),
                    pw.Text(
                      '${currencyFormat.format(summary['totalIncome'])} ກີບ',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        font: phetsarathFont,
                      ),
                    ),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'ປີ້ທັງໝົດ:',
                      style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
                    ),
                    pw.Text(
                      '${summary['ticketCount']} ໃບ',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        font: phetsarathFont,
                      ),
                    ),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'ຈຳນວນປະເພດລົດ:',
                      style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
                    ),
                    pw.Text(
                      '${summary['totalCarTypeCount']} ປະເພດ',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        font: phetsarathFont,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          if (carTypeOnly) ...[
            pw.Table(
              border: pw.TableBorder.all(),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    _buildTableCell('ປະເພດລົດ', phetsarathFont, isHeader: true),
                    _buildTableCell('ຈຳນວນ (ໃບ)', phetsarathFont,
                        isHeader: true, align: pw.TextAlign.right),
                    _buildTableCell('ລາຍຮັບ (ກີບ)', phetsarathFont,
                        isHeader: true, align: pw.TextAlign.right),
                  ],
                ),
                ...(summary['carTypeStats'] as Map<String, Map<String, dynamic>>)
                    .entries
                    .map((entry) => pw.TableRow(
                          children: [
                            _buildTableCellWithDynamicFont(
                              entry.key,
                              phetsarathFont,
                              notoSansFont,
                            ),
                            _buildTableCellWithDynamicFont(
                              '${entry.value['count']}',
                              phetsarathFont,
                              notoSansFont,
                              align: pw.TextAlign.right,
                            ),
                            _buildTableCellWithDynamicFont(
                              currencyFormat.format(entry.value['totalPrice']),
                              phetsarathFont,
                              notoSansFont,
                              align: pw.TextAlign.right,
                            ),
                          ],
                        ))
                    .toList(),
              ],
            ),
          ] else ...[
            pw.Table(
              border: pw.TableBorder.all(),
              columnWidths: {
                0: const pw.FixedColumnWidth(40),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
                3: const pw.FlexColumnWidth(2),
                4: const pw.FlexColumnWidth(2),
                5: const pw.FlexColumnWidth(2),
                6: const pw.FlexColumnWidth(2),
                7: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    _buildTableCell('ລຳດັບ', phetsarathFont, isHeader: true),
                    _buildTableCell('ປະເພດລົດ', phetsarathFont, isHeader: true),
                    _buildTableCell('ວັນທີອອກປີ້', phetsarathFont, isHeader: true),
                    _buildTableCell('ຜູ້ອອກປີ້', phetsarathFont, isHeader: true),
                    _buildTableCell('ປ້າຍທະບຽນ', phetsarathFont, isHeader: true),
                    _buildTableCell('ຊື່ຜູ້ອອກຄິວ', phetsarathFont, isHeader: true),
                    _buildTableCell('ລາຄາ (ກີບ)', phetsarathFont,
                        isHeader: true, align: pw.TextAlign.right),
                  ],
                ),
                ...tickets.asMap().entries.map((entry) {
                  final i = entry.key;
                  final ticket = entry.value;
                  final ticketData = ticket.ticketData;
                  final carType = ticketData['carType']?.toString() ?? 'N/A';
                  final ticketDate = _formatDate(ticketData['date'] ?? ticketData['createdAt']);
                  final employeeName = ticket.employeeName;
                  final licensePlate = ticket.licensePlate;
                  final name = ticket.name;
                  final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0.0;

                  return pw.TableRow(
                    children: [
                      _buildTableCellWithDynamicFont(
                        '${i + 1}',
                        phetsarathFont,
                        notoSansFont,
                      ),
                      _buildTableCellWithDynamicFont(
                        carType,
                        phetsarathFont,
                        notoSansFont,
                      ),
                      _buildTableCellWithDynamicFont(
                        ticketDate,
                        phetsarathFont,
                        notoSansFont,
                      ),
                      _buildTableCellWithDynamicFont(
                        employeeName,
                        phetsarathFont,
                        notoSansFont,
                      ),
                      _buildTableCellWithDynamicFont(
                        licensePlate,
                        phetsarathFont,
                        notoSansFont,
                      ),
                      _buildTableCellWithDynamicFont(
                        name,
                        phetsarathFont,
                        notoSansFont,
                      ),
                      _buildTableCellWithDynamicFont(
                        currencyFormat.format(price),
                        phetsarathFont,
                        notoSansFont,
                        align: pw.TextAlign.right,
                      ),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'ຈຳນວນປີ້ທັງໝົດ: ${tickets.length} ໃບ, ລາຍຮັບທັງໝົດ: ${currencyFormat.format(summary['totalIncome'])} ກີບ',
                style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'ticket_report_${carTypeOnly ? 'car_type_' : ''}${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
    );
  }

  Future<void> _printSelectedReport(
      BuildContext context,
      List<TicketWithQueueName> selectedTickets,
      String periodTitle) async {
    final pdf = pw.Document();

    final fontDataNotoSans = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final notoSansFont = pw.Font.ttf(fontDataNotoSans);

    pw.Font phetsarathFont;
    try {
      final fontDataPhetsarath = await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
      phetsarathFont = pw.Font.ttf(fontDataPhetsarath);
    } catch (e) {
      print('Failed to load Phetsarath font: $e');
      phetsarathFont = notoSansFont;
    }

    pw.MemoryImage? logo;
    try {
      final logoImage = await rootBundle.load('images/logoreport.jpg');
      logo = pw.MemoryImage(logoImage.buffer.asUint8List());
    } catch (e) {
      print('Failed to load logo: $e');
    }

    final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'lo_LA');
    final currencyFormat = NumberFormat('#,###', 'lo_LA');

    double totalIncome = selectedTickets.fold(
        0.0,
        (sum, ticket) =>
            sum + (double.tryParse((ticket.ticketData)['price']?.toString() ?? '0') ?? 0.0));

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => pw.Column(
          children: [
            if (logo != null) pw.Center(child: pw.Image(logo, width: 150)),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                'ສາມາຄົມເຮືອບັກຫຼວງພະບາງ-ຊຽງແມນ',
                style: pw.TextStyle(
                  fontSize: 24,
                  fontWeight: pw.FontWeight.bold,
                  font: phetsarathFont,
                ),
                textDirection: pw.TextDirection.rtl,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Center(
              child: pw.Text(
                'ລາຍງານລາຍຮັບການອອກຄິວ (ທີ່ເລືອກ)',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  font: phetsarathFont,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Center(
              child: pw.Text(
                periodTitle,
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                  font: phetsarathFont,
                ),
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text(
                  'ວັນທີພິມ: ${dateFormat.format(DateTime.now())}',
                  style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
                ),
              ],
            ),
            pw.SizedBox(height: 20),
          ],
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'ໜ້າ ${context.pageNumber}/${context.pagesCount}',
            style: pw.TextStyle(font: phetsarathFont, fontSize: 10),
          ),
        ),
        build: (pw.Context context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'ສະຫຼຸບລາຍຮັບ (ທີ່ເລືອກ)',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    font: phetsarathFont,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'ລາຍຮັບທັງໝົດ:',
                      style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
                    ),
                    pw.Text(
                      '${currencyFormat.format(totalIncome)}',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        font: phetsarathFont,
                      ),
                    ),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'ປີ້ທິ່ງໝົດ:',
                      style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
                    ),
                    pw.Text(
                      '${selectedTickets.length}',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                        font: phetsarathFont,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),
          pw.Table(
            border: pw.TableBorder.all(),
            columnWidths: {
              0: const pw.FixedColumnWidth(40),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
              4: const pw.FlexColumnWidth(2),
              5: const pw.FlexColumnWidth(2),
              6: const pw.FlexColumnWidth(2),
              7: const pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                children: [
                  _buildTableCell('ລຳດັບ', phetsarathFont, isHeader: true),
                  _buildTableCell('ປະເພດລົດ', phetsarathFont, isHeader: true),
                  _buildTableCell('ວັນທີ່ອອກປີ້', phetsarathFont, isHeader: true),
                  _buildTableCell('ຜູ້ອອກປີ້', phetsarathFont, isHeader: true),
                  _buildTableCell('ປ້າຍທະບຽນ', phetsarathFont, isHeader: true),
                  _buildTableCell('ຊື່ຜູ້ອອກຄິວ', phetsarathFont, isHeader: true),
                  _buildTableCell('ລາຄາ (ກີບ)', phetsarathFont,
                      isHeader: true, align: pw.TextAlign.right),
                ],
              ),
              ...selectedTickets.asMap().entries.map((entry) {
                final i = entry.key;
                final ticket = entry.value;
                final ticketData = ticket.ticketData;
                final carType = ticketData['carType']?.toString() ?? 'N/A';
                final ticketDate = _formatDate(ticketData['date'] ?? ticketData['createdAt']);
                final employeeName = ticket.employeeName;
                final licensePlate = ticket.licensePlate;
                final name = ticket.name;
                final price = double.tryParse(ticketData['price']?.toString() ?? '0') ?? 0.0;

                return pw.TableRow(
                  children: [
                    _buildTableCellWithDynamicFont(
                      '${i + 1}',
                      phetsarathFont,
                      notoSansFont,
                    ),
                    _buildTableCellWithDynamicFont(
                      carType,
                      phetsarathFont,
                      notoSansFont,
                    ),
                    _buildTableCellWithDynamicFont(
                      ticketDate,
                      phetsarathFont,
                      notoSansFont,
                    ),
                    _buildTableCellWithDynamicFont(
                      employeeName,
                      phetsarathFont,
                      notoSansFont,
                    ),
                                       _buildTableCellWithDynamicFont(
                      licensePlate,
                      phetsarathFont,
                      notoSansFont,
                    ),
                    _buildTableCellWithDynamicFont(
                      name,
                      phetsarathFont,
                      notoSansFont,
                    ),
                    _buildTableCellWithDynamicFont(
                      currencyFormat.format(price),
                      phetsarathFont,
                      notoSansFont,
                      align: pw.TextAlign.right,
                    ),
                  ],
                );
              }),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'ຈຳນວນປີ້ທັງໝົດ: ${selectedTickets.length} ໃບ, ລາຍຮັບທັງໝົດ: ${currencyFormat.format(totalIncome)} ກີບ',
              style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
            ),
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'selected_ticket_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
    );
  }

  pw.Widget _buildTableCell(
    String text,
    pw.Font font, {
    bool isHeader = false,
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: 12,
          fontWeight: isHeader ? pw.FontWeight.bold : null,
        ),
        textAlign: align,
      ),
    );
  }

  pw.Widget _buildTableCellWithDynamicFont(
    String text,
    pw.Font primaryFont,
    pw.Font fallbackFont, {
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: primaryFont,
          fontFallback: [fallbackFont],
          fontSize: 12,
        ),
        textAlign: align,
      ),
    );
  }
}