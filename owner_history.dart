// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:intl/intl.dart';
// import 'package:intl/date_symbol_data_local.dart';

// // Utility function for formatting dates
// String formatDate(dynamic dateData, {String format = 'dd/MM HH:mm'}) {
//   try {
//     if (dateData is Timestamp) {
//       DateTime dateTime = dateData.toDate();
//       return DateFormat(format, 'lo_LA').format(dateTime);
//     } else if (dateData is String) {
//       try {
//         DateTime dateTime = DateTime.parse(dateData);
//         return DateFormat(format, 'lo_LA').format(dateTime);
//       } catch (e) {
//         return dateData; // Return original string if parsing fails
//       }
//     } else {
//       return 'N/A';
//     }
//   } catch (e) {
//     print('Error formatting date: $e');
//     return 'N/A';
//   }
// }

// // Provider for Ticket ID
// final ticketIdProvider = Provider<String>((ref) {
//   final now = DateTime.now();
//   return 'MB${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
// });

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   await initializeDateFormatting('lo_LA');
//   runApp(const ProviderScope(child: MyApp()));
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Flutter',
//       theme: ThemeData(primarySwatch: Colors.blue),
//       home: const OwnerHistory(),
//     );
//   }
// }

// class OwnerHistory extends ConsumerWidget {
//   const OwnerHistory({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     ref.watch(ticketIdProvider);

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text(
//           'ປະຫວັດການອອກປີ້',
//           style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//         ),
//         backgroundColor: const Color.fromARGB(255, 5, 67, 224),
//         centerTitle: true,
//       ),
//       body: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Padding(
//             padding: EdgeInsets.all(16.0),
//             child: Text(
//               'ການເຄື່ອນໄຫວທີ່ຜ່ານມາ',
//               style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
//             ),
//           ),
//           Expanded(
//             child: StreamBuilder(
//               stream: FirebaseFirestore.instance
//                   .collection('tb_ticket')
//                   .orderBy('createdAt', descending: true)
//                   .snapshots(),
//               builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
//                 if (snapshot.connectionState == ConnectionState.waiting) {
//                   return const Center(child: CircularProgressIndicator());
//                 }

//                 if (snapshot.hasError) {
//                   return const Center(
//                     child: Text(
//                       'ເກີດຂໍ້ຜິດພາດຂະນະດຶງຂໍ້ມູນ',
//                       style: TextStyle(fontSize: 16),
//                     ),
//                   );
//                 }

//                 if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//                   return const Center(
//                     child: Text(
//                       'ບໍ່ມີປະຫວັດປີ້ໃດໆ',
//                       style: TextStyle(fontSize: 16),
//                     ),
//                   );
//                 }

//                 final tickets = snapshot.data!.docs;

//                 // Group tickets by month and then by date
//                 final groupedTickets = groupTicketsByMonthAndDate(tickets);

//                 return ListView(
//                   children: [
//                     if (groupedTickets.isNotEmpty) ...[
//                       ...groupedTickets.entries.map((monthEntry) {
//                         final monthName = monthEntry.key;
//                         final datesInMonth = monthEntry.value;
//                         final monthTotal = calculateTotalForMonth(
//                           tickets.where((ticket) {
//                             final createdAt = ticket['createdAt'] as Timestamp?;
//                             if (createdAt == null) return false;
//                             final ticketDate = createdAt.toDate();
//                             return DateFormat('MMMM', 'lo_LA').format(ticketDate) ==
//                                 monthName;
//                           }).toList(),
//                         );
//                         final monthTicketCount = tickets
//                             .where((ticket) {
//                               final createdAt = ticket['createdAt'] as Timestamp?;
//                               if (createdAt == null) return false;
//                               final ticketDate = createdAt.toDate();
//                               return DateFormat('MMMM', 'lo_LA').format(ticketDate) ==
//                                   monthName;
//                             })
//                             .length;
//                         final formattedMonthTotal =
//                             NumberFormat("#,###", "en_US").format(monthTotal);

//                         return Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Padding(
//                               padding: const EdgeInsets.all(8.0),
//                               child: Text(
//                                 monthName,
//                                 style: const TextStyle(
//                                   fontSize: 20,
//                                   fontWeight: FontWeight.bold,
//                                 ),
//                               ),
//                             ),
//                             ...datesInMonth.entries.map((dateEntry) {
//                               final dateKey = dateEntry.key;
//                               final ticketsForDate = dateEntry.value;
//                               final dateTotal = calculateTotalForDate(ticketsForDate);
//                               final dateTicketCount = ticketsForDate.length;
//                               final formattedDateTotal =
//                                   NumberFormat("#,###", "en_US").format(dateTotal);

//                               return Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Padding(
//                                     padding: const EdgeInsets.symmetric(
//                                       horizontal: 16.0,
//                                       vertical: 8.0,
//                                     ),
//                                     child: Column(
//                                       crossAxisAlignment: CrossAxisAlignment.start,
//                                       children: [
//                                         Text(
//                                           dateKey,
//                                           style: const TextStyle(
//                                             fontSize: 16,
//                                             fontWeight: FontWeight.bold,
//                                           ),
//                                         ),
//                                         const SizedBox(height: 4),
//                                         Text(
//                                           'ລວມ: $formattedDateTotal LAK',
//                                           style: const TextStyle(
//                                             fontSize: 14,
//                                             fontWeight: FontWeight.bold,
//                                             color: Color.fromARGB(255, 12, 45, 233),
//                                           ),
//                                         ),
//                                         Text(
//                                           'ຈຳນວນປີ້: $dateTicketCount ປີ້',
//                                           style: const TextStyle(
//                                             fontSize: 14,
//                                             fontWeight: FontWeight.bold,
//                                             color: Color.fromARGB(255, 12, 45, 233),
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                   ListView.separated(
//                                     shrinkWrap: true,
//                                     physics: const ClampingScrollPhysics(),
//                                     itemCount: ticketsForDate.length,
//                                     separatorBuilder: (context, index) =>
//                                         const Divider(height: 1),
//                                     itemBuilder: (context, index) {
//                                       final ticket = ticketsForDate[index];
//                                       return buildTicketTile(context, ticket);
//                                     },
//                                   ),
//                                 ],
//                               );
//                             }).toList(),
//                             Padding(
//                               padding: const EdgeInsets.all(8.0),
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.start,
//                                 children: [
//                                   Text(
//                                     'ລວມພາຍໃນເດືອນ: $formattedMonthTotal LAK',
//                                     style: const TextStyle(
//                                       fontSize: 16,
//                                       fontWeight: FontWeight.bold,
//                                       color: Color.fromARGB(255, 12, 45, 233),
//                                     ),
//                                   ),
//                                   Text(
//                                     'ຈຳນວນປີ້ໃນເດືອນ: $monthTicketCount ປີ້',
//                                     style: const TextStyle(
//                                       fontSize: 16,
//                                       fontWeight: FontWeight.bold,
//                                       color: Color.fromARGB(255, 12, 45, 233),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const Divider(thickness: 2),
//                           ],
//                         );
//                       }).toList(),
//                     ],
//                   ],
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget buildTicketTile(BuildContext context, QueryDocumentSnapshot ticket) {
//     final carType = ticket['carType']?.toString() ?? 'N/A';
//     final price = ticket['price']?.toString() ?? '0';
//     final formattedDate = formatDate(ticket['createdAt']);
//     final isRead = ticket['isRead'] as bool? ?? false;

//     return ListTile(
//       leading: Container(
//         width: 40,
//         height: 40,
//         decoration: BoxDecoration(
//           color: isRead
//               ? const Color.fromARGB(255, 5, 67, 224)
//               : const Color.fromARGB(255, 4, 4, 29),
//           borderRadius: BorderRadius.circular(8),
//         ),
//         child: const Icon(
//           Icons.confirmation_number,
//           color: Colors.white,
//           size: 24,
//         ),
//       ),
//       title: Text(
//         'ປະເພດລົດ: $carType',
//         style: TextStyle(
//           fontWeight: FontWeight.bold,
//           color: isRead ? Colors.black : Colors.blue,
//         ),
//       ),
//       subtitle: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             'ວັນທີ: $formattedDate',
//             style: TextStyle(
//               color: isRead ? Colors.grey[600] : Colors.blue[700],
//             ),
//           ),
//         ],
//       ),
//       trailing: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text(
//             '${NumberFormat("#,###", "en_US").format(double.parse(price))} LAK',
//             style: TextStyle(
//               color: isRead ? Colors.red : Colors.blue,
//               fontWeight: FontWeight.bold,
//               fontSize: 16,
//             ),
//           ),
//           const SizedBox(width: 8),
//           IconButton(
//             icon: const Icon(Icons.delete, color: Colors.red),
//             onPressed: () {
//               showDialog(
//                 context: context,
//                 builder: (context) => AlertDialog(
//                   title: const Text('ຢືນຢັນການລົບ'),
//                   content: const Text('ທ່ານຕ້ອງການລົບປີ້ນີ້ແທ້ບໍ?'),
//                   actions: [
//                     TextButton(
//                       onPressed: () => Navigator.pop(context),
//                       child: const Text('ຍົກເລີກ'),
//                     ),
//                     TextButton(
//                       onPressed: () async {
//                         try {
//                           await FirebaseFirestore.instance
//                               .collection('tb_ticket')
//                               .doc(ticket.id)
//                               .delete();
//                           Navigator.pop(context);
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             const SnackBar(
//                               content: Text('ລົບປີ້ສຳເລັດ'),
//                             ),
//                           );
//                         } catch (e) {
//                           ScaffoldMessenger.of(context).showSnackBar(
//                             SnackBar(
//                               content: Text('ລົບປີ້ລົ້ມເຫຼວ: $e'),
//                             ),
//                           );
//                         }
//                       },
//                       child:  Text('ລົບ',
//                       style: TextStyle(color: Colors.red),),
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//         ],
//       ),
//       contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//       onTap: () {
//         Navigator.push(
//           context,
//           MaterialPageRoute(
//             builder: (context) => TicketDetails(ticket: ticket),
//           ),
//         );
//       },
//     );
//   }

//   Map<String, Map<String, List<QueryDocumentSnapshot>>> groupTicketsByMonthAndDate(
//       List<QueryDocumentSnapshot> tickets) {
//     final Map<String, Map<String, List<QueryDocumentSnapshot>>> grouped = {};

//     // Cache DateFormat instances to avoid repeated initialization
//     final monthFormatter = DateFormat('MMMM', 'lo_LA');
//     final dateFormatter = DateFormat('dd/MM/yyyy', 'lo_LA');

//     for (var ticket in tickets) {
//       final createdAt = ticket['createdAt'] as Timestamp?;
//       if (createdAt == null) continue;
//       final date = createdAt.toDate();

//       // Group by month
//       final monthName = monthFormatter.format(date);
//       grouped.putIfAbsent(monthName, () => {});

//       // Group by date within the month
//       final dateKey = dateFormatter.format(date);
//       grouped[monthName]!.putIfAbsent(dateKey, () => []).add(ticket);
//     }

//     // Sort dates within each month in descending order
//     grouped.forEach((month, dates) {
//       final sortedDates = dates.entries.toList()
//         ..sort((a, b) {
//           final dateA = dateFormatter.parse(a.key);
//           final dateB = dateFormatter.parse(b.key);
//           return dateB.compareTo(dateA);
//         });
//       grouped[month] = Map.fromEntries(sortedDates);
//     });

//     return grouped;
//   }

//   double calculateTotalForDate(List<QueryDocumentSnapshot> tickets) {
//     return tickets.fold(0.0, (total, ticket) {
//       final price = ticket['price'] as num?;
//       return total + (price?.toDouble() ?? 0.0);
//     });
//   }

//   double calculateTotalForMonth(List<QueryDocumentSnapshot> tickets) {
//     return tickets.fold(0.0, (total, ticket) {
//       final price = ticket['price'] as num?;
//       return total + (price?.toDouble() ?? 0.0);
//     });
//   }
// }

// class TicketDetails extends ConsumerWidget {
//   final QueryDocumentSnapshot ticket;

//   const TicketDetails({super.key, required this.ticket});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final issueDate = ticket['createdAt'] is Timestamp
//         ? (ticket['createdAt'] as Timestamp).toDate()
//         : DateTime(2025, 4, 1, 10, 47);
//     final price = ticket['price']?.toDouble() ?? 5000.0;
//     final carType = ticket['carType']?.toString() ?? 'ລົດໂດຍສານ';
//     final ticketData = ticket.data() as Map<String, dynamic>;
//     final licensePlate = ticketData['licensePlate']?.toString() ?? '1012';
//     final ticketId = ticketData['ticketId']?.toString() ?? 'MB20250401104721';

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('ລາຍລະອຽດປີ້', style: TextStyle(color: Colors.white)),
//         backgroundColor: const Color.fromARGB(255, 5, 67, 224),
//         centerTitle: true,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
//           onPressed: () => Navigator.pop(context),
//         ),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Card(
//           elevation: 4,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(10),
//           ),
//           child: SingleChildScrollView(
//             child: Padding(
//               padding: const EdgeInsets.all(16.0),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   const Center(
//                     child: Text(
//                       'ໃບຮັບເງີນ',
//                       style: TextStyle(
//                         fontSize: 20,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.black,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 5),
//                   const Center(
//                     child: Text(
//                       'ຫຼວງພະບາງ-ຊຽງແມນ',
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.black,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 10),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       const Expanded(
//                         child: Text(
//                           'ແຂວງຫຼວງພະບາງ\nພະແນກ ຍ.ທ.ຂ\nສະມາຄົມເຮືອຂົນສົງ',
//                           style: TextStyle(
//                             fontSize: 18,
//                             color: Colors.black,
//                           ),
//                         ),
//                       ),
//                       Text(
//                         'ວັນທີ່ອອກປີ້:\n${DateFormat('dd.MM HH:mm').format(issueDate)}',
//                         style: const TextStyle(
//                           fontSize: 18,
//                           color: Colors.black,
//                         ),
//                       ),
//                     ],
//                   ),
//                   const Divider(height: 20),
//                   const SizedBox(height: 5),
//                   const Center(
//                     child: Text(
//                       'ຄ່າຂ້າມລົດດວ້ຍເຮືອບັກ',
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.black,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 5),
//                   Align(
//                     alignment: Alignment.center,
//                     child: Table(
//                       border: TableBorder(
//                         horizontalInside: BorderSide(
//                           width: 0.5,
//                           color: Colors.grey.shade300,
//                         ),
//                       ),
//                       columnWidths: const {
//                         0: FlexColumnWidth(2),
//                         1: FlexColumnWidth(1),
//                         2: FlexColumnWidth(3),
//                       },
//                       defaultVerticalAlignment: TableCellVerticalAlignment.middle,
//                       children: [
//                         TableRow(
//                           children: [
//                             Container(
//                               alignment: Alignment.centerRight,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: const Text(
//                                 'ປ້າຍທະບຽນເຮືອ',
//                                 style: TextStyle(
//                                   fontSize: 16,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                             Container(
//                               alignment: Alignment.center,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: const Text(
//                                 ':',
//                                 style: TextStyle(
//                                   fontSize: 10,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                             Container(
//                               alignment: Alignment.centerLeft,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: Text(
//                                 'ຫຼບ $licensePlate',
//                                 style: const TextStyle(
//                                   fontSize: 16,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                         TableRow(
//                           children: [
//                             Container(
//                               alignment: Alignment.centerRight,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: const Text(
//                                 'ປະເພດລົດ',
//                                 style: TextStyle(
//                                   fontSize: 16,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                             Container(
//                               alignment: Alignment.center,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: const Text(
//                                 ':',
//                                 style: TextStyle(
//                                   fontSize: 10,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                             Container(
//                               alignment: Alignment.centerLeft,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: Text(
//                                 carType,
//                                 style: const TextStyle(
//                                   fontSize: 18,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                   const Divider(),
//                   const SizedBox(height: 2),
//                   const Center(
//                     child: Text(
//                       'ລາຄາ:',
//                       style: TextStyle(
//                         fontSize: 18,
//                         fontWeight: FontWeight.bold,
//                         color: Colors.black,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 5),
//                   Align(
//                     alignment: Alignment.center,
//                     child: Table(
//                       border: TableBorder(
//                         horizontalInside: BorderSide(
//                           width: 0.5,
//                           color: Colors.grey.shade300,
//                         ),
//                       ),
//                       columnWidths: const {
//                         0: FlexColumnWidth(2),
//                         1: FlexColumnWidth(1),
//                         2: FlexColumnWidth(3),
//                       },
//                       defaultVerticalAlignment: TableCellVerticalAlignment.middle,
//                       children: [
//                         TableRow(
//                           children: [
//                             Container(
//                               alignment: Alignment.centerRight,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: const Text(
//                                 'LAK',
//                                 style: TextStyle(
//                                   fontSize: 18,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                             Container(
//                               alignment: Alignment.center,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: const Text(
//                                 ':',
//                                 style: TextStyle(
//                                   fontSize: 10,
//                                   color: Colors.black,
//                                 ),
//                               ),
//                             ),
//                             Container(
//                               alignment: Alignment.centerLeft,
//                               padding: const EdgeInsets.symmetric(vertical: 8),
//                               child: Text(
//                                 '${NumberFormat('#,###').format(price)} ກີບ',
//                                 style: const TextStyle(
//                                   fontSize: 20,
//                                   color: Colors.black,
//                                   fontWeight: FontWeight.bold
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(height: 5),
//                   const Center(
//                     child: Text(
//                       '(ຂໍ່ໃຫ້ທ່ານເດີນທາງດ້ວຍຄວາມປອດໄພ)',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.black,
//                         fontWeight: FontWeight.bold,
//                         fontStyle: FontStyle.italic,
//                         letterSpacing: 1.0,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 10),
//                   Center(
//                     child: Text(
//                       'Ticket ID: $ticketId',
//                       style: const TextStyle(
//                         fontSize: 12,
//                         color: Colors.grey,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 10),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Expanded(
//                         child: ElevatedButton(
//                           onPressed: () => Navigator.pop(context),
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: const Color.fromARGB(255, 5, 67, 224),
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                             padding: const EdgeInsets.symmetric(vertical: 16),
//                           ),
//                           child: const Text(
//                             'ປິດ',
//                             style: TextStyle(
//                               color: Colors.white,
//                               fontSize: 16,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

//history 
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

// Utility function for formatting dates
String formatDate(dynamic dateData, {String format = 'dd/MM HH:mm'}) {
  try {
    if (dateData is Timestamp) {
      DateTime dateTime = dateData.toDate();
      return DateFormat(format, 'lo_LA').format(dateTime);
    } else if (dateData is String) {
      try {
        DateTime dateTime = DateTime.parse(dateData);
        return DateFormat(format, 'lo_LA').format(dateTime);
      } catch (e) {
        return dateData; // Return original string if parsing fails
      }
    } else {
      return 'N/A';
    }
  } catch (e) {
    print('Error formatting date: $e');
    return 'N/A';
  }
}

// Provider for Ticket ID
final ticketIdProvider = Provider<String>((ref) {
  final now = DateTime.now();
  return 'MB${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('lo_LA');
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const OwnerHistory(),
    );
  }
}
class OwnerHistory extends ConsumerWidget {
  const OwnerHistory({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ticketIdProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ປະຫວັດການອອກປີ້',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color.fromARGB(255, 5, 67, 224),
        centerTitle: true,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'ການເຄື່ອນໄຫວທີ່ຜ່ານມາ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: FirebaseFirestore.instance
                  .collection('tb_ticket')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'ເກີດຂໍ້ຜິດພາດຂະນະດຶງຂໍ້ມູນ',
                      style: TextStyle(fontSize: 16),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'ບໍ່ມີປະຫວັດປີ້ໃດໆ',
                      style: TextStyle(fontSize: 16),
                    ),
                  );
                }

                final tickets = snapshot.data!.docs;

                // Group tickets by month and then by date
                final groupedTickets = groupTicketsByMonthAndDate(tickets);

                return ListView(
                  children: [
                    if (groupedTickets.isNotEmpty) ...[
                      ...groupedTickets.entries.map((monthEntry) {
                        final monthName = monthEntry.key;
                        final datesInMonth = monthEntry.value;
                        final monthTotal = calculateTotalForMonth(
                          tickets.where((ticket) {
                            final createdAt = ticket['createdAt'] as Timestamp?;
                            if (createdAt == null) return false;
                            final ticketDate = createdAt.toDate();
                            return DateFormat('MMMM', 'lo_LA').format(ticketDate) ==
                                monthName;
                          }).toList(),
                        );
                        final monthTicketCount = tickets
                            .where((ticket) {
                              final createdAt = ticket['createdAt'] as Timestamp?;
                              if (createdAt == null) return false;
                              final ticketDate = createdAt.toDate();
                              return DateFormat('MMMM', 'lo_LA').format(ticketDate) ==
                                  monthName;
                            })
                            .length;
                        final formattedMonthTotal =
                            NumberFormat("#,###", "en_US").format(monthTotal);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                monthName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            ...datesInMonth.entries.map((dateEntry) {
                              final dateKey = dateEntry.key;
                              final ticketsForDate = dateEntry.value;
                              final dateTotal = calculateTotalForDate(ticketsForDate);
                              final dateTicketCount = ticketsForDate.length;
                              final formattedDateTotal =
                                  NumberFormat("#,###", "en_US").format(dateTotal);

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0,
                                      vertical: 8.0,
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          dateKey,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'ລວມ: $formattedDateTotal ₭',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color.fromARGB(255, 12, 45, 233),
                                          ),
                                        ),
                                        Text(
                                          'ຈຳນວນປີ້: $dateTicketCount ປີ້',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color.fromARGB(255, 12, 45, 233),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const ClampingScrollPhysics(),
                                    itemCount: ticketsForDate.length,
                                    separatorBuilder: (context, index) =>
                                        const Divider(height: 1),
                                    itemBuilder: (context, index) {
                                      final ticket = ticketsForDate[index];
                                      return buildTicketTile(context, ticket);
                                    },
                                  ),
                                ],
                              );
                            }).toList(),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'ລວມພາຍໃນເດືອນ: $formattedMonthTotal ₭',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color.fromARGB(255, 12, 45, 233),
                                    ),
                                  ),
                                  Text(
                                    'ຈຳນວນປີ້ໃນເດືອນ: $monthTicketCount ປີ້',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color.fromARGB(255, 12, 45, 233),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(thickness: 2),
                          ],
                        );
                      }).toList(),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTicketTile(BuildContext context, QueryDocumentSnapshot ticket) {
    final carType = ticket['carType']?.toString() ?? 'N/A';
    final price = ticket['price']?.toString() ?? '0';
    final formattedDate = formatDate(ticket['createdAt']);
    final isRead = ticket['isRead'] as bool? ?? false;

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isRead
              ? const Color.fromARGB(255, 5, 67, 224)
              : const Color.fromARGB(255, 4, 4, 29),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.confirmation_number,
          color: Colors.white,
          size: 24,
        ),
      ),
      title: Text(
        'ປະເພດລົດ: $carType',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isRead ? Colors.black : Colors.blue,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ວັນທີ: $formattedDate',
            style: TextStyle(
              color: isRead ? Colors.grey[600] : Colors.blue[700],
            ),
          ),
        ],
      ),
      trailing: Text(
        '${NumberFormat("#,###", "en_US").format(double.parse(price))} ₭',
        style: TextStyle(
          color: isRead ? Colors.red : Colors.blue,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TicketDetails(ticket: ticket),
          ),
        );
      },
    );
  }

  Map<String, Map<String, List<QueryDocumentSnapshot>>> groupTicketsByMonthAndDate(
      List<QueryDocumentSnapshot> tickets) {
    final Map<String, Map<String, List<QueryDocumentSnapshot>>> grouped = {};

    // Cache DateFormat instances to avoid repeated initialization
    final monthFormatter = DateFormat('MMMM', 'lo_LA');
    final dateFormatter = DateFormat('dd/MM/yyyy', 'lo_LA');

    for (var ticket in tickets) {
      final createdAt = ticket['createdAt'] as Timestamp?;
      if (createdAt == null) continue;
      final date = createdAt.toDate();

      // Group by month
      final monthName = monthFormatter.format(date);
      grouped.putIfAbsent(monthName, () => {});

      // Group by date within the month
      final dateKey = dateFormatter.format(date);
      grouped[monthName]!.putIfAbsent(dateKey, () => []).add(ticket);
    }

    // Sort dates within each month in descending order
    grouped.forEach((month, dates) {
      final sortedDates = dates.entries.toList()
        ..sort((a, b) {
          final dateA = dateFormatter.parse(a.key);
          final dateB = dateFormatter.parse(b.key);
          return dateB.compareTo(dateA);
        });
      grouped[month] = Map.fromEntries(sortedDates);
    });

    return grouped;
  }

  double calculateTotalForDate(List<QueryDocumentSnapshot> tickets) {
    return tickets.fold(0.0, (total, ticket) {
      final price = ticket['price'] as num?;
      return total + (price?.toDouble() ?? 0.0);
    });
  }

  double calculateTotalForMonth(List<QueryDocumentSnapshot> tickets) {
    return tickets.fold(0.0, (total, ticket) {
      final price = ticket['price'] as num?;
      return total + (price?.toDouble() ?? 0.0);
    });
  }
}

class TicketDetails extends ConsumerWidget {
  final QueryDocumentSnapshot ticket;

  const TicketDetails({super.key, required this.ticket});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final issueDate = ticket['createdAt'] is Timestamp
        ? (ticket['createdAt'] as Timestamp).toDate()
        : DateTime(2025, 4, 1, 10, 47);
    final price = ticket['price']?.toDouble() ?? 5000.0;
    final carType = ticket['carType']?.toString() ?? 'ລົດໂດຍສານ';
    final ticketData = ticket.data() as Map<String, dynamic>;
    final licensePlate = ticketData['licensePlate']?.toString() ?? '1012';
    final ticketId = ticketData['ticketId']?.toString() ?? 'MB20250401104721';

    return Scaffold(
      appBar: AppBar(
        title: const Text('ລາຍລະອຽດປີ້', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color.fromARGB(255, 5, 67, 224),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(
                    child: Text(
                      'ໃບຮັບເງີນ',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Center(
                    child: Text(
                      'ຫຼວງພະບາງ-ຊຽງແມນ',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'ແຂວງຫຼວງພະບາງ\nພະແນກ ຍ.ທ.ຂ\nສະມາຄົມເຮືອຂົນສົງ',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      Text(
                        'ວັນທີ່ອອກປີ້:\n${DateFormat('dd.MM HH:mm').format(issueDate)}',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  const SizedBox(height: 5),
                  const Center(
                    child: Text(
                      'ຄ່າຂ້າມລົດດວ້ຍເຮືອບັກ',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Align(
                    alignment: Alignment.center,
                    child: Table(
                      border: TableBorder(
                        horizontalInside: BorderSide(
                          width: 0.5,
                          color: Colors.grey.shade300,
                        ),
                      ),
                      columnWidths: const {
                        0: FlexColumnWidth(2),
                        1: FlexColumnWidth(1),
                        2: FlexColumnWidth(3),
                      },
                      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                      children: [
                        TableRow(
                          children: [
                            Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: const Text(
                                'ປ້າຍທະບຽນເຮືອ',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: const Text(
                                ':',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                ' $licensePlate',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                        TableRow(
                          children: [
                            Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: const Text(
                                'ປະເພດລົດ',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: const Text(
                                ':',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                carType,
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  const SizedBox(height: 2),
                  const Center(
                    child: Text(
                      'ລາຄາ:',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Align(
                    alignment: Alignment.center,
                    child: Table(
                      border: TableBorder(
                        horizontalInside: BorderSide(
                          width: 0.5,
                          color: Colors.grey.shade300,
                        ),
                      ),
                      columnWidths: const {
                        0: FlexColumnWidth(2),
                        1: FlexColumnWidth(1),
                        2: FlexColumnWidth(3),
                      },
                      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                      children: [
                        TableRow(
                          children: [
                            Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: const Text(
                                'LAK',
                                style: TextStyle(
                                  fontSize: 20,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: const Text(
                                ':',
                                style: TextStyle(
                                  fontSize: 20,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                            Container(
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                '${NumberFormat('#,###').format(price)} ₭',
                                style: const TextStyle(
                                  fontSize: 20,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Center(
                    child: Text(
                      '(ຂໍ່ໃຫ້ທ່ານເດີນທາງດ້ວຍຄວາມປອດໄພ)',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontStyle: FontStyle.italic,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      'Ticket ID: $ticketId',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 5, 67, 224),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text(
                        'ປິດ',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}