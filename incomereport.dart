import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// Filter Type Enum
enum FilterType { day, month, year, custom }

// Filter providers
final filterTypeProvider = StateProvider((ref) => FilterType.month);
final startDateProvider = StateProvider(
    (ref) => DateTime(DateTime.now().year, DateTime.now().month, 1));
final endDateProvider = StateProvider((ref) => DateTime.now());
final selectedCarTypeProvider = StateProvider<String?>((ref) => null);

// Filtered tickets provider
final filteredTicketsProvider = FutureProvider((ref) async {
  final filterType = ref.watch(filterTypeProvider);
  final startDate = ref.watch(startDateProvider);
  final endDate = ref.watch(endDateProvider);

  Query query = FirebaseFirestore.instance.collection('tb_ticket');
  final snapshot = await query.get();
  List<QueryDocumentSnapshot> tickets = snapshot.docs;

  tickets = tickets.where((ticket) {
    DateTime ticketDate;
    final ticketData = ticket.data() as Map<String, dynamic>;

    if (ticketData.containsKey('date') && ticketData['date'] is String) {
      try {
        ticketDate = DateFormat('dd.MM.yyyy HH:mm').parse(ticketData['date']);
      } catch (e) {
        print('Error parsing date for ticket ${ticket.id}: $e');
        return false;
      }
    } else if (ticketData.containsKey('createdAt') &&
        ticketData['createdAt'] is Timestamp) {
      ticketDate = (ticketData['createdAt'] as Timestamp).toDate();
    } else {
      print('No valid date field for ticket ${ticket.id}');
      return false;
    }

    switch (filterType) {
      case FilterType.day:
        final today = DateTime(
            DateTime.now().year, DateTime.now().month, DateTime.now().day);
        final tomorrow = today.add(const Duration(days: 1));
        return ticketDate.isAfter(today) && ticketDate.isBefore(tomorrow);
      case FilterType.month:
        final firstDayOfMonth = DateTime(startDate.year, startDate.month, 1);
        final lastDayOfMonth = (startDate.month < 12)
            ? DateTime(startDate.year, startDate.month + 1, 1)
            : DateTime(startDate.year + 1, 1, 1);
        return ticketDate.isAfter(firstDayOfMonth) &&
            ticketDate.isBefore(lastDayOfMonth);
      case FilterType.year:
        final firstDayOfYear = DateTime(startDate.year, 1, 1);
        final lastDayOfYear = DateTime(startDate.year + 1, 1, 1);
        return ticketDate.isAfter(firstDayOfYear) &&
            ticketDate.isBefore(lastDayOfYear);
      case FilterType.custom:
        final nextDay = endDate.add(const Duration(days: 1));
        return ticketDate.isAfter(startDate) && ticketDate.isBefore(nextDay);
    }
  }).toList();

  tickets.sort((a, b) {
    DateTime dateA, dateB;
    final ticketDataA = a.data() as Map<String, dynamic>;
    final ticketDataB = b.data() as Map<String, dynamic>;

    if (ticketDataA.containsKey('date') && ticketDataA['date'] is String) {
      dateA = DateFormat('dd.MM.yyyy HH:mm').parse(ticketDataA['date']);
    } else if (ticketDataA.containsKey('createdAt') &&
        ticketDataA['createdAt'] is Timestamp) {
      dateA = (ticketDataA['createdAt'] as Timestamp).toDate();
    } else {
      dateA = DateTime(1970);
    }

    if (ticketDataB.containsKey('date') && ticketDataB['date'] is String) {
      dateB = DateFormat('dd.MM.yyyy HH:mm').parse(ticketDataB['date']);
    } else if (ticketDataB.containsKey('createdAt') &&
        ticketDataB['createdAt'] is Timestamp) {
      dateB = (ticketDataB['createdAt'] as Timestamp).toDate();
    } else {
      dateB = DateTime(1970);
    }

    return dateB.compareTo(dateA);
  });

  return tickets;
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
        final price = double.tryParse(ticket['price']?.toString() ?? '0') ?? 0;
        final carType = ticket['carType']?.toString() ?? 'Unknown';
        totalIncome += price;

        if (!carTypeStats.containsKey(carType)) {
          carTypeStats[carType] = {'count': 0, 'totalPrice': 0.0};
        }
        carTypeStats[carType]!['count'] += 1;
        carTypeStats[carType]!['totalPrice'] += price;

        final ticketData = ticket.data() as Map<String, dynamic>;
        DateTime date;
        if (ticketData.containsKey('date') && ticketData['date'] is String) {
          try {
            date = DateFormat('dd.MM.yyyy HH:mm').parse(ticketData['date']);
          } catch (e) {
            print('Error parsing date for daily income: ${ticketData['date']}');
            continue;
          }
        } else if (ticketData.containsKey('createdAt') &&
            ticketData['createdAt'] is Timestamp) {
          date = (ticketData['createdAt'] as Timestamp).toDate();
        } else {
          print('No valid date field for daily income in ticket ${ticket.id}');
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

      final avgIncome =
          dailyIncome.isEmpty ? 0.0 : totalIncome / dailyIncome.length;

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

class Incomereport extends ConsumerWidget {
  const Incomereport({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    initializeDateFormatting('lo_LA');

    final filterType = ref.watch(filterTypeProvider);
    final startDate = ref.watch(startDateProvider);
    final endDate = ref.watch(endDateProvider);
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
        periodTitle =
            '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}';
        break;
    }

    final ticketsAsync = ref.watch(filteredTicketsProvider);
    final summary = ref.watch(summaryDataProvider);

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color.fromARGB(255, 37, 16, 232),
                Color.fromARGB(255, 30, 7, 236)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: const Text(
          'ລາຍງານການອອກປີ້',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print, color: Colors.white),
            onPressed: () => _showPrintOptions(
                context, ref, ticketsAsync, summary, periodTitle),
          ),
        ],
      ),
      body: Container(
        color: Colors.grey[100],
        child: Column(
          children: [
            buildFilterControls(context, ref),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              color: Color(0xFF1E88E5)),
                          const SizedBox(width: 12.0),
                          Text(
                            periodTitle,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E88E5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selectedCarType != null &&
                        (summary['totalIncome'] as num) > 0)
                      buildSummaryCard(
                          context, summary, currencyFormat, dateFormat, selectedCarType),
                    buildCarTypeStats(context, summary, currencyFormat, ref),
                    ticketsAsync.when(
                      data: (tickets) {
                        final filteredTickets = selectedCarType != null &&
                                selectedCarType != 'ທັງໝົດ'
                            ? tickets
                                .where((ticket) =>
                                    ticket['carType']?.toString() ==
                                    selectedCarType)
                                .toList()
                            : tickets;
                        return filteredTickets.isEmpty
                            ? const Padding(
                                padding: EdgeInsets.all(20.0),
                                child: Text(
                                  'ບໍ່ມີຂໍ້ມູນໃນຊ່ວງເວລາທີ່ເລືອກ',
                                  style: TextStyle(fontSize: 16, color: Colors.grey),
                                ),
                              )
                            : buildTicketList(filteredTickets, currencyFormat);
                      },
                      loading: () => const Center(
                          child:
                              CircularProgressIndicator(color: Color(0xFF1E88E5))),
                      error: (error, stack) => Center(
                        child: Text('ເກີດຂໍ້ຜິດພາດ: $error',
                            style: const TextStyle(color: Colors.red)),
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

  Widget buildFilterControls(BuildContext context, WidgetRef ref) {
    final filterType = ref.watch(filterTypeProvider);
    final startDate = ref.watch(startDateProvider);
    final endDate = ref.watch(endDateProvider);
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Card(
      margin: const EdgeInsets.all(16.0),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ເລືອກຊ່ວງເວລາ',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 16.0),
            DropdownButtonFormField<FilterType>(
              value: filterType,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              items: FilterType.values
                  .map((type) => DropdownMenuItem(
                        value: type,
                        child: Text({
                          FilterType.day: 'ວັນ',
                          FilterType.month: 'ເດືອນ',
                          FilterType.year: 'ປີ',
                          FilterType.custom: 'ກຳນົດເອງ',
                        }[type]!),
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
              _buildDateSelector(
                  context,
                  ref,
                  'ເດືອນ: ${DateFormat('MMMM yyyy').format(startDate)}',
                  startDate, (pickedDate) {
                final firstDayOfMonth =
                    DateTime(pickedDate.year, pickedDate.month, 1);
                ref.read(startDateProvider.notifier).state = firstDayOfMonth;
                final lastDayOfMonth = (pickedDate.month < 12)
                    ? DateTime(pickedDate.year, pickedDate.month + 1, 0)
                    : DateTime(pickedDate.year + 1, 1, 0);
                ref.read(endDateProvider.notifier).state = lastDayOfMonth;
              }, mode: DatePickerMode.year),
            if (filterType == FilterType.year)
              _buildDateSelector(context, ref, 'ປີ: ${startDate.year}', startDate,
                  (pickedDate) {
                final firstDayOfYear = DateTime(pickedDate.year, 1, 1);
                ref.read(startDateProvider.notifier).state = firstDayOfYear;
                final lastDayOfYear = DateTime(pickedDate.year, 12, 31);
                ref.read(endDateProvider.notifier).state = lastDayOfYear;
              }, mode: DatePickerMode.year),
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
                  const SizedBox(width: 3),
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

  Widget _buildDateSelector(
    BuildContext context,
    WidgetRef ref,
    String label,
    DateTime initialDate,
    Function(DateTime) onDateSelected, {
    DatePickerMode mode = DatePickerMode.day,
  }) {
    return GestureDetector(
      onTap: () async {
        final pickedDate = await showDatePicker(
          context: context,
          initialDate: initialDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          initialDatePickerMode: mode,
          builder: (context, child) => Theme(
            data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFF1E88E5),
                onPrimary: Colors.white,
              ),
            ),
            child: child!,
          ),
        );
        if (pickedDate != null) onDateSelected(pickedDate);
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(5),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 5,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(fontSize: 14, color: Color(0xFF1E88E5))),
            const Icon(Icons.calendar_today,
                size: 15, color: Color(0xFF1E88E5)),
          ],
        ),
      ),
    );
  }

  Widget buildSummaryCard(BuildContext context, Map summary,
      NumberFormat currencyFormat, DateFormat dateFormat, String selectedCarType) {
    final carTypeStats = summary['carTypeStats'] as Map<String, Map<String, dynamic>>;
    final isAllSelected = selectedCarType == 'ທັງໝົດ';
    final totalIncome = isAllSelected
        ? summary['totalIncome'] as double
        : (carTypeStats[selectedCarType]?['totalPrice'] ?? 0.0) as double;
    final ticketCount = isAllSelected
        ? summary['ticketCount'] as int
        : (carTypeStats[selectedCarType]?['count'] ?? 0) as int;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ສະຫຼຸບລາຍຮັບ: $selectedCarType',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 16),
            _buildSummaryRow(
                'ລາຍຮັບທັງໝົດ:',
                '${currencyFormat.format(totalIncome)} ກີບ',
                Colors.green),
            const SizedBox(height: 12),
            _buildSummaryRow(
              'ຈຳນວນປີ້:',
              '$ticketCount ໃບ',
              Colors.blue,
            ),
            if (isAllSelected) ...[
              const SizedBox(height: 12),
              _buildSummaryRow(
                'ຈຳນວນປະເພດລົດ:',
                '${summary['totalCarTypeCount']} ປະເພດ',
                Colors.blue,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 16)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: valueColor,
            fontSize: 16,
          ),
          textAlign: TextAlign.right,
        ),
      ],
    );
  }

  Widget buildCarTypeStats(
      BuildContext context, Map summary, NumberFormat currencyFormat, WidgetRef ref) {
    final carTypeStats = summary['carTypeStats'] as Map<String, Map<String, dynamic>>;
    if (carTypeStats.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ສະຖິຕິຕາມປະເພດລົດ',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E88E5),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButton<String>(
              value: ref.watch(selectedCarTypeProvider),
              hint: const Text('ເລືອກປະເພດລົດ'),
              isExpanded: true,
              items: [
                const DropdownMenuItem<String>(
                  value: 'ທັງໝົດ',
                  child: Text('ທັງໝົດ'),
                ),
                ...carTypeStats.keys
                    .map((carType) => DropdownMenuItem<String>(
                          value: carType,
                          child: Text(carType),
                        ))
                    .toList(),
              ],
              onChanged: (selected) {
                ref.read(selectedCarTypeProvider.notifier).state = selected;
              },
            ),
            const SizedBox(height: 16),
            Consumer(
              builder: (context, ref, _) {
                final selected = ref.watch(selectedCarTypeProvider);
                final entries = selected == null || selected == 'ທັງໝົດ'
                    ? carTypeStats.entries
                    : carTypeStats.entries.where((e) => e.key == selected);
                return Column(
                  children: entries
                      .map((entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.key,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      '${entry.value['count']} ຄັນ/ໃບ',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.blue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Text(
                                      '${currencyFormat.format(entry.value['totalPrice'])} ກີບ',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildTicketList(
      List<QueryDocumentSnapshot> tickets, NumberFormat currencyFormat) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      itemCount: tickets.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final ticket = tickets[index];
        final carType = ticket['carType']?.toString() ?? 'N/A';
        final price = ticket['price']?.toString() ?? '0';
        final ticketData = ticket.data() as Map<String, dynamic>;
        final dateField = ticketData.containsKey('date')
            ? ticketData['date']
            : (ticketData.containsKey('createdAt')
                ? ticketData['createdAt']
                : null);
        final formattedDate = formatDate(dateField);
        final isRead = ticketData.containsKey('isRead')
            ? ticketData['isRead'] as bool? ?? false
            : false;

        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isRead ? Colors.blue[800] : Colors.blue[600],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.confirmation_num,
                  color: Colors.white, size: 24),
            ),
            title: Text(
              'ປະເພດລົດ: $carType',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isRead ? Colors.black87 : Colors.blue[700],
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ວັນທີ: $formattedDate',
                  style:
                      TextStyle(color: isRead ? Colors.grey[600] : Colors.blue[600]),
                ),
              ],
            ),
            trailing: Text(
              '${currencyFormat.format(double.tryParse(price) ?? 0)} ກີບ',
              style: TextStyle(
                color: isRead ? Colors.red[700] : Colors.green[700],
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        );
      },
    );
  }

  String formatDate(dynamic dateData) {
    try {
      if (dateData == null) {
        return 'N/A';
      }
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
      print('Error formatting date: $e');
      return 'N/A';
    }
  }

  void _showPrintOptions(
      BuildContext context,
      WidgetRef ref,
      AsyncValue<List<QueryDocumentSnapshot>> ticketsAsync,
      Map<String, dynamic> summary,
      String periodTitle) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('ເລືອກປະເພດການພິມ'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('ພິມລາຍງານທັງໝົດ'),
              onTap: () {
                Navigator.pop(context);
                ticketsAsync.maybeWhen(
                  data: (tickets) => _printReport(
                      context, tickets, summary, periodTitle, false, ref),
                  orElse: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ')),
                  ),
                );
              },
            ),
            ListTile(
              title: const Text('ພິມສະຖິຕິຕາມປະເພດລົດ'),
              onTap: () {
                Navigator.pop(context);
                ticketsAsync.maybeWhen(
                  data: (tickets) => _printReport(
                      context, tickets, summary, periodTitle, true, ref),
                  orElse: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('ກຳລັງໂຫລດຂໍ້ມູນ, ກະລຸນາລໍຖ້າ')),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ຍົກເລີກ', style: TextStyle(color: Color(0xFF1E88E5))),
          ),
        ],
      ),
    );
  }

  Future<void> _printReport(
    BuildContext context,
    List<QueryDocumentSnapshot> tickets,
    Map<String, dynamic> summary,
    String periodTitle,
    bool carTypeOnly,
    WidgetRef ref,
  ) async {
    final pdf = pw.Document();

    final fontDataPhetsarath =
        await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
    final fontDataNotoSans =
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final phetsarathFont = pw.Font.ttf(fontDataPhetsarath);
    final notoSansFont = pw.Font.ttf(fontDataNotoSans);
    final logoImage = await rootBundle.load('images/logoreport.jpg');
    final logo = pw.MemoryImage(logoImage.buffer.asUint8List());

    pw.Font getFontForText(String text) =>
        RegExp(r'[\u0E80-\u0EFF]').hasMatch(text)
            ? phetsarathFont
            : notoSansFont;

    final dateFormat = DateFormat('dd/MM/yyyy HH:mm', 'lo_LA');
    final currencyFormat = NumberFormat('#,###', 'en_US');

    final selectedCarType = ref.read(selectedCarTypeProvider);
    final filteredTickets = selectedCarType != null &&
            selectedCarType != 'ທັງໝົດ'
        ? tickets
            .where((ticket) => ticket['carType']?.toString() == selectedCarType)
            .toList()
        : tickets;

    Map<String, dynamic> filteredSummary = summary;
    if (selectedCarType != null && selectedCarType != 'ທັງໝົດ') {
      final carTypeStats = summary['carTypeStats'] as Map<String, Map<String, dynamic>>;
      final carTypeData = carTypeStats[selectedCarType] ?? {'count': 0, 'totalPrice': 0.0};
      filteredSummary = {
        ...summary,
        'totalIncome': carTypeData['totalPrice'],
        'ticketCount': carTypeData['count'],
        'carTypeStats': {selectedCarType: carTypeData},
        'totalCarTypeCount': 1,
      };
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context context) => [
          pw.Center(child: pw.Image(logo, width: 150)),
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
              carTypeOnly ? 'ສະຖິຕິຕາມປະເພດລົດ' : 'ລາຍງານລາຍຮັບການອອກປີ້',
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
              selectedCarType != null ? '$periodTitle ($selectedCarType)' : periodTitle,
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                font: getFontForText(periodTitle),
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
                    pw.Text('ລາຍຮັບທັງໝົດ:',
                        style: pw.TextStyle(fontSize: 12, font: phetsarathFont)),
                    pw.Text(
                      '${currencyFormat.format(filteredSummary['totalIncome'])} ກີບ',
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
                    pw.Text('ປີ້ທັງໝົດ:',
                        style: pw.TextStyle(fontSize: 12, font: phetsarathFont)),
                    pw.Text(
                      '${filteredSummary['ticketCount']} ໃບ',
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
                    pw.Text('ຈຳນວນປະເພດລົດ:',
                        style: pw.TextStyle(fontSize: 12, font: phetsarathFont)),
                    pw.Text(
                      '${filteredSummary['totalCarTypeCount']} ປະເພດ',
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
                ...(filteredSummary['carTypeStats']
                        as Map<String, Map<String, dynamic>>)
                    .entries
                    .map((entry) => pw.TableRow(
                          children: [
                            _buildTableCell(entry.key, phetsarathFont),
                            _buildTableCell(
                                entry.value['count'].toString(), notoSansFont,
                                align: pw.TextAlign.right),
                            _buildTableCell(
                                currencyFormat
                                    .format(entry.value['totalPrice']),
                                notoSansFont,
                                align: pw.TextAlign.right),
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
                2: const pw.FlexColumnWidth(3),
                3: const pw.FlexColumnWidth(2),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    _buildTableCell('ລຳດັບ', phetsarathFont, isHeader: true),
                    _buildTableCell('ປະເພດລົດ', phetsarathFont, isHeader: true),
                    _buildTableCell('ວັນທີເດືອນປີ', phetsarathFont,
                        isHeader: true),
                    _buildTableCell('ລາຄາ(ກີບ)', phetsarathFont,
                        isHeader: true, align: pw.TextAlign.right),
                  ],
                ),
                ...filteredTickets.asMap().entries.map((entry) {
                  final i = entry.key;
                  final ticket = entry.value;
                  final carType = ticket['carType']?.toString() ?? 'N/A';
                  final price =
                      double.tryParse(ticket['price']?.toString() ?? '0') ?? 0;
                  final ticketData = ticket.data() as Map<String, dynamic>;
                  final dateField = ticketData.containsKey('date')
                      ? ticketData['date']
                      : (ticketData.containsKey('createdAt')
                          ? ticketData['createdAt']
                          : null);
                  final formattedDate = formatDate(dateField);

                  return pw.TableRow(
                    children: [
                      _buildTableCell('${i + 1}', phetsarathFont),
                      _buildTableCell(carType, phetsarathFont),
                      _buildTableCell(formattedDate, phetsarathFont),
                      _buildTableCell(
                          currencyFormat.format(price), notoSansFont,
                          align: pw.TextAlign.right),
                    ],
                  );
                }),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'ຈຳນວນປີ້ທັງໝົດ: ${filteredTickets.length} ໃບ, ລາຍຮັບທັງໝົດ: ${currencyFormat.format(filteredSummary['totalIncome'])} ກີບ',
                style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
              ),
            ),
          ],
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name:
          'ticket_report_${carTypeOnly ? 'car_type_' : ''}${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
    );
  }

  pw.Widget _buildTableCell(String text, pw.Font font,
      {bool isHeader = false, pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: 12,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
        textAlign: align,
      ),
    );
  }
}