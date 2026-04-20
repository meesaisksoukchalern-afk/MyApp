// import 'dart:io';
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_storage/firebase_storage.dart';

// class RegisterOwnerPage extends StatefulWidget {
//   final Map<String, dynamic> initialData;
//   final bool isEditMode;

//   const RegisterOwnerPage({
//     Key? key,
//     required this.initialData,
//     required this.isEditMode,
//   }) : super(key: key);
//   @override
//   State<RegisterOwnerPage> createState() => _RegisterOwnerPageState();
// }

// class _RegisterOwnerPageState extends State<RegisterOwnerPage> {
//   final _formKey = GlobalKey<FormState>();
//   final TextEditingController _nameController = TextEditingController();
//   final TextEditingController _phoneController = TextEditingController();
//   final TextEditingController _birthdayController = TextEditingController();
//   final TextEditingController _villageController = TextEditingController();
//   final TextEditingController _districtController = TextEditingController();
//   String? _gender;
//   String? _province;
//   File? _profileImageFile; // Image for profile
//   File? _cardImageFile; // Image for card (new field)
//   String? documentId;

//   // Flag to track if the widget is disposed
//   bool _isDisposed = false;
//   // Flag to track loading state
//   bool _isLoading = false;
//   // Track ongoing upload tasks so they can be cancelled
//   UploadTask? _profileUploadTask;
//   UploadTask? _cardUploadTask;

//   final List<String> provinces = [
//     'ວຽງຈັນ',
//     'ອຸດົມໄຊ',
//     'ໄຊຍະບູລີ',
//     'ຜົງສາລີ',
//     'ຊຽງຂວາງ',
//     'ບໍລິຄຳໄຊ',
//     'ຫຼວງພະບາງ',
//     'ຄຳມວນ',
//     'ບໍແກ້ວ',
//     'ຈຳປາສັກ'
//   ];

//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   final FirebaseStorage _storage = FirebaseStorage.instance;

//   @override
//   void initState() {
//     super.initState();
//     debugPrint('RegisterOwnerPage: Initializing _RegisterOwnerPageState...');
//     if (widget.isEditMode) {
//       _populateFields(widget.initialData);
//     }
//   }

//   @override
//   void dispose() {
//     debugPrint('RegisterOwnerPage: Disposing _RegisterOwnerPageState...');
//     _isDisposed = true;
    
//     // Cancel any ongoing tasks to prevent callbacks after disposal
//     _profileUploadTask?.cancel();
//     _cardUploadTask?.cancel();
    
//     _nameController.dispose();
//     _phoneController.dispose();
//     _birthdayController.dispose();
//     _villageController.dispose();
//     _districtController.dispose();
//     super.dispose();
//   }

//   void _populateFields(Map<String, dynamic> data) {
//     if (_isDisposed) {
//       debugPrint('RegisterOwnerPage: Aborted _populateFields due to disposal');
//       return;
//     }
    
//     debugPrint('RegisterOwnerPage: Populating fields with initial data...');
//     _nameController.text = data['name']?.toString() ?? '';
//     _phoneController.text = data['phone']?.toString() ?? '';
//     _birthdayController.text = data['birthday']?.toString() ?? '';
//     _villageController.text = data['village']?.toString() ?? '';
//     _districtController.text = data['district']?.toString() ?? '';
//     _province = data['province']?.toString();
//     _gender = data['gender']?.toString();
//     documentId = widget.initialData['id']?.toString() ?? '';
//     debugPrint('RegisterOwnerPage: Document ID set to: $documentId');
//   }

//   // Centralized method to show snackbars safely
//   void _showSnackBar(String message) {
//     if (!mounted || _isDisposed) {
//       debugPrint('RegisterOwnerPage: Cannot show snackbar - widget unmounted: $message');
//       return;
//     }
    
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text(message)),
//     );
//   }

//   // Centralized method to update state safely
//   void _safeSetState(VoidCallback fn) {
//     if (!mounted || _isDisposed) {
//       debugPrint('RegisterOwnerPage: Cannot update state - widget unmounted');
//       return;
//     }
    
//     setState(fn);
//   }

//   Future<void> _pickImage(File? currentImage, String imageType) async {
//     debugPrint('RegisterOwnerPage: Picking image for $imageType...');
//     if (!mounted || _isDisposed) {
//       debugPrint('RegisterOwnerPage: Aborted _pickImage due to disposal');
//       return;
//     }
    
//     try {
//       final picker = ImagePicker();
//       final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      
//       if (!mounted || _isDisposed) {
//         debugPrint('RegisterOwnerPage: Aborted _pickImage after picking due to disposal');
//         return;
//       }
      
//       if (pickedFile != null) {
//         _safeSetState(() {
//           if (imageType == 'profile') {
//             _profileImageFile = File(pickedFile.path);
//           } else if (imageType == 'card') {
//             _cardImageFile = File(pickedFile.path);
//           }
//         });
//         debugPrint('RegisterOwnerPage: Image picked for $imageType: ${pickedFile.path}');
//       } else {
//         debugPrint('RegisterOwnerPage: No image picked for $imageType');
//       }
//     } catch (e) {
//       debugPrint('RegisterOwnerPage: Error picking image for $imageType: $e');
//       if (!mounted || _isDisposed) {
//         debugPrint('RegisterOwnerPage: Aborted _pickImage error handling due to disposal');
//         return;
//       }
      
//       _showSnackBar('Error picking image: $e');
//     }
//   }

//   Future<String?> _uploadImage(File image, String imageType) async {
//     debugPrint('RegisterOwnerPage: Uploading $imageType image...');
//     if (!mounted || _isDisposed) {
//       debugPrint('RegisterOwnerPage: Aborted _uploadImage due to disposal');
//       return null;
//     }
    
//     try {
//       final storageRef = _storage
//           .ref()
//           .child('${imageType}_images/${DateTime.now().toIso8601String()}');
      
//       final uploadTask = storageRef.putFile(image);
      
//       // Store the reference to the task so we can cancel it if needed
//       if (imageType == 'profile') {
//         _profileUploadTask = uploadTask;
//       } else if (imageType == 'card') {
//         _cardUploadTask = uploadTask;
//       }
      
//       final snapshot = await uploadTask;
//       if (!mounted || _isDisposed) {
//         debugPrint('RegisterOwnerPage: Aborted _uploadImage after upload due to disposal');
//         return null;
//       }
      
//       final downloadUrl = await snapshot.ref.getDownloadURL();
//       debugPrint('RegisterOwnerPage: $imageType image uploaded: $downloadUrl');
//       return downloadUrl;
//     } catch (e) {
//       // Check if error is due to cancellation
//       if (e.toString().contains('canceled') || e.toString().contains('cancelled')) {
//         debugPrint('RegisterOwnerPage: $imageType upload was cancelled');
//         return null;
//       }
      
//       debugPrint('RegisterOwnerPage: Error uploading $imageType image: $e');
//       if (!mounted || _isDisposed) {
//         debugPrint('RegisterOwnerPage: Aborted _uploadImage error handling due to disposal');
//         return null;
//       }
      
//       _showSnackBar('Image upload failed: $e');
//       return null;
//     }
//   }

//   Future<void> _saveOwnerToFirestore() async {
//     debugPrint('RegisterOwnerPage: Saving owner to Firestore...');
//     if (!mounted || _isDisposed) {
//       debugPrint('RegisterOwnerPage: Aborted _saveOwnerToFirestore due to disposal');
//       return;
//     }
    
//     if (_isLoading) {
//       debugPrint('RegisterOwnerPage: Save operation already in progress');
//       return;
//     }
    
//     if (_formKey.currentState!.validate()) {
//       // Additional validation for gender
//       if (_gender == null) {
//         _showSnackBar('ກະລຸນາເລືອກເພດ');
//         return;
//       }

//       // Validate card image for new owner
//       if (!widget.isEditMode && _cardImageFile == null) {
//         _showSnackBar('ກະລຸນາອັບໂຫຼດຮູບພາບບັດ');
//         return;
//       }

//       try {
//         // Set loading state
//         _safeSetState(() {
//           _isLoading = true;
//         });

//         String? profileImageUrl;
//         String? cardImageUrl;

//         // Upload profile image if a new one is provided
//         if (_profileImageFile != null) {
//           profileImageUrl = await _uploadImage(_profileImageFile!, 'profile');
//           if (profileImageUrl == null) {
//             debugPrint('RegisterOwnerPage: Profile image upload failed, aborting save');
//             _safeSetState(() {
//               _isLoading = false;
//             });
//             return;
//           }
//         }

//         // Check if widget is still mounted after profile image upload
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _saveOwnerToFirestore during image uploads');
//           return;
//         }

//         // Upload card image if a new one is provided
//         if (_cardImageFile != null) {
//           cardImageUrl = await _uploadImage(_cardImageFile!, 'card');
//           if (cardImageUrl == null) {
//             debugPrint('RegisterOwnerPage: Card image upload failed, aborting save');
//             _safeSetState(() {
//               _isLoading = false;
//             });
//             return;
//           }
//         }

//         // Check again if widget is still mounted after uploads
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _saveOwnerToFirestore after image uploads due to disposal');
//           return;
//         }

//         // Construct the owner data map
//         final ownerData = {
//           'name': _nameController.text.trim(),
//           'phone': _phoneController.text.trim(),
//           'birthday': _birthdayController.text.trim(),
//           'gender': _gender,
//           'village': _villageController.text.trim(),
//           'district': _districtController.text.trim(),
//           'province': _province,
//           'profileImage':
//               profileImageUrl ?? (widget.initialData['profileImage']?.toString() ?? ''),
//           'cardImage':
//               cardImageUrl ?? (widget.initialData['cardImage']?.toString() ?? ''),
//         };

//         if (widget.isEditMode && documentId != null && documentId!.isNotEmpty) {
//           // Update Firestore document
//           await _firestore
//               .collection('tb_owner')
//               .doc(documentId)
//               .update(ownerData);
//           debugPrint('RegisterOwnerPage: Owner updated in Firestore: $documentId');
//         } else {
//           // Create a new owner in Firestore
//           final docRef = await _firestore.collection('tb_owner').add(ownerData);
//           debugPrint('RegisterOwnerPage: New owner created in Firestore: ${docRef.id}');
//         }

//         // Final check before completing the operation
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _saveOwnerToFirestore after Firestore operation due to disposal');
//           return;
//         }

//         // Update loading state and navigate back with updated owner data
//         _safeSetState(() {
//           _isLoading = false;
//         });
        
//         _showSnackBar('Owner saved successfully');
//         Navigator.pop(context, ownerData);
//       } catch (e) {
//         debugPrint('RegisterOwnerPage: Error saving owner to Firestore: $e');
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _saveOwnerToFirestore error handling due to disposal');
//           return;
//         }
        
//         _safeSetState(() {
//           _isLoading = false;
//         });
        
//         _showSnackBar('Error: $e');
//       }
//     } else {
//       debugPrint('RegisterOwnerPage: Form validation failed');
//       _showSnackBar('Please fill in all required fields');
//     }
//   }

//   Future<void> _deleteOwner() async {
//     debugPrint('RegisterOwnerPage: Deleting owner: $documentId...');
//     if (!mounted || _isDisposed) {
//       debugPrint('RegisterOwnerPage: Aborted _deleteOwner due to disposal');
//       return;
//     }
    
//     if (_isLoading) {
//       debugPrint('RegisterOwnerPage: Delete operation already in progress');
//       return;
//     }
    
//     if (widget.isEditMode && documentId != null && documentId!.isNotEmpty) {
//       try {
//         // Set loading state
//         _safeSetState(() {
//           _isLoading = true;
//         });

//         // Fetch the owner's data to get image URLs before deleting
//         final doc = await _firestore.collection('tb_owner').doc(documentId).get();
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _deleteOwner after Firestore get due to disposal');
//           return;
//         }
        
//         final data = doc.data();

//         // Delete images from Firebase Storage if they exist
//         if (data != null) {
//           try {
//             if (data['profileImage'] != null && data['profileImage'].toString().isNotEmpty) {
//               await _storage.refFromURL(data['profileImage'].toString()).delete();
//               debugPrint('RegisterOwnerPage: Profile image deleted from Storage');
//             }
//           } catch (e) {
//             debugPrint('RegisterOwnerPage: Error deleting profile image: $e');
//             // Continue with deletion even if image deletion fails
//           }

//           // Check if still mounted after first image deletion
//           if (!mounted || _isDisposed) {
//             debugPrint('RegisterOwnerPage: Aborted _deleteOwner after profile image delete due to disposal');
//             return;
//           }

//           try {
//             if (data['cardImage'] != null && data['cardImage'].toString().isNotEmpty) {
//               await _storage.refFromURL(data['cardImage'].toString()).delete();
//               debugPrint('RegisterOwnerPage: Card image deleted from Storage');
//             }
//           } catch (e) {
//             debugPrint('RegisterOwnerPage: Error deleting card image: $e');
//             // Continue with deletion even if image deletion fails
//           }
//         }

//         // Check if still mounted after image deletions
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _deleteOwner after Storage delete due to disposal');
//           return;
//         }

//         // Delete the owner's Firestore document
//         await _firestore.collection('tb_owner').doc(documentId).delete();
//         debugPrint('RegisterOwnerPage: Owner deleted from Firestore: $documentId');

//         // Final check before completing the operation
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _deleteOwner after Firestore delete due to disposal');
//           return;
//         }

//         _safeSetState(() {
//           _isLoading = false;
//         });
        
//         _showSnackBar('Owner deleted successfully');
//         Navigator.pop(context);
//       } catch (e) {
//         debugPrint('RegisterOwnerPage: Error deleting owner: $e');
//         if (!mounted || _isDisposed) {
//           debugPrint('RegisterOwnerPage: Aborted _deleteOwner error handling due to disposal');
//           return;
//         }
        
//         _safeSetState(() {
//           _isLoading = false;
//         });
        
//         _showSnackBar('Error deleting owner: $e');
//       }
//     } else {
//       debugPrint('RegisterOwnerPage: Cannot delete - invalid document ID or not in edit mode');
//       _showSnackBar('Unable to delete non-existent owner');
//     }
//   }

//   InputDecoration _buildInputDecoration(String hintText) {
//     return InputDecoration(
//       border: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(10.0),
//         borderSide: BorderSide.none,
//       ),
//       filled: true,
//       fillColor: Colors.grey.shade200,
//       hintText: hintText,
//       hintStyle: const TextStyle(color: Color.fromARGB(255, 169, 169, 179)),
//       isDense: true,
//     );
//   }

//   void _cancel() {
//     debugPrint('RegisterOwnerPage: Cancelling operation...');
//     if (mounted && !_isDisposed) {
//       Navigator.pop(context);
//     }
//   }

//   // Safe way to show date picker
//   Future<void> _showDatePicker() async {
//     if (!mounted || _isDisposed) {
//       debugPrint('RegisterOwnerPage: Aborted date picker due to disposal');
//       return;
//     }
    
//     try {
//       final DateTime? pickedDate = await showDatePicker(
//         context: context,
//         initialDate: DateTime.now(),
//         firstDate: DateTime(1900),
//         lastDate: DateTime.now(),
//       );
      
//       if (!mounted || _isDisposed) {
//         debugPrint('RegisterOwnerPage: Aborted date picker after selection due to disposal');
//         return;
//       }
      
//       if (pickedDate != null) {
//         _safeSetState(() {
//           _birthdayController.text = pickedDate.toIso8601String().split('T').first;
//         });
//         debugPrint('RegisterOwnerPage: Date picked: ${_birthdayController.text}');
//       }
//     } catch (e) {
//       debugPrint('RegisterOwnerPage: Error showing date picker: $e');
//       if (!mounted || _isDisposed) return;
//       _showSnackBar('Error selecting date: $e');
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Stack(
//       children: [
//         Scaffold(
//           appBar: AppBar(
//             backgroundColor: const Color.fromARGB(255, 22, 6, 239),
//             title: Text(
//               widget.isEditMode ? 'ແກ້ໄຂເຈົ້າຂອງເຮືອ' : 'ເພີມເຈົ້າຂອງເຮືອ',
//               style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//             ),
//             leading: IconButton(
//               icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
//               onPressed: _isLoading ? null : _cancel,
//             ),
//             actions: widget.isEditMode
//                 ? [
//                     IconButton(
//                       icon: const Icon(Icons.delete, color: Colors.white),
//                       onPressed: _isLoading ? null : _deleteOwner,
//                       tooltip: 'Delete Owner',
//                     ),
//                   ]
//                 : [],
//           ),
//           body: SingleChildScrollView(
//             padding: const EdgeInsets.all(16.0),
//             child: Form(
//               key: _formKey,
//               child: Column(
//                 children: [
//                   // Profile Image Section
//                   GestureDetector(
//                     onTap: _isLoading ? null : () => _pickImage(_profileImageFile, 'profile'),
//                     child: Column(
//                       children: [
//                         CircleAvatar(
//                           radius: 50,
//                           backgroundImage: _profileImageFile != null
//                               ? FileImage(_profileImageFile!)
//                               : (widget.initialData['profileImage']?.toString().isNotEmpty == true
//                                   ? NetworkImage(widget.initialData['profileImage'].toString())
//                                   : null) as ImageProvider?,
//                           child: _profileImageFile == null &&
//                                   (widget.initialData['profileImage']?.toString().isEmpty != false)
//                               ? const Icon(Icons.person)
//                               : null,
//                         ),
//                         const Text(
//                           'ຮູບພາບ',
//                           style: TextStyle(
//                               fontSize: 20,
//                               color: Color.fromARGB(255, 161, 155, 155)),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(height: 10),
//                   // Card Image Section
//                   GestureDetector(
//                     onTap: _isLoading ? null : () => _pickImage(_cardImageFile, 'card'),
//                     child: Column(
//                       children: [
//                         CircleAvatar(
//                           radius: 50,
//                           backgroundImage: _cardImageFile != null
//                               ? FileImage(_cardImageFile!)
//                               : (widget.initialData['cardImage']?.toString().isNotEmpty == true
//                                   ? NetworkImage(widget.initialData['cardImage'].toString())
//                                   : null) as ImageProvider?,
//                           child: _cardImageFile == null &&
//                                   (widget.initialData['cardImage']?.toString().isEmpty != false)
//                               ? const Icon(Icons.credit_card)
//                               : null,
//                         ),
//                         const Text(
//                           'ຮູບພາບບັດ',
//                           style: TextStyle(
//                               fontSize: 20,
//                               color: Color.fromARGB(255, 161, 155, 155)),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(height: 10),
//                   // Name Field
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         'ຊື່ ແລະ ນາມສະກຸນ',
//                         style: TextStyle(fontSize: 16),
//                       ),
//                       TextFormField(
//                         controller: _nameController,
//                         decoration: _buildInputDecoration('ຊື່ ແລະ ນາມສະກຸນ'),
//                         enabled: !_isLoading,
//                         validator: (value) =>
//                             value!.isEmpty ? 'ກະລຸນາປ້ອນຊື່ ແລະ ນາມສະກຸນ' : null,
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   // Phone Field
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         'ເບີໂທ',
//                         style: TextStyle(fontSize: 16),
//                       ),
//                       TextFormField(
//                         controller: _phoneController,
//                         decoration: _buildInputDecoration('ເບີໂທ'),
//                         keyboardType: TextInputType.phone,
//                         enabled: !_isLoading,
//                         validator: (value) {
//                           if (value == null || value.isEmpty) {
//                             return 'ກະລຸນາປ້ອນເບີໂທ';
//                           } else if (!RegExp(r'^[0-9]+$').hasMatch(value)) {
//                             return 'ກະລຸນາປ້ອນເບີໂທທີ່ຖືກຕ້ອງ';
//                           }
//                           return null;
//                         },
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   // Village Field
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         'ບ້ານ',
//                         style: TextStyle(fontSize: 16),
//                       ),
//                       TextFormField(
//                         controller: _villageController,
//                         decoration: _buildInputDecoration('ບ້ານ'),
//                         enabled: !_isLoading,
//                         validator: (value) =>
//                             value!.isEmpty ? 'ກະລຸນາປ້ອນບ້ານ' : null,
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   // District Field
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         'ເມືອງ',
//                         style: TextStyle(fontSize: 16),
//                       ),
//                       TextFormField(
//                         controller: _districtController,
//                         decoration: _buildInputDecoration('ເມືອງ'),
//                         enabled: !_isLoading,
//                         validator: (value) =>
//                             value!.isEmpty ? 'ກະລຸນາປ້ອນເມືອງ' : null,
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   // Province Field
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         'ແຂວງ',
//                         style: TextStyle(fontSize: 16),
//                       ),
//                       DropdownButtonFormField<String>(
//                         value: _province,
//                         decoration: _buildInputDecoration('ແຂວງ'),
//                         items: provinces.map((province) {
//                           return DropdownMenuItem<String>(
//                             value: province,
//                             child: Text(province),
//                           );
//                         }).toList(),
//                         onChanged: _isLoading
//                             ? null
//                             : (value) {
//                                 _safeSetState(() {
//                                   _province = value;
//                                 });
//                               },
//                         validator: (value) =>
//                             value == null ? 'ກະລຸນາເລືອກແຂວງ' : null,
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   // Gender Field
//                   Row(
//                     children: [
//                       const Text(
//                         'ເພດ:',
//                         style: TextStyle(fontSize: 16),
//                       ),
//                       Expanded(
//                         child: RadioListTile<String>(
//                           title: const Text('ຊາຍ'),
//                           value: 'ຊາຍ',
//                           groupValue: _gender,
//                           onChanged: _isLoading
//                               ? null
//                               : (value) {
//                                   _safeSetState(() {
//                                     _gender = value;
//                                   });
//                                 },
//                         ),
//                       ),
//                       Expanded(
//                         child: RadioListTile<String>(
//                           title: const Text('ຍິງ'),
//                           value: 'ຍິງ',
//                           groupValue: _gender,
//                           onChanged: _isLoading
//                               ? null
//                               : (value) {
//                                   _safeSetState(() {
//                                     _gender = value;
//                                   });
//                                 },
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 10),
//                   // Birthday Field
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       const Text(
//                         'ວັນເດືອນປີເກີດ',
//                         style: TextStyle(fontSize: 16),
//                       ),
//                       TextFormField(
//                         controller: _birthdayController,
//                         decoration: _buildInputDecoration('ວັນເດືອນປີເກີດ').copyWith(
//                           prefixIcon: IconButton(
//                             icon: const Icon(Icons.calendar_today),
//                             onPressed: _isLoading ? null : _showDatePicker,
//                           ),
//                         ),
//                         readOnly: true, // Prevent manual editing
//                         onTap: _isLoading ? null : _showDatePicker,
//                         validator: (value) =>
//                             value!.isEmpty ? 'ກະລຸນາເລືອກວັນເດືອນປີເກີດ' : null,
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 20),
//                   // Buttons
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                     children: [
//                       ElevatedButton(
//                         onPressed: _isLoading ? null : _saveOwnerToFirestore,
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: widget.isEditMode
//                               ? const Color.fromARGB(255, 90, 114, 235)
//                               : const Color.fromARGB(255, 8, 39, 239),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10.0),
//                           ),
//                         ),
//                         child: Text(
//                           widget.isEditMode ? 'ແກ້ໄຂ' : 'ບັນທຶກ',
//                           style: const TextStyle(fontSize: 16, color: Colors.white),
//                         ),
//                       ),
//                       ElevatedButton(
//                         onPressed: _isLoading ? null : _cancel,
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: const Color.fromARGB(255, 170, 167, 167),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(10.0),
//                           ),
//                         ),
//                         child: const Text(
//                           'ຍົກເລິກ',
//                           style: TextStyle(
//                               fontSize: 16, color: Color.fromARGB(255, 58, 57, 57)),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 20),
//                 ],
//               ),
//             ),
//           ),
//         ),
//         // Loading Overlay
//         if (_isLoading)
//           Container(
//             color: Colors.black54,
//             child: const Center(
//               child: CircularProgressIndicator(),
//             ),
//           ),
//       ],
//     );
//   }
// }