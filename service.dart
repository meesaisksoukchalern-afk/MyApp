// lib/screens/service_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// Repository class
class ServiceRepository {
  final CollectionReference collection =
      FirebaseFirestore.instance.collection("tb_service");

  Stream<QuerySnapshot> watchServices() => collection.snapshots();

  Future<void> addService(Map<String, dynamic> data) => collection.add(data);

  Future<void> updateService(String id, Map<String, dynamic> data) =>
      collection.doc(id).update(data);

  Future<void> deleteService(String id) => collection.doc(id).delete();
}
// Providers
final serviceRepositoryProvider =
    Provider<ServiceRepository>((ref) => ServiceRepository());

final searchTextProvider = StateProvider<String>((ref) => '');

final servicesStreamProvider = StreamProvider.autoDispose<QuerySnapshot>((ref) {
  return ref.read(serviceRepositoryProvider).watchServices();
});

final filteredServicesProvider =
    Provider.autoDispose<List<DocumentSnapshot>>((ref) {
  final searchText = ref.watch(searchTextProvider);
  final servicesAsyncValue = ref.watch(servicesStreamProvider);

  return servicesAsyncValue.when(
    data: (snapshot) => snapshot.docs
        .where((doc) => doc['Type_service']
            .toString()
            .toLowerCase()
            .contains(searchText.toLowerCase()))
        .toList(),
    loading: () => [],
    error: (_, __) => [],
  );
});

class Service extends ConsumerStatefulWidget {
  const Service({super.key});

  @override
  ConsumerState<Service> createState() => _ServiceState();
}

class _ServiceState extends ConsumerState<Service> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _carTypeController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  String? editDocumentId;

  @override
  void dispose() {
    _searchController.dispose();
    _carTypeController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final servicesAsyncValue = ref.watch(servicesStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ຈັດການຄ່າບໍລິການ',
          style: TextStyle(
              fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
          textAlign: TextAlign.start, // Align text to start
        ),
        leading: IconButton(
          // Added leading
          icon: const Icon(Icons.arrow_back_ios,
              color: Colors
                  .white), // row_back to arrow_back and set color to white
          onPressed: () {
            Navigator.pop(context); // Add Navigator.pop to go back
          },
        ),
        backgroundColor: Color.fromARGB(255, 61, 5, 244),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openDialog(context, isEditMode: false),
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: servicesAsyncValue.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Text('Error: $error'),
              ),
              data: (snapshot) {
                final filteredServices = ref.watch(filteredServicesProvider);

                if (filteredServices.isEmpty) {
                  return const Center(
                    child: Text(
                      "ບໍ່ມີຂໍ້ມູນໃນລະບົບ",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filteredServices.length,
                  itemBuilder: (context, index) {
                    final document = filteredServices[index];
                    return _buildServiceCard(document);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(10.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        child: TextField(
          controller: _searchController,
          onChanged: (value) =>
              ref.read(searchTextProvider.notifier).state = value,
          decoration: InputDecoration(
            hintText: "ຄົ້ນຫາ...",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.grey.shade200,
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () {
                      _searchController.clear();
                      ref.read(searchTextProvider.notifier).state = '';
                    },
                  )
                : null,
          ),
          style: const TextStyle(fontSize: 16),
        ),
      ),
    );
  }

  Widget _buildServiceCard(DocumentSnapshot document) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 10),
      child: ListTile(
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "ປະເພດບໍລິການ: ${document['Type_service']}",
              style: const TextStyle(
                fontSize: 16,
                color: Color.fromARGB(255, 4, 7, 208),
              ),
            ),
            Text(
              "ລາຄາ: ${_formatPrice(document['price'].toString())} ກີບ",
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
                  _editDocument(document);
                },
                leading: const Icon(
                  Icons.edit_square,
                  color: Color.fromARGB(255, 35, 5, 232),
                ),
                title: const Text('ແກ້ໄຂ'),
              ),
            ),
            PopupMenuItem(
              child: ListTile(
                onTap: () {
                  Navigator.pop(context);
                  _confirmDelete(document.id);
                },
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('ລຶບ'),
              ),
            ),
          ],
        ),
      ),
    );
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
      // contentPadding: EdgeInsets.symmetric(vertical: 12.0),
      isDense: true, // Optional for reducing the height
    );
  }

  Future<void> _openDialog(BuildContext context, {required bool isEditMode}) {
    final _formKey =
        GlobalKey<FormState>(); // Define the form key inside the function

    return showDialog(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Text(
                  editDocumentId == null
                      ? 'ເພີມປະເພດບໍລິການ'
                      : 'ແກ້ໄຂປະເພດບໍລິການ',
                  style: const TextStyle(
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ],
        ),
        content: Form(
          key: _formKey, // Attach the form key here
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ປະເພດບໍລິການ',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                  ),
                ),
                TextFormField(
                  controller: _carTypeController,
                  decoration: _buildInputDecoration(
                    'ກະລຸນາປ້ອນປະເພດບໍລິການ',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'ກະລຸນາປ້ອນປະເພດບໍລິການ';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                const Text(
                  'ລາຄາ',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                  ),
                ),
                TextFormField(
                  controller: _priceController,
                  decoration: _buildInputDecoration(
                    'ກະລຸນາປ້ອນລາຄາ',
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'ກະລຸນາປ້ອນລາຄາ';
                    }
                    final numericValue = double.tryParse(value);
                    if (numericValue == null || numericValue <= 0) {
                      return 'ກະລຸນາປ້ອນລາຄາທີ່ຖືກຕ້ອງ';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _clearFields();
              Navigator.of(context).pop();
            },
            child: const Text(
              'ຍົກເລິກ',
              style: TextStyle(color: Colors.black),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_formKey.currentState!.validate()) {
                await _saveServiceData();
                if (mounted) Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 87, 60, 244)),
            child: const Text(
              'ບັນທຶກ',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveServiceData() async {
    if (_allFieldsFilled()) {
      try {
        final repository = ref.read(serviceRepositoryProvider);
        final price = int.parse(_priceController.text.replaceAll(',', ''));
        final serviceData = {
          'Type_service': _carTypeController.text,
          'price': price,
        };

        if (editDocumentId == null) {
          await repository.addService(serviceData);
          _showSuccessMessage('ບັນທຶກແລ້ວ!');
        } else {
          await repository.updateService(editDocumentId!, serviceData);
          _showSuccessMessage('ແກ້ໄຂແລ້ວ!');
        }
        _clearFields();
      } catch (e) {
        _showErrorMessage('ກະລຸນາປ້ອນລາຄາໃຫ້ຖືກຕ້ອງ');
      }
    } else {
      _showErrorMessage('ກະລຸນາປ້ອນຂໍ້ມູນໃຫ້ຄົບ');
    }
  }

  void _editDocument(DocumentSnapshot document) {
    _carTypeController.text = document['Type_service'];
    _priceController.text = _formatPrice(document['price'].toString());
    editDocumentId = document.id;
    _openDialog(context, isEditMode: true);
  }

  Future<void> _confirmDelete(String documentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ຢືນຢັນການລຶບ'),
        content: const Text('ທ່ານຈະລຶບຂໍ້ມູນນີ້ ທ່ານແນ່ໃຈບໍ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ຍົກເລິກ'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ລຶບ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(serviceRepositoryProvider).deleteService(documentId);
        _showSuccessMessage('ລຶບສຳເລັດ!');
      } catch (error) {
        _showErrorMessage('ບໍ່ສາມາດລຶບໄດ້. ກະລຸນາລອງໃໝ່.');
      }
    }
  }

  bool _allFieldsFilled() =>
      _carTypeController.text.isNotEmpty && _priceController.text.isNotEmpty;

  void _clearFields() {
    _carTypeController.clear();
    _priceController.clear();
    editDocumentId = null;
  }

  String _formatPrice(String price) {
    try {
      return NumberFormat('#,###').format(int.parse(price));
    } catch (_) {
      return 'Invalid price';
    }
  }

  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.green),
      );
    }
  }

  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }
}