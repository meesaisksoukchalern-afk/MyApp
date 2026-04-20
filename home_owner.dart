import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ticket_app/components/incomereport.dart';
import 'package:ticket_app/components/owner_history.dart';
import 'package:ticket_app/components/report_queue.dart';
import 'package:ticket_app/components/user_emp.dart';
import 'package:ticket_app/pages/employee.dart';

// Ticket Notification Class
class TicketNotification {
  final String id;
  final String type;
  final String ticketNumber;
  final double price;
  final DateTime timestamp;
  bool isRead;

  TicketNotification({
    required this.id,
    required this.type,
    required this.ticketNumber,
    required this.price,
    required this.timestamp,
    this.isRead = false,
  });
}

// Ticket Notification Notifier
class TicketNotificationNotifier
    extends StateNotifier<List<TicketNotification>> {
  TicketNotificationNotifier() : super([]) {
    _listenToNotifications();
  }

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _subscription;

  void _listenToNotifications() {
    try {
      _subscription = _firestore
          .collection('tb_ticket')
          .where('isRead', isEqualTo: false)
          .snapshots()
          .listen(
            (querySnapshot) {
              state = querySnapshot.docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return TicketNotification(
                  id: doc.id,
                  type: data['carType']?.toString() ?? 'Unknown',
                  ticketNumber: data['ticketId']?.toString() ?? 'N/A',
                  price: (data['price'] as num?)?.toDouble() ?? 0.0,
                  timestamp:
                      (data['createdAt'] as Timestamp?)?.toDate() ??
                      DateTime.now(),
                  isRead:
                      data.containsKey('isRead')
                          ? data['isRead'] as bool? ?? false
                          : false,
                );
              }).toList();
            },
            onError: (e) {
              print('Error listening to notifications: $e');
            },
          );
    } catch (e) {
      print('Error setting up notification listener: $e');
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
    } catch (e) {
      print('Error marking all as read: $e');
    }
  }

  void addNotification(TicketNotification newNotification) {
    state = [newNotification, ...state];
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

// Providers
final ticketNotificationsProvider =
    StateNotifierProvider<TicketNotificationNotifier, List<TicketNotification>>(
      (ref) => TicketNotificationNotifier(),
    );

final balanceVisibilityProvider = StateProvider<bool>((ref) => false);

final employeeProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) {
    return FirebaseFirestore.instance
        .collection("tb_emp")
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => doc.data() as Map<String, dynamic>)
                  .toList(),
        );
  },
);

final userProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((
  ref,
) {
  return FirebaseFirestore.instance
      .collection("tb_empuser")
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
});

final currentUserProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    return Stream.value({});
  }
  return FirebaseFirestore.instance
      .collection("tb_ownerprofile")
      .doc(user.uid)
      .snapshots()
      .map((snapshot) {
        if (!snapshot.exists) {
          return {'_username': 'User', 'image': ''};
        }
        return snapshot.data() ?? {'_username': 'User', 'image': ''};
      });
});

// Ticket Totals Class
class TicketTotals {
  final double allTime;
  final double today;
  final double month;
  final double year;
  final int todayTicketCount;
  final int allTimeTicketCount;

  TicketTotals({
    required this.allTime,
    required this.today,
    required this.month,
    required this.year,
    required this.todayTicketCount,
    required this.allTimeTicketCount,
  });
}

// Ticket Totals Provider
final ticketTotalsProvider = StreamProvider<TicketTotals>((ref) {
  return FirebaseFirestore.instance.collection('tb_ticket').snapshots().map((
    snapshot,
  ) {
    final now = DateTime.now();
    double totalAllTime = 0;
    double totalToday = 0;
    double totalMonth = 0;
    double totalYear = 0;
    int todayTicketCount = 0;
    int allTimeTicketCount = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final price = data['price'] as num?;
      if (price == null) continue;

      final createdAt = data['createdAt'] as Timestamp?;
      if (createdAt == null) continue;

      allTimeTicketCount++;
      totalAllTime += price.toDouble();

      final ticketDate = createdAt.toDate();
      if (ticketDate.year == now.year &&
          ticketDate.month == now.month &&
          ticketDate.day == now.day) {
        totalToday += price.toDouble();
        todayTicketCount++;
      }
      if (ticketDate.year == now.year && ticketDate.month == now.month) {
        totalMonth += price.toDouble();
      }
      if (ticketDate.year == now.year) {
        totalYear += price.toDouble();
      }
    }

    return TicketTotals(
      allTime: totalAllTime,
      today: totalToday,
      month: totalMonth,
      year: totalYear,
      todayTicketCount: todayTicketCount,
      allTimeTicketCount: allTimeTicketCount,
    );
  });
});

// Home_owner Widget
class Home_owner extends ConsumerStatefulWidget {
  const Home_owner({super.key});

  @override
  ConsumerState<Home_owner> createState() => _Home_ownerState();
}

class _Home_ownerState extends ConsumerState<Home_owner> {
  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.fromARGB(255, 27, 16, 230),
              Color.fromARGB(255, 245, 245, 245),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(height: screenHeight * 0.01),
              _buildHeader(),
              SizedBox(height: screenHeight * 0.02),
              _buildBalanceCard(),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(screenWidth * 0.04),
                  child: Column(
                    children: [
                      _buildGridMenu(context),
                      SizedBox(height: screenHeight * 0.015),
                      _buildEmployeeCard(),
                      SizedBox(height: screenHeight * 0.015),
                      _buildUserCard(),
                      SizedBox(height: screenHeight * 0.02),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final notifications = ref.watch(ticketNotificationsProvider);
    final currentUser = ref.watch(currentUserProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.04),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: EdgeInsets.all(screenWidth * 0.03),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(15),
            ),
            child: currentUser.when(
              data: (userData) {
                return Row(
                  children: [
                    CircleAvatar(
                      radius: screenWidth * 0.05,
                      backgroundImage: userData['image']?.isNotEmpty == true
                          ? NetworkImage(userData['image'] as String)
                          : const AssetImage('images/owner.jpg')
                              as ImageProvider,
                    ),
                    SizedBox(width: screenWidth * 0.02),
                    Text(
                      userData['_username']?.isNotEmpty == true
                          ? userData['_username']
                          : 'User',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.04,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                );
              },
              error: (error, stack) {
                print('Error fetching user data: $error');
                return Row(
                  children: [
                    CircleAvatar(
                      radius: screenWidth * 0.05,
                      backgroundImage: const AssetImage('images/owner.jpg'),
                    ),
                    SizedBox(width: screenWidth * 0.02),
                    Text(
                      'User',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.04,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                );
              },
              loading: () => Row(
                children: [
                  CircleAvatar(
                    radius: screenWidth * 0.05,
                    backgroundImage: const AssetImage('images/owner.jpg'),
                  ),
                  SizedBox(width: screenWidth * 0.02),
                  Text(
                    'Loading...',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: screenWidth * 0.04,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Stack(
            children: [
              IconButton(
                icon: Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                  size: screenWidth * 0.07,
                ),
                onPressed: () async {
                  await ref
                      .read(ticketNotificationsProvider.notifier)
                      .markAllAsRead();
                  if (mounted) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const OwnerHistory()),
                    );
                  }
                },
              ),
              if (notifications.isNotEmpty)
                Positioned(
                  right: screenWidth * 0.02,
                  top: screenWidth * 0.02,
                  child: Container(
                    padding: EdgeInsets.all(screenWidth * 0.01),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: BoxConstraints(
                      minWidth: screenWidth * 0.04,
                      minHeight: screenWidth * 0.04,
                    ),
                    child: Text(
                      notifications.length > 99
                          ? '99+'
                          : '${notifications.length}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: screenWidth * 0.025,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard() {
    final isBalanceVisible = ref.watch(balanceVisibilityProvider);
    final totalsAsync = ref.watch(ticketTotalsProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: screenWidth * 0.04),
      padding: EdgeInsets.all(screenWidth * 0.05),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: totalsAsync.when(
        data: (totals) {
          double totalForPie = totals.today + totals.month + totals.year;
          double todayPercent =
              totalForPie > 0 ? (totals.today / totalForPie) * 100 : 0;
          double monthPercent =
              totalForPie > 0 ? (totals.month / totalForPie) * 100 : 0;
          double yearPercent =
              totalForPie > 0 ? (totals.year / totalForPie) * 100 : 0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ລາຍຮັບທັງໝົດ',
                        style: TextStyle(
                          fontSize: screenWidth * 0.04,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.005),
                      Row(
                        children: [
                          Text(
                            isBalanceVisible
                                ? '${NumberFormat("#,###").format(totals.allTime)}'
                                : '*****',
                            style: TextStyle(
                              fontSize: screenWidth * 0.06,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1F2B6C),
                            ),
                          ),
                          SizedBox(width: screenWidth * 0.01),
                          Text(
                            'ກີບ',
                            style: TextStyle(
                              fontSize: screenWidth * 0.045,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[800],
                            ),
                          ),
                          SizedBox(width: screenWidth * 0.01),
                          IconButton(
                            icon: Icon(
                              isBalanceVisible
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: Colors.grey[600],
                              size: screenWidth * 0.05,
                            ),
                            onPressed: () {
                              ref
                                  .read(balanceVisibilityProvider.notifier)
                                  .state = !isBalanceVisible;
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(
                    width: screenWidth * 0.25,
                    height: screenWidth * 0.25,
                    child: PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(
                            color: const Color(0xFF1F2B6C),
                            value: todayPercent,
                            title: '',
                            radius: screenWidth * 0.09,
                            showTitle: false,
                          ),
                          PieChartSectionData(
                            color: const Color(0xFFFFD700),
                            value: monthPercent,
                            title: '',
                            radius: screenWidth * 0.09,
                            showTitle: false,
                          ),
                          PieChartSectionData(
                            color: const Color(0xFF9EB8FF),
                            value: yearPercent,
                            title: '',
                            radius: screenWidth * 0.09,
                            showTitle: false,
                          ),
                        ],
                        sectionsSpace: 2,
                        centerSpaceRadius: screenWidth * 0.06,
                        startDegreeOffset: 270,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: screenHeight * 0.02),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatItem(
                      'ມື້ນີ້',
                      '${NumberFormat("#,###").format(totals.today)} ກີບ',
                      const Color(0xFF1F2B6C),
                      '',
                    ),
                    SizedBox(width: screenWidth * 0.02),
                    _buildStatItem(
                      'ເດືອນນີ້',
                      '${NumberFormat("#,###").format(totals.month)} ກີບ',
                      const Color(0xFFFFD700),
                      '',
                    ),
                    SizedBox(width: screenWidth * 0.02),
                    _buildStatItem(
                      'ປີນີ້',
                      '${NumberFormat("#,###").format(totals.year)} ກີບ',
                      const Color(0xFF9EB8FF),
                      '',
                    ),
                  ],
                ),
              ),
              const Divider(),
              SizedBox(height: screenHeight * 0.015),
              Text(
                'ຈຳນວນປີ້',
                style: TextStyle(
                  fontSize: screenWidth * 0.04,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1F2B6C),
                ),
              ),
              SizedBox(height: screenHeight * 0.01),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildTicketCountItem(
                    'ມື້ນີ້',
                    totals.todayTicketCount.toString(),
                    Icons.confirmation_number_outlined,
                    Colors.blue,
                  ),
                  _buildTicketCountItem(
                    'ທັງໝົດ',
                    totals.allTimeTicketCount.toString(),
                    Icons.confirmation_number,
                    Colors.orange,
                  ),
                ],
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Text("Error: $error"),
      ),
    );
  }

  Widget _buildStatItem(
    String title,
    String value,
    Color color,
    String percentage,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      width: screenWidth * 0.28,
      child: Row(
        children: [
          Container(
            width: screenWidth * 0.03,
            height: screenWidth * 0.03,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: screenWidth * 0.02),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: screenWidth * 0.03,
                    color: Colors.grey[600],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: screenWidth * 0.01),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: screenWidth * 0.035,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  percentage,
                  style: TextStyle(
                    fontSize: screenWidth * 0.03,
                    color: Colors.grey[600],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCountItem(
    String title,
    String count,
    IconData icon,
    Color color,
  ) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      width: screenWidth * 0.40,
      padding: EdgeInsets.symmetric(
        vertical: screenWidth * 0.025,
        horizontal: screenWidth * 0.04,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: screenWidth * 0.06),
          SizedBox(width: screenWidth * 0.03),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: screenWidth * 0.03,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                count,
                style: TextStyle(
                  fontSize: screenWidth * 0.045,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard() {
    final employeeData = ref.watch(employeeProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return employeeData.when(
      data: (employees) {
        int totalEmployees = employees.length;
        int menCount =
            employees
                .where((e) => e['gender']?.toString().trim() == 'ຊາຍ')
                .length;
        int womenCount =
            employees
                .where((e) => e['gender']?.toString().trim() == 'ຍີງ')
                .length;

        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(screenWidth * 0.03),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.people,
                  color: Colors.white,
                  size: screenWidth * 0.06,
                ),
              ),
              SizedBox(width: screenWidth * 0.03),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ຈຳນວນພະນັກງານ',
                      style: TextStyle(
                        fontSize: screenWidth * 0.04,
                        fontWeight: FontWeight.bold,
                        color: const Color.fromARGB(255, 2, 64, 114),
                      ),
                    ),
                    SizedBox(height: screenWidth * 0.01),
                    Text(
                      'ທັງໝົດ: $totalEmployees ຄົນ',
                      style: TextStyle(
                        fontSize: screenWidth * 0.035,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    SizedBox(height: screenWidth * 0.01),
                    Text(
                      'ເພດຊາຍ: $menCount ຄົນ   |   ເພດຍິງ: $womenCount ຄົນ',
                      style: TextStyle(
                        fontSize: screenWidth * 0.035,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => Container(
        width: double.infinity,
        padding: EdgeInsets.all(screenWidth * 0.04),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(screenWidth * 0.03),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Text("Error: $error"),
      ),
    );
  }

  Widget _buildUserCard() {
    final userData = ref.watch(userProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return userData.when(
      data: (users) {
        int totalUsers = users.length;
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(screenWidth * 0.03),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                  size: screenWidth * 0.06,
                ),
              ),
              SizedBox(width: screenWidth * 0.03),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ຈຳນວນຜູ້ໃຊ້ລະບົບ:',
                      style: TextStyle(
                        fontSize: screenWidth * 0.04,
                        fontWeight: FontWeight.bold,
                        color: const Color.fromARGB(255, 2, 64, 114),
                      ),
                    ),
                    SizedBox(height: screenWidth * 0.01),
                    Text(
                      'ທັງໝົດ: $totalUsers ຄົນ',
                      style: TextStyle(
                        fontSize: screenWidth * 0.035,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => Container(
        width: double.infinity,
        padding: EdgeInsets.all(screenWidth * 0.04),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Container(
        width: double.infinity,
        padding: EdgeInsets.all(screenWidth * 0.04),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Text("Error fetching users: $error"),
      ),
    );
  }

  Widget _buildGridMenu(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    List<Map<String, dynamic>> items = [
      {
        'title': 'ພະນັກງານ',
        'icon': Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.blue,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.people,
            color: Colors.white,
            size: screenWidth * 0.07,
          ),
        ),
        'page': const Employee(),
        'color': Colors.white,
      },
      {
        'title': 'ລາຍງານຄິວ',
        'icon': Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.orange,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.queue_rounded,
            color: Colors.white,
            size: screenWidth * 0.07,
          ),
        ),
        'page': const ReportQueue(),
        'color': Colors.white,
      },
      {
        'title': 'ລາຍງານອອກປີ້',
        'icon': Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.green,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.receipt,
            color: Colors.white,
            size: screenWidth * 0.07,
          ),
        ),
        'page': const Incomereport(),
        'color': Colors.white,
      },
      {
        'title': 'ຜູ້ໃຊ້ລະບົບ',
        'icon': Container(
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.purple,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.person,
            color: Colors.white,
            size: screenWidth * 0.07,
          ),
        ),
        'page': const UserEmp(),
        'color': Colors.white,
      },
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: screenWidth * 0.02,
        mainAxisSpacing: screenWidth * 0.02,
        childAspectRatio: (screenWidth / 4) / (screenHeight * 0.12),
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        return InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => items[index]['page']),
          ),
          borderRadius: BorderRadius.circular(5.0),
          child: Container(
            decoration: BoxDecoration(
              color: items[index]['color'],
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.5),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                items[index]['icon'],
                SizedBox(height: screenHeight * 0.005),
                Text(
                  items[index]['title'],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF1F2B6C),
                    fontWeight: FontWeight.bold,
                    fontSize: screenWidth * 0.03,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    ProviderScope(
      child: MaterialApp(
        home: const Home_owner(),
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
      ),
    ),
  );
}