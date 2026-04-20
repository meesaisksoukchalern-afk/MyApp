import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:ticket_app/admin/add_owner.dart';

class Employee extends StatefulWidget {
  const Employee({super.key});

  @override
  State<Employee> createState() => _EmployeeState();
}

class _EmployeeState extends State<Employee> {
  final CollectionReference myItems =
      FirebaseFirestore.instance.collection("tb_emp");
  TextEditingController empNameController = TextEditingController();
  TextEditingController villController = TextEditingController();
  TextEditingController distController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  TextEditingController searchController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  File? selectedImage;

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

  DateTime? _selectedDate;
  String? _formattedDate = '';
  String? _selectedGender;
  String? selectedProvince;
  String searchText = '';
  String? editDocumentId;
  String? currentImageUrl;

  @override
  void initState() {
    super.initState();
    empNameController = TextEditingController();
    villController = TextEditingController();
    distController = TextEditingController();
    phoneController = TextEditingController();
    searchController = TextEditingController();
  }

  Future<void> getImage() async {
    if (!mounted) return;

    try {
      final XFile? pickedFile =
          await _picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null && mounted) {
        setState(() {
          selectedImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      if (mounted) {
        debugPrint("Error picking image: $e");
      }
    }
  }

  Future<String?> uploadImage(File imageFile) async {
    try {
      String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      Reference storageReference =
          FirebaseStorage.instance.ref().child('employee_images/$fileName');
      UploadTask uploadTask = storageReference.putFile(imageFile);
      TaskSnapshot taskSnapshot = await uploadTask.whenComplete(() {});
      String downloadUrl = await taskSnapshot.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      print('Error uploading image: $e');
      return null;
    }
  }

  void saveEmployee() async {
    if (_allFieldsFilled()) {
      String? imageUrl;

      // Only upload new image if one was selected
      if (selectedImage != null) {
        imageUrl = await uploadImage(selectedImage!);
      } else {
        // Retain the existing image URL if no new image is selected
        imageUrl = currentImageUrl;
      }

      Map<String, dynamic> employeeData = {
        'emp_name': empNameController.text,
        'gender': _selectedGender,
        'vill': villController.text,
        'dist': distController.text,
        'province': selectedProvince,
        'phone': phoneController.text,
        'birth': _selectedDate != null
            ? DateFormat('dd-MM-yyyy').format(_selectedDate!)
            : null,
        'image': imageUrl ?? '',
      };

      try {
        if (editDocumentId == null) {
          // Add new employee
          await myItems.add(employeeData);
          showSuccessMessage('ບັນທຶກແລ້ວ!');
        } else {
          // Update existing employee
          await myItems.doc(editDocumentId).update(employeeData);
          showSuccessMessage('ແກ້ໄຂແລ້ວ!');
        }
        clearFields();
      } catch (e) {
        showErrorMessage('Error saving employee data: $e');
      }
    } else {
      showErrorMessage('ກະລຸນາໃສ່ຂໍ້ມູນໃຫ້ຄົບຖ້ວນ!');
    }
  }

  bool _allFieldsFilled() {
    return empNameController.text.isNotEmpty &&
        villController.text.isNotEmpty &&
        distController.text.isNotEmpty &&
        phoneController.text.isNotEmpty &&
        _selectedGender != null &&
        _selectedDate != null &&
        selectedProvince != null;
  }

  void clearFields() {
    empNameController.clear();
    villController.clear();
    distController.clear();
    phoneController.clear();
    setState(() {
      selectedImage = null;
      _selectedDate = null;
      _formattedDate = ''; // Clear the formatted date
      _selectedGender = null;
      selectedProvince = null;
      editDocumentId = null;
      currentImageUrl = null; // Clear the current image URL
    });
  }

  void showSuccessMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void showErrorMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void editDocument(DocumentSnapshot document) {
    if (!mounted) return;
    final data = document.data() as Map<String, dynamic>;
    empNameController.text = data['emp_name'] ?? '';
    villController.text = data['vill'] ?? '';
    distController.text = data['dist'] ?? '';
    phoneController.text = data['phone'] ?? '';
    _selectedGender = data['gender'];
    // Handle birth date
    final birthValue = data['birth'];
    if (birthValue is Timestamp) {
      _selectedDate = birthValue.toDate();
    } else if (birthValue is String) {
      _selectedDate = DateTime.tryParse(birthValue) ?? DateTime.now();
    } else {
      _selectedDate = DateTime.now();
    }

    if (_selectedDate != null) {
      _formattedDate = DateFormat('dd/MM/yyyy').format(_selectedDate!);
    }

    selectedProvince = data['province'] ?? '';
    editDocumentId = document.id;

    // Store the current image URL
    currentImageUrl = data['image'];

    setState(() {});
    _openDialog();
  }

  void confirmDelete(String documentId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("ໜ້າລືບຂໍ້ມູນ"),
          content: const Text("ເຈົ້າແນ່ໃຈບໍ່ທີຈະລຶບ?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                "ບໍ່?",
                style: TextStyle(color: Colors.red),
              ),
            ),
            TextButton(
              onPressed: () {
                myItems.doc(documentId).delete().then((value) {
                  showSuccessMessage('ລຶບແລ້ວ!');
                }).catchError((error) {
                  showErrorMessage('Error deleting employee: $error');
                });
                Navigator.of(context).pop();
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text("ລືບ!"),
            ),
          ],
        );
      },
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
      isDense: true,
    );
  }

  Widget _buildDatePicker(StateSetter setState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ວັນເດືອນປີ',
          style: TextStyle(color: Colors.black, fontSize: 18),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final selectedDate = await showDatePicker(
              context: context,
              initialDate: _selectedDate ?? DateTime.now(),
              firstDate: DateTime(1900),
              lastDate: DateTime(2100),
            );
            if (selectedDate != null) {
              setState(() {
                _selectedDate = selectedDate;
                _formattedDate = DateFormat('dd/MM/yyyy').format(selectedDate);
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10.0),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today, color: Colors.grey.shade600),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _formattedDate?.isNotEmpty == true
                        ? _formattedDate!
                        : 'ເລືອກວັນເດືອນປີ',
                    style: TextStyle(
                      fontSize: 16,
                      color: _formattedDate?.isNotEmpty == true
                          ? Colors.black
                          : Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderSelector(StateSetter setState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ເພດ',
          style: TextStyle(color: Colors.black, fontSize: 18),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 0.5, vertical: 0.2),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(10.0),
          ),
          child: Row(
            children: [
              Expanded(
                child: RadioListTile(
                  title: const Text('ຊາຍ'),
                  value: 'ຊາຍ',
                  groupValue: _selectedGender,
                  onChanged: (value) {
                    setState(() {
                      _selectedGender = value!;
                    });
                  },
                  activeColor: Colors.red,
                ),
              ),
              Container(
                width: 1,
                height: 30,
                color: Colors.grey.shade400,
              ),
              Expanded(
                child: RadioListTile(
                  title: const Text('ຍີງ'),
                  value: 'ຍີງ',
                  groupValue: _selectedGender,
                  onChanged: (value) {
                    setState(() {
                      _selectedGender = value!;
                    });
                  },
                  activeColor: Colors.blue,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _openDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                editDocumentId == null ? 'ເພີມພະນັກງານ' : 'ແກ້ໄຂພະນັກງານ',
              ),
            ],
          ),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return SingleChildScrollView(
                child: Form(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      Center(
                        child: Stack(
                          children: [
                            InkWell(
                              onTap: () async {
                                await getImage();
                                setState(() {});
                              },
                              child: CircleAvatar(
                                radius: 60,
                                backgroundColor: Colors.grey.shade200,
                                backgroundImage: selectedImage != null
                                    ? FileImage(selectedImage!)
                                    : (currentImageUrl != null &&
                                            currentImageUrl!.isNotEmpty
                                        ? NetworkImage(currentImageUrl!)
                                        : null) as ImageProvider?,
                                child: (selectedImage == null &&
                                        (currentImageUrl == null ||
                                            currentImageUrl!.isEmpty))
                                    ? Icon(Icons.person,
                                        size: 64, color: Colors.grey.shade600)
                                    : null,
                              ),
                            ),
                            Positioned(
                              bottom: -10,
                              left: 80,
                              child: IconButton(
                                onPressed: () async {
                                  await getImage();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.add_a_photo),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'ຊື່ ແລະ ນາມສະກຸນ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: empNameController,
                        decoration: _buildInputDecoration('ຊື່ ແລະ ນາມສະກຸນ'),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'ກະລຸນາປ້ອນຊື່ ແລະ ນາມສະກຸນ';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      _buildDatePicker(setState),
                      const SizedBox(height: 10),
                      _buildGenderSelector(setState),
                      const SizedBox(height: 10),
                      Text('ບ້ານ'),
                      TextFormField(
                        controller: villController,
                        decoration: _buildInputDecoration('ບ້ານ'),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'ກະລຸນາປ້ອນບ້ານ';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'ເມືອງ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: distController,
                        decoration: _buildInputDecoration('ເມືອງ'),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'ກະລຸນາປ້ອນເມືອງ';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'ແຂວງ',
                        style: TextStyle(fontSize: 16),
                      ),
                      DropdownButtonFormField(
                        value: selectedProvince,
                        hint: const Text('ເລືອກແຂວງ'),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10.0),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade200,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        items: provinces.map((province) {
                          return DropdownMenuItem(
                            value: province,
                            child: Text(province),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedProvince = value;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'ກະລຸນາເລືອກແຂວງ';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'ເບີໂທ',
                        style: TextStyle(fontSize: 16),
                      ),
                      TextFormField(
                        controller: phoneController,
                        decoration: _buildInputDecoration('ເບີໂທ'),
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'ກະລຸນາປ້ອນເບີໂທ';
                          }
                          final phoneRegex = RegExp(r'^\d{9,10}$');
                          if (!phoneRegex.hasMatch(value)) {
                            return 'ເບີໂທບໍ່ຖືກຕ້ອງ';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                clearFields();
                Navigator.of(context).pop();
              },
              child: const Text('ຍົກເລີກ', style: TextStyle(color: Colors.red)),
            ),
            TextButton(
              onPressed: () {
                if (_allFieldsFilled()) {
                  saveEmployee();
                  Navigator.of(context).pop();
                }
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('ບັນທຶກ'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color.fromARGB(225, 61, 5, 244),
        elevation: 4,
        title: const Text(
          "ຈັດການພະນັກງານ",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon:Icon(Icons.arrow_back_ios,color: Colors.white,)),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openDialog(),
        backgroundColor: Colors.blueAccent,
        child: const Icon(
          Icons.add,
          color: Colors.white,
        ),
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth > 600 ? 50 : 20,
          vertical: 5,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: (value) {
                      setState(() {
                        searchText = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: "ຄົ້ນຫາ...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade200,
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      suffixIcon: searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, color: Colors.grey),
                              onPressed: () {
                                setState(() {
                                  searchController.clear();
                                  searchText = '';
                                });
                              },
                            )
                          : null,
                    ),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder(
                stream: myItems.snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Text('Error loading employees'));
                  }

                  final items = snapshot.data!.docs.where((doc) {
                    final empName =
                        doc['emp_name']?.toString().toLowerCase() ?? '';
                    return empName.contains(searchText.toLowerCase());
                  }).toList();

                  if (items.isEmpty) {
                    return const Center(child: Text("ບໍ່ມີຂໍ້ມູນໃນລະບົບ"));
                  }

                  return ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (context, index) => const Divider(),
                    itemBuilder: (context, index) {
                      final documentSnapshot = items[index];
                      final data = documentSnapshot.data() as Map?;

                      if (data == null) {
                        return const SizedBox();
                      }

                      final birthDate = data.containsKey('birth')
                          ? data['birth']
                          : 'ບໍ່ມີຂໍ້ມູນ';
                      final imageUrl = (data['image'] ?? '').toString().trim();

                      return ListTile(
                        leading: imageUrl.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  if (imageUrl.isNotEmpty) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            FullScreenImageViewer(
                                          imageUrl: imageUrl,
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: CircleAvatar(
                                  backgroundImage: imageUrl.isNotEmpty
                                      ? NetworkImage(imageUrl)
                                      : null,
                                  child: imageUrl.isEmpty
                                      ? const Icon(Icons.person,
                                          color: Colors.grey)
                                      : null,
                                ),
                              )
                            : const CircleAvatar(
                                child: Icon(Icons.person, color: Colors.grey),
                              ),
                        title: Text(
                          "ຊື່ ແລະ ນາມສະກຸນ: ${data['emp_name'] ?? 'ບໍ່ມີຂໍ້ມູນ'}",
                          style: const TextStyle(
                            color: Color.fromARGB(230, 6, 10, 240),
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ວດປ: $birthDate"),
                            Text("ເພດ: ${data['gender'] ?? 'ບໍ່ມີຂໍ້ມູນ'}"),
                            Text("ບ້ານ: ${data['vill'] ?? 'ບໍ່ມີຂໍ້ມູນ'}"),
                            Text("ເມືອງ: ${data['dist'] ?? 'ບໍ່ມີຂໍ້ມູນ'}"),
                            Text("ແຂວງ: ${data['province'] ?? 'ບໍ່ມີຂໍ້ມູນ'}"),
                            Text("ເບີໂທ: ${data['phone'] ?? 'ບໍ່ມີຂໍ້ມູນ'}"),
                          ],
                        ),
                        trailing: PopupMenuButton(
                          icon: const Icon(Icons.more_vert),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              child: ListTile(
                                onTap: () {
                                  Navigator.pop(context);
                                  editDocument(documentSnapshot);
                                },
                                leading: const Icon(
                                  Icons.edit,
                                  color: Color.fromARGB(255, 38, 27, 244),
                                ),
                                title: const Text('ແກ້ໄຂ'),
                              ),
                            ),
                            PopupMenuItem(
                              child: ListTile(
                                onTap: () {
                                  Navigator.pop(context);
                                  confirmDelete(documentSnapshot.id);
                                },
                                leading: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                title: const Text('ລຶບ'),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
