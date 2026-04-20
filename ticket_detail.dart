import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_printer/flutter_bluetooth_printer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Provider for TicketNotificationNotifier
final ticketNotificationProvider =
    StateNotifierProvider<TicketNotificationNotifier, List<TicketNotification>>(
  (ref) => TicketNotificationNotifier(),
);

// Provider for current user info
final currentUserProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

// TicketNotification Model
class TicketNotification {
  final String id;
  final String carType;
  final String ticketId;
  final double price;
  final int ticketCount;
  final DateTime timestamp;
  bool isRead;

  TicketNotification({
    required this.id,
    required this.carType,
    required this.ticketId,
    required this.price,
    required this.ticketCount,
    required this.timestamp,
    this.isRead = false,
  });
}

// TicketNotificationNotifier
class TicketNotificationNotifier
    extends StateNotifier<List<TicketNotification>> {
  TicketNotificationNotifier() : super([]) {
    _loadInitialNotifications();
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _loadInitialNotifications() async {
    try {
      final querySnapshot = await _firestore
          .collection('tb_ticket')
          .where('isRead', isEqualTo: false)
          .get();
      state = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return TicketNotification(
          id: doc.id,
          carType: data['carType']?.toString() ?? 'Unknown',
          ticketId: data['ticketId']?.toString() ?? 'N/A',
          price: (data['price'] as num?)?.toDouble() ?? 0.0,
          ticketCount: (data['ticketCount'] as num?)?.toInt() ?? 1,
          timestamp:
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isRead: data['isRead'] as bool? ?? false,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error loading notifications: $e');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final batch = _firestore.batch();
      for (final notification in state) {
        batch.update(_firestore.collection('tb_ticket').doc(notification.id), {
          'isRead': true,
        });
      }
      await batch.commit();
      state = [];
    } catch (e) {
      debugPrint('Error marking all as read: $e');
    }
  }

  void addNotification(TicketNotification newNotification) {
    state = [newNotification, ...state];
  }
}

class TicketDetail extends ConsumerStatefulWidget {
  final String carNo;
  final String carType;
  final double price;
  final int ticketCount;

  const TicketDetail({
    Key? key,
    required this.carNo,
    required this.carType,
    required this.price,
    required this.ticketCount,
  }) : super(key: key);

  @override
  ConsumerState<TicketDetail> createState() => _TicketDetailState();
}

class _TicketDetailState extends ConsumerState<TicketDetail> {
  ReceiptController? controller;
  bool _isConnected = false;
  String? _printerAddress;
  String _selectedConnectionType = 'Bluetooth';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String ticketId = '';
  String? selectedPrinterAddress;
  String? _connectedPrinterName;
  bool _isPrinting = false;
  String? employeeName;
  String? licensePlate;

  // Paper size selection - default to 58mm
  String _selectedPaperSize = 'mm58';
  final List<String> _paperSizes = ['mm58', 'mm80'];

  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    debugPrint('TicketDetail: Initializing _TicketDetailState...');
    _loadSelectedPrinter();
    _loadSelectedPaperSize();
    _fetchEmployeeData();
  }

  @override
  void dispose() {
    debugPrint('TicketDetail: Disposing _TicketDetailState...');
    _isDisposed = true;
    controller?.dispose();
    super.dispose();
  }

  Future<void> _loadSelectedPaperSize() async {
    debugPrint('TicketDetail: Loading selected paper size...');
    if (_isDisposed) return;
    final prefs = await SharedPreferences.getInstance();
    if (_isDisposed) return;
    if (!mounted) return;
    setState(() {
      _selectedPaperSize = prefs.getString('selectedPaperSize') ?? 'mm58';
    });
    debugPrint('TicketDetail: Loaded paper size: $_selectedPaperSize');
  }

  Future<void> _saveSelectedPaperSize() async {
    debugPrint('TicketDetail: Saving selected paper size: $_selectedPaperSize');
    if (_isDisposed) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedPaperSize', _selectedPaperSize);
  }

  Future<void> _fetchEmployeeData() async {
    debugPrint('TicketDetail: Fetching employee data...');
    if (_isDisposed) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await _firestore
            .collection('tb_empuser')
            .where('uid', isEqualTo: user.uid)
            .limit(1)
            .get();
        if (_isDisposed) return;
        if (doc.docs.isNotEmpty && mounted) {
          final data = doc.docs.first.data();
          setState(() {
            employeeName = data['_username'] as String? ?? 'Unknown';
            licensePlate = data['licenseplate'] as String? ?? 'ຫຼາກຫຼາຍ';
          });
        } else if (mounted) {
          setState(() {
            employeeName = 'Unknown';
            licensePlate = 'ຫຼາກຫຼາຍ';
          });
        }
      } catch (e) {
        debugPrint('TicketDetail: Error fetching employee data: $e');
        if (_isDisposed) return;
        if (mounted) {
          setState(() {
            employeeName = 'Unknown';
            licensePlate = 'ຫຼາກຫຼາຍ';
          });
        }
      }
    }
  }

  String _generateTicketId(int index) {
    final now = DateTime.now();
    return 'MB${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}$index';
  }

  String _formatCurrency(double amount) {
    return '${NumberFormat('#,###').format(amount)} ກີບ';
  }

  String _getFormattedDateTime() {
    return DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());
  }

  Future<void> _loadSelectedPrinter() async {
    debugPrint('TicketDetail: Loading selected printer...');
    if (_isDisposed) return;
    final prefs = await SharedPreferences.getInstance();
    if (_isDisposed) return;
    if (!mounted) return;
    setState(() {
      selectedPrinterAddress = prefs.getString('selectedPrinterAddress');
      _connectedPrinterName = prefs.getString('connectedPrinterName');
      if (selectedPrinterAddress != null) {
        _isConnected = true;
        _printerAddress = selectedPrinterAddress;
      } else {
        _isConnected = false;
        _printerAddress = null;
      }
    });
  }

  Future<void> _saveTicketToFirestore(String ticketId) async {
    debugPrint('TicketDetail: Saving ticket to Firestore: $ticketId...');
    if (_isDisposed) return;
    try {
      await _firestore.collection('tb_ticket').doc(ticketId).set({
        'ticketId': ticketId,
        'carType': widget.carType,
        'price': widget.price,
        'ticketCount': widget.ticketCount,
        'licensePlate': licensePlate ?? 'ຫຼາກຫຼາຍ',
        'employeeName': employeeName ?? 'Unknown',
        'date': _getFormattedDateTime(),
        'priceLAK': widget.price,
        'createdAt': FieldValue.serverTimestamp(),
        'isRead': false,
      });
      if (_isDisposed) return;
      debugPrint("TicketDetail: Ticket saved to Firestore: $ticketId");
    } catch (e) {
      debugPrint("TicketDetail: Error saving ticket to Firestore: $e");
      if (_isDisposed) return;
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error saving ticket: $e')));
      }
    }
  }

  Future<void> _connectPrinter() async {
    debugPrint('TicketDetail: Connecting to printer...');
    if (_isDisposed) return;
    try {
      String? address;
      String? printerName;
      if (_selectedConnectionType == 'Bluetooth') {
        final device = await FlutterBluetoothPrinter.selectDevice(context);
        if (_isDisposed) return;
        address = device?.address;
        printerName = device?.name;
      } else if (_selectedConnectionType == 'USB') {
        address = 'USB_PRINTER_ADDRESS';
        printerName = 'USB Printer';
      }
      if (address != null && mounted) {
        setState(() {
          _isConnected = true;
          _printerAddress = address;
          _connectedPrinterName = printerName;
        });
        final prefs = await SharedPreferences.getInstance();
        if (_isDisposed) return;
        await prefs.setString('selectedPrinterAddress', address);
        await prefs.setString('connectedPrinterName', printerName ?? 'Unknown Printer');
        await prefs.setString('selectedPaperSize', _selectedPaperSize);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Printer connected: ${printerName ?? "Unknown Printer"}')),
          );
        }
      } else if (mounted) {
        debugPrint("TicketDetail: Failed to select a printer");
        setState(() {
          _isConnected = false;
          _printerAddress = null;
          _connectedPrinterName = null;
        });
      }
    } catch (e) {
      debugPrint("TicketDetail: Error connecting to printer: $e");
      if (_isDisposed) return;
      if (mounted) {
        setState(() {
          _isConnected = false;
          _printerAddress = null;
          _connectedPrinterName = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error connecting to printer: $e')),
        );
      }
    }
  }

  Future<void> _printBill() async {
    debugPrint('TicketDetail: Printing ${widget.ticketCount} tickets with paper size: $_selectedPaperSize');
    if (_isDisposed) return;
    if (!_isConnected || _printerAddress == null) {
      _showPrinterNotConnectedAlert();
      return;
    }
    if (controller == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Printer controller not initialized')),
        );
      }
      return;
    }
    try {
      if (mounted) {
        setState(() {
          _isPrinting = true;
        });
      }
      for (int i = 0; i < widget.ticketCount; i++) {
        if (_isDisposed) return;
        ticketId = _generateTicketId(i);
        await controller!.print(
          address: _printerAddress!,
          keepConnected: true,
          addFeeds: 6,
        );
        debugPrint("TicketDetail: Printing ticket $ticketId successful with addFeeds: 6");
        await _saveTicketToFirestore(ticketId);
        if (_isDisposed) return;
        final newNotification = TicketNotification(
          id: ticketId,
          carType: widget.carType,
          ticketId: ticketId,
          price: widget.price,
          ticketCount: widget.ticketCount,
          timestamp: DateTime.now(),
          isRead: false,
        );
        ref.read(ticketNotificationProvider.notifier).addNotification(newNotification);
      }
      if (mounted) {
        setState(() {
          _isPrinting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Printed ${widget.ticketCount} tickets successfully')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("TicketDetail: Printing failed: $e");
      if (_isDisposed) return;
      if (mounted) {
        setState(() {
          _isPrinting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Printing failed: $e')));
      }
    }
  }

  void _showPrinterNotConnectedAlert() {
    debugPrint('TicketDetail: Showing printer not connected alert...');
    if (_isDisposed) return;
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Printer Not Connected'),
        content: const Text('Please connect to a printer before printing.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _connectPrinter();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            child: const Text('Connect Printer'),
          ),
        ],
      ),
    );
  }

  // Helper methods for responsive font sizes based on paper size
  double _getHeaderFontSize() {
    return _selectedPaperSize == 'mm80' ? 40.0 : 30.0;
  }

  double _getLocationFontSize() {
    return _selectedPaperSize == 'mm80' ? 30.0 : 28.0;
  }

  double _getDateFontSize() {
    return _selectedPaperSize == 'mm80' ? 25.0 : 22.0;
  }

  double _getRouteFontSize() {
    return _selectedPaperSize == 'mm80' ? 30.0 : 28.0;
  }

  double _getServiceFontSize() {
    return _selectedPaperSize == 'mm80' ? 30.0 : 28.0;
  }

  double _getPriceFontSize() {
    return _selectedPaperSize == 'mm80' ? 30.0 : 28.0;
  }

  double _getTableLabelFontSize() {
    return _selectedPaperSize == 'mm80' ? 30.0 : 25.0;
  }

  double _getTableValueFontSize() {
    return _selectedPaperSize == 'mm80' ? 32.0 : 27.0;
  }

  double _getFooterFontSize() {
    return _selectedPaperSize == 'mm80' ? 25.0 : 19.0;
  }

  double _getPadding() {
    return _selectedPaperSize == 'mm80' ? 16.0 : 9.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 49, 24, 241),
        title: const Text(
          'ໜ້າອອກປີ້',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedPaperSize,
                onChanged: (String? newValue) {
                  if (mounted && newValue != null) {
                    setState(() {
                      _selectedPaperSize = newValue;
                    });
                    _saveSelectedPaperSize();
                    if (controller != null) {
                      controller!.paperSize = _selectedPaperSize == 'mm80'
                          ? PaperSize.mm80
                          : PaperSize.mm58;
                    }
                    debugPrint('TicketDetail: Paper size changed to: $_selectedPaperSize');
                  }
                },
                items: _paperSizes.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(
                      value.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList(),
                dropdownColor: const Color.fromARGB(255, 49, 24, 241),
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
      body: Receipt(
        builder: (context) => LayoutBuilder(
          builder: (context, constraints) {
            double padding = _getPadding();
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: padding),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    _buildDetailsSection(),
                    _buildPriceSection(),
                    _buildFooter(),
                  ],
                ),
              ),
            );
          },
        ),
        onInitialized: (controller) {
          controller.paperSize = _selectedPaperSize == 'mm80'
              ? PaperSize.mm80
              : PaperSize.mm58;
          this.controller = controller;
          debugPrint('TicketDetail: Receipt controller initialized with paper size: $_selectedPaperSize');
        },
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const SizedBox(height: 2),
        Center(
          child: Text(
            'ໃບຮັບເງີນ',
            style: TextStyle(
              fontSize: _getHeaderFontSize(),
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 15),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'ແຂວງຫຼວງພະບາງ\nພະແນກ ຍ.ທ.ຂ\nສະມາຄົມເຮືອຂົນສົງ',
              style: TextStyle(fontSize: _getLocationFontSize(), color: Colors.black),
            ),
            const SizedBox(height: 5),
            const Divider(thickness: 1, color: Colors.black),
            Text(
              'ວັນທີ່ອອກປີ້: ${_getFormattedDateTime()}',
              style: TextStyle(fontSize: _getDateFontSize(), color: Colors.black),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(thickness: 1, color: Colors.black),
      ],
    );
  }

  Widget _buildDetailsSection() {
    return Column(
      children: [
        const SizedBox(height: 2),
        Center(
          child: Text(
            'ຫຼວງພະບາງ-ຊຽງແມນ',
            style: TextStyle(
              fontSize: _getRouteFontSize(),
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: Text(
            'ຄ່າຂ້າມລົດດ້ວຍເຮືອບັກ',
            style: TextStyle(
              fontSize: _getServiceFontSize(),
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Table(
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
            _buildTableRow('ທະບຽນເຮືອ', licensePlate ?? 'Loading...'),
            _buildTableRow('ປະເພດລົດ', widget.carType),
            _buildTableRow('ຜູ້ອອກປີ້', employeeName ?? 'Loading...'),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(thickness: 1, color: Colors.black),
      ],
    );
  }

  TableRow _buildTableRow(String label, String value, {bool isBold = false}) {
    return TableRow(
      children: [
        Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: _getTableLabelFontSize(),
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            ':',
            style: TextStyle(
              fontSize: _getTableLabelFontSize(),
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            value,
            style: TextStyle(
              fontSize: _getTableValueFontSize(),
              color: Colors.black,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceSection() {
    return Column(
      children: [
        Center(
          child: Text(
            'ລາຄາ:',
            style: TextStyle(
              fontSize: _getPriceFontSize(),
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Table(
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
            _buildTableRow('ຈຳນວນເງີນ', _formatCurrency(widget.price), isBold: true),
          ],
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Text(
              '(ຂໍໃຫ້ທ່ານເດີນທາງດ້ວຍຄວາມປອດໄພ)',
              style: TextStyle(
                fontSize: _getFooterFontSize(),
                color: Colors.black,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ),
        const Text('\n\n\n\n\n', style: TextStyle(fontSize: 10)),
        SizedBox(height: _selectedPaperSize == 'mm80' ? 6 : 25),
      ],
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _isConnected
                    ? Container(
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.green),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.print, color: Colors.green, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Connected to: ${_connectedPrinterName ?? "Unknown Printer"}',
                                style: const TextStyle(color: Colors.green),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            InkWell(
                              onTap: _connectPrinter,
                              child: const Text(
                                'ປ່ຽນ',
                                style: TextStyle(
                                  color: Colors.blue,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 100,
                                minHeight: 50,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Colors.blue.shade100, Colors.blue.shade50],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.blue.shade300),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.1),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedConnectionType,
                                  onChanged: (String? newValue) {
                                    if (mounted && newValue != null) {
                                      setState(() {
                                        _selectedConnectionType = newValue;
                                      });
                                    }
                                  },
                                  items: <String>['Bluetooth', 'USB']
                                      .map<DropdownMenuItem<String>>((String value) {
                                    return DropdownMenuItem<String>(
                                      value: value,
                                      child: Row(
                                        children: [
                                          Icon(
                                            value == 'Bluetooth' ? Icons.bluetooth : Icons.usb,
                                            color: Colors.blue,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            value,
                                            style: const TextStyle(fontSize: 18),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                  style: const TextStyle(fontSize: 18, color: Colors.black),
                                  dropdownColor: Colors.white,
                                  icon: const Icon(Icons.arrow_drop_down, color: Colors.blue),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _connectPrinter,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color.fromARGB(255, 35, 11, 250),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                              icon: const Icon(Icons.link, size: 18),
                              label: const Text('Connect Printer', style: TextStyle(color: Colors.white)),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          ElevatedButton.icon(
            onPressed: (_isConnected && !_isPrinting) ? _printBill : null,
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color.fromARGB(255, 15, 19, 234),
              disabledBackgroundColor: Colors.grey,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              minimumSize: const Size(double.infinity, 50),
            ),
            icon: _isPrinting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.print, size: 24),
            label: Text(
              _isPrinting
                  ? 'ພິມບິນ...'
                  : 'ພິມບິນ ${widget.ticketCount} ໃບ',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}