import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ticket_app/pages/ticket_detail.dart';

// Providers
final serviceListProvider =
    StateNotifierProvider<ServiceListNotifier, List<ServiceModel>>((ref) {
  return ServiceListNotifier();
});

final selectedServicesProvider = StateProvider<List<ServiceModel>>((ref) => []);

class ServiceModel {
  final String typeService;
  final double price;
  bool isSelected;

  ServiceModel({
    required this.typeService,
    required this.price,
    this.isSelected = false,
  });

  factory ServiceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ServiceModel(
      typeService: data['Type_service'] as String,
      price: (data['price'] as num).toDouble(),
    );
  }

  bool allowsMultiSelect() {
    return typeService == 'ລົດຖີບ';
  }
}

class ServiceListNotifier extends StateNotifier<List<ServiceModel>> {
  ServiceListNotifier() : super([]) {
    fetchServices();
  }

  Future<void> fetchServices() async {
    try {
      final snapshot =
          await FirebaseFirestore.instance.collection('tb_service').get();
      final services =
          snapshot.docs.map((doc) => ServiceModel.fromFirestore(doc)).toList();
      state = services;
    } catch (e) {
      print('Error fetching services: $e');
    }
  }
}

class Outtick extends ConsumerStatefulWidget {
  const Outtick({super.key});

  @override
  ConsumerState<Outtick> createState() => _OuttickState();
}

class _OuttickState extends ConsumerState<Outtick> {
  final TextEditingController ticketCountController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    ticketCountController.text = '1'; // Default ticket count
  }

  @override
  void dispose() {
    ticketCountController.dispose();
    super.dispose();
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

  void clearData() {
    ticketCountController.text = '1';
    ref.read(selectedServicesProvider.notifier).state = [];
  }

  double calculateTotalPrice(List<ServiceModel> selectedServices) {
    return selectedServices.fold(0, (sum, service) => sum + service.price);
  }

  void toggleServiceSelection(ServiceModel service) {
    final currentSelections = [...ref.read(selectedServicesProvider)];
    final index = currentSelections.indexWhere(
      (s) => s.typeService == service.typeService,
    );

    if (index >= 0) {
      currentSelections.removeAt(index);
    } else {
      if (service.allowsMultiSelect()) {
        final filtered =
            currentSelections.where((s) => s.allowsMultiSelect()).toList();
        filtered.add(service);
        ref.read(selectedServicesProvider.notifier).state = filtered;
        return;
      } else {
        currentSelections.clear();
        currentSelections.add(service);
      }
    }
    ref.read(selectedServicesProvider.notifier).state = currentSelections;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    final services = ref.watch(serviceListProvider);
    final selectedServices = ref.watch(selectedServicesProvider);
    final totalPrice = calculateTotalPrice(selectedServices);
    final bool isButtonEnabled = selectedServices.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('tb_profile')
              .doc(FirebaseAuth.instance.currentUser?.uid)
              .snapshots(),
          builder: (context, snapshot) {
            String username = 'User';
            String? imageUrl;

            if (snapshot.hasData && snapshot.data!.exists) {
              Map<String, dynamic> userData =
                  snapshot.data!.data() as Map<String, dynamic>;
              username = userData['_username'] ?? 'User';
              imageUrl = userData['image'];
            }
            return Row(
              children: [
                const SizedBox(width: 16),
                CircleAvatar(
                  radius: 16,
                  backgroundImage: imageUrl != null && imageUrl.isNotEmpty
                      ? NetworkImage(imageUrl)
                      : const AssetImage('images/owner.jpg') as ImageProvider,
                ),
                const SizedBox(width: 8),
                Text(
                  username,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                const Spacer(),
                const Text(
                  'ໜ້າອອກປີ້',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            );
          },
        ),
        backgroundColor: const Color.fromARGB(255, 5, 67, 224),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(screenWidth * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                'images/vehicle.jpg',
                height: screenHeight * 0.2,
                width: screenWidth * 0.9,
              ),
              const Center(
                child: Text(
                  'ເລືອກປະເພດລົດ',
                  style: TextStyle(
                    color: Color.fromARGB(255, 2, 31, 219),
                    fontSize: 24,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Center(
                  child: Wrap(
                    spacing: 5.0,
                    children: services.map((service) {
                      final isSelected = selectedServices.any(
                        (selected) => selected.typeService == service.typeService,
                      );
                      return FilterChip(
                        label: Text(service.typeService),
                        selected: isSelected,
                        onSelected: (bool selected) {
                          toggleServiceSelection(service);
                        },
                        checkmarkColor: Colors.white,
                        selectedColor: const Color.fromARGB(255, 4, 77, 136),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                          fontSize: 16,
                        ),
                        showCheckmark: true,
                      );
                    }).toList(),
                  ),
                ),
              ),
              Container(child: Center(child: Text('ປ້ອນຈຳນວນປີ້',style: TextStyle(fontWeight: FontWeight.bold),))),
              if (selectedServices.isNotEmpty) ...[
                SizedBox(height: screenHeight * 0.03),
                TextFormField(
                  controller: ticketCountController,
                  decoration: _buildInputDecoration('ຈຳນວນປີ້'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'ກະລຸນາປ້ອນຈຳນວນປີ້';
                    }
                    final count = int.tryParse(value);
                    if (count == null || count <= 0) {
                      return 'ກະລຸນາປ້ອນຈຳນວນປີ້ທີ່ຖືກຕ້ອງ';
                    }
                    return null;
                  },
                  onChanged: (value) {
                    setState(() {});
                  },
                ),
              ],
              SizedBox(height: screenHeight * 0.04),
              Center(
                child: Column(
                  children: [
                    const Text('ຈຳນວນເງີນລວມ:', style: TextStyle(fontSize: 16)),
                    Text(
                      NumberFormat('#,###').format(totalPrice) + ' ກີບ',
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: screenHeight * 0.02),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isButtonEnabled
                            ? const Color.fromARGB(255, 9, 121, 214)
                            : Colors.grey,
                        padding: EdgeInsets.symmetric(
                          horizontal: screenWidth * 0.3,
                          vertical: screenHeight * 0.015,
                        ),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      onPressed: isButtonEnabled
                          ? () {
                              if (_formKey.currentState!.validate()) {
                                String carType = selectedServices.isNotEmpty
                                    ? selectedServices
                                        .map((e) => e.typeService)
                                        .join(', ')
                                    : "N/A";
                                int ticketCount =
                                    int.parse(ticketCountController.text);

                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TicketDetail(
                                      carNo: "",
                                      carType: carType,
                                      price: totalPrice,
                                      ticketCount: ticketCount,
                                    ),
                                  ),
                                ).then((_) => clearData());
                              }
                            }
                          : null,
                      child: const Text(
                        'ຢືນຢັນ',
                        style: TextStyle(
                          fontSize: 20,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    SizedBox(height: screenHeight * 0.02),
                    TextButton(
                      onPressed: clearData,
                      child: const Text(
                        'ລ້າງຂໍ້ມູນ',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color.fromARGB(255, 158, 4, 4),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}