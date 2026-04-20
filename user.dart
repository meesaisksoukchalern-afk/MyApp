// import 'dart:async';
// import 'dart:typed_data';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:pdf/pdf.dart';
// import 'package:pdf/widgets.dart' as pw;
// import 'package:printing/printing.dart';
// import 'package:flutter/services.dart'; // Import for rootBundle

// // Providers
// final firestoreProvider = Provider((ref) => FirebaseFirestore.instance);
// final authProvider = Provider((ref) => FirebaseAuth.instance);

// final ownerNamesProvider = FutureProvider<List<String>>((ref) async {
//   try {
//     final snapshot =
//         await ref.watch(firestoreProvider).collection('tb_owner').get();
//     final owners = snapshot.docs
//         .map((doc) => doc['name'] as String)
//         .whereType<String>()
//         .toSet() // Remove duplicates
//         .toList();
//     return owners;
//   } catch (e) {
//     debugPrint('Error fetching owners: $e');
//     return [];
//   }
// });

// final userListProvider = StateNotifierProvider<UserListNotifier,
//     AsyncValue<List<UserModel>>>((ref) {
//   return UserListNotifier(
//     firestore: ref.watch(firestoreProvider),
//     auth: ref.watch(authProvider),
//   );
// });

// final searchQueryProvider = StateProvider<String>((ref) => '');
// final searchControllerProvider =
//     StateProvider<TextEditingController>((ref) => TextEditingController());

// // User Model
// class UserModel {
//   final String id;
//   final String username;
//   final String email;
//   final String password;
//   final String? name;
//   final String role;
//   final String? uid;

//   UserModel({
//     required this.id,
//     required this.username,
//     required this.email,
//     required this.password,
//     this.name,
//     required this.role,
//     this.uid,
//   });

//   factory UserModel.fromMap(Map<String, dynamic> map, String id) {
//     return UserModel(
//       id: id,
//       username: map['_username'] ?? '',
//       email: map['_email'] ?? '',
//       password: map['_password'] ?? '',
//       name: map['name'],
//       role: map['role'] ?? 'ເຈົ້າຂອງເຮືອບັກ', // Updated default to a valid role
//       uid: map['uid'],
//     );
//   }

//   Map<String, dynamic> toMap() {
//     return {
//       '_username': username,
//       '_email': email,
//       '_password': password,
//       'name': name,
//       'role': role,
//       'uid': uid,
//     };
//   }
// }

// // User List Notifier
// class UserListNotifier extends StateNotifier<AsyncValue<List<UserModel>>> {
//   final FirebaseFirestore firestore;
//   final FirebaseAuth auth;
//   StreamSubscription<QuerySnapshot>? _subscription;

//   UserListNotifier({required this.firestore, required this.auth})
//       : super(const AsyncValue.loading()) {
//     _fetchUsers();
//   }

//   Future<void> _fetchUsers() async {
//     try {
//       state = const AsyncValue.loading();
//       _subscription?.cancel();
//       _subscription =
//           firestore.collection("tb_user").snapshots().listen((snapshot) {
//         final users = snapshot.docs
//             .map((doc) => UserModel.fromMap(doc.data(), doc.id))
//             .toList();
//         state = AsyncValue.data(users);
//       });
//     } catch (e) {
//       state = AsyncValue.error(e, StackTrace.current);
//     }
//   }

//   Future<void> addUser(UserModel user) async {
//     try {
//       final userCredential = await auth.createUserWithEmailAndPassword(
//         email: user.email,
//         password: user.password,
//       );

//       await firestore.collection("tb_user").add({
//         ...user.toMap(),
//         'uid': userCredential.user?.uid,
//       });
//     } catch (e) {
//       throw Exception('Failed to add user: $e');
//     }
//   }

//   Future<void> updateUser(UserModel user) async {
//     try {
//       // Update Firestore
//       await firestore.collection("tb_user").doc(user.id).update(user.toMap());

//       // Update Firebase Authentication if email is changed
//       final userAuth = auth.currentUser;
//       if (userAuth != null && userAuth.email != user.email) {
//         await userAuth.updateEmail(user.email);
//       }
//     } catch (e) {
//       throw Exception('Failed to update user: $e');
//     }
//   }

//   Future<void> deleteUser(String id) async {
//     try {
//       // Delete from Firestore
//       await firestore.collection("tb_user").doc(id).delete();

//       // Delete from Firebase Authentication
//       final user = auth.currentUser;
//       if (user != null && user.uid == id) {
//         await user.delete();
//       }
//     } catch (e) {
//       throw Exception('Failed to delete user: $e');
//     }
//   }

//   @override
//   void dispose() {
//     _subscription?.cancel();
//     super.dispose();
//   }
// }

// // Delete Dialog
// void showDeleteDialog(BuildContext context, WidgetRef ref, String userId) {
//   showDialog(
//     context: context,
//     builder: (context) => AlertDialog(
//       title: const Text('ຢືນຢັນການລົບ'),
//       content: const Text('ທ່ານຕ້ອງການລົບຂໍ້ມູນຜູ້ໃຊ້ນີ້ ຫຼື ບໍ່?'),
//       actions: [
//         TextButton(
//           onPressed: () => Navigator.pop(context),
//           child: const Text('ຍົກເລີກ'),
//         ),
//         TextButton(
//           onPressed: () async {
//             try {
//               await ref.read(userListProvider.notifier).deleteUser(userId);
//               if (context.mounted) {
//                 Navigator.pop(context);
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   const SnackBar(content: Text('ລົບຂໍ້ມູນສຳເລັດ')),
//                 );
//               }
//             } catch (e) {
//               if (context.mounted) {
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(content: Text('ເກີດຂໍ້ຜິດພາດ: $e')),
//                 );
//               }
//             }
//           },
//           child: const Text('ລົບ', style: TextStyle(color: Colors.red)),
//         ),
//       ],
//     ),
//   );
// }

// // User Screen
// class User extends ConsumerWidget {
//   const User({super.key});

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final searchController = ref.watch(searchControllerProvider);
//     final userListAsync = ref.watch(userListProvider);
//     final searchQuery = ref.watch(searchQueryProvider);
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text(
//           'ຈັດການຜູ້ໃຊ້',
//           style: TextStyle(
//               fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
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
//             style: TextStyle(
//                 fontWeight: FontWeight.bold,
//                 color: Colors.white,
//                 fontSize: 18),
//           ),
//           IconButton(
//             icon: const Icon(Icons.print, color: Colors.white), // Use print icon
//             onPressed: () => userListAsync.whenData((users) {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (context) => PdfPreviewScreen(users: users),
//                 ),
//               );
//             }),
//             tooltip: 'ເບິ່ງລາຍງານ PDF',
//           ),
//         ],
//       ),
//       floatingActionButton: FloatingActionButton(
//         onPressed: () => showUserDialog(context, ref),
//         backgroundColor: Colors.blueAccent,
//         child: const Icon(Icons.add, color: Colors.white),
//       ),
//       body: Column(
//         children: [
//           Padding(
//             padding: const EdgeInsets.all(10.0),
//             child: TextField(
//               controller: searchController,
//               onChanged: (value) =>
//                   ref.read(searchQueryProvider.notifier).state = value,
//               decoration: InputDecoration(
//                 hintText: "ຄົ້ນຫາ...",
//                 border: OutlineInputBorder(
//                   borderRadius: BorderRadius.circular(10),
//                   borderSide: BorderSide.none,
//                 ),
//                 filled: true,
//                 fillColor: Colors.grey.shade200,
//                 prefixIcon: const Icon(Icons.search, color: Colors.grey),
//                 suffixIcon: searchController.text.isNotEmpty
//                     ? IconButton(
//                         icon: const Icon(Icons.clear),
//                         onPressed: () {
//                           searchController.clear();
//                           ref.read(searchQueryProvider.notifier).state = '';
//                         },
//                       )
//                     : null,
//               ),
//             ),
//           ),
//           Expanded(
//             child: userListAsync.when(
//               loading: () => const Center(child: CircularProgressIndicator()),
//               error: (error, _) => Center(child: Text('Error: $error')),
//               data: (users) {
//                 final filteredUsers = users.where((user) {
//                   final username = user.username.toLowerCase();
//                   final name = user.name?.toLowerCase() ?? '';
//                   final query = searchQuery.toLowerCase();
//                   return username.contains(query) || name.contains(query);
//                 }).toList();

//                 if (filteredUsers.isEmpty) {
//                   return const Center(child: Text("ບໍ່ມີຂໍ້ມູນໃນລະບົບ"));
//                 }

//                 return ListView.builder(
//                   itemCount: filteredUsers.length,
//                   itemBuilder: (context, index) {
//                     final user = filteredUsers[index];
//                     return Card(
//                       margin: const EdgeInsets.symmetric(
//                           vertical: 4, horizontal: 10),
//                       shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(10)),
//                       child: ListTile(
//                         title: Text(
//                           "ຊື່: ${user.username}",
//                           style: const TextStyle(
//                               fontSize: 16, color: Colors.blue),
//                         ),
//                         subtitle: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("ລະຫັດຜ່ານ: ${user.password}"),
//                             Text("ອີເມວ: ${user.email}"),
//                             if (user.name != null && user.name!.isNotEmpty)
//                               Text("ຜູ້ຄຸມ: ${user.name}"),
//                             Text("ສິດທິ: ${user.role}"),
//                           ],
//                         ),
//                         trailing: PopupMenuButton<String>(
//                           onSelected: (value) {
//                             if (value == 'edit') {
//                               showUserDialog(context, ref, user: user);
//                             } else if (value == 'delete') {
//                               showDeleteDialog(context, ref, user.id);
//                             }
//                           },
//                           itemBuilder: (context) => [
//                             const PopupMenuItem(
//                               value: 'edit',
//                               child: ListTile(
//                                 leading: Icon(Icons.edit_sharp,
//                                     color: Colors.blue),
//                                 title: Text('ແກ້ໄຂ'),
//                               ),
//                             ),
//                             const PopupMenuItem(
//                               value: 'delete',
//                               child: ListTile(
//                                 leading: Icon(Icons.delete, color: Colors.red),
//                                 title: Text('ລົບ'),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     );
//                   },
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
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
//       hintStyle:
//           const TextStyle(color: Color.fromARGB(255, 169, 169, 179)),
//       contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
//     );
//   }

//   void showUserDialog(BuildContext context, WidgetRef ref, {UserModel? user}) {
//     final usernameController =
//         TextEditingController(text: user?.username ?? '');
//     final emailController = TextEditingController(text: user?.email ?? '');
//     final passwordController =
//         TextEditingController(text: user?.password ?? '');
//     String? selectedName = user?.name; // Can be null
//     // Set default to a valid option if user is null, or use existing role if valid
//     String selectedRole =
//         user?.role ?? 'ເຈົ້າຂອງເຮືອບັກ'; // Default to 'Boat Owner'
//     bool isPasswordVisible = false;

//     // If editing an existing user with an invalid role, adjust it
//     if (user != null &&
//         !['ເຈົ້າຂອງເຮືອບັກ', 'ຜູ້ຈັດການ'].contains(selectedRole)) {
//       selectedRole =
//           'ເຈົ້າຂອງເຮືອບັກ'; // Fallback for invalid roles like 'ຜູ້ໃຊ້'
//     }

//     final formKey = GlobalKey<FormState>();
//     showDialog(
//       context: context,
//       builder: (context) => StatefulBuilder(
//         builder: (context, setState) => AlertDialog(
//           title: Text(user == null ? 'ເພີມຜູ້ໃຊ້' : 'ແກ້ໄຂຜູ້ໃຊ້'),
//           content: SingleChildScrollView(
//             child: Form(
//               key: formKey,
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Text('ຊື່ຜູ້ໃຊ້', style: const TextStyle(fontSize: 16)),
//                   TextFormField(
//                     controller: usernameController,
//                     decoration: _buildInputDecoration('ຊື່ຜູ້ໃຊ້'),
//                     validator: (value) =>
//                         value?.isEmpty ?? true ? 'ກະລຸນາປ້ອນຊື່ຜູ້ໃຊ້' : null,
//                   ),
//                   const SizedBox(height: 10),
//                   Text('ອີເມວ', style: const TextStyle(fontSize: 16)),
//                   TextFormField(
//                     controller: emailController,
//                     decoration: _buildInputDecoration('ອີເມວ'),
//                     keyboardType: TextInputType.emailAddress,
//                     enabled: user == null,
//                     validator: (value) {
//                       if (value?.isEmpty ?? true) return 'ກະລຸນາປ້ອນອີເມວ';
//                       if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value!)) {
//                         return 'ກະລຸນາປ້ອນອີເມວທີ່ຖືກຕ້ອງ';
//                       }
//                       return null;
//                     },
//                   ),
//                   const SizedBox(height: 10),
//                   Text('ລະຫັດຜ່ານ', style: const TextStyle(fontSize: 16)),
//                   TextFormField(
//                     controller: passwordController,
//                     decoration: _buildInputDecoration('ລະຫັດຜ່ານ').copyWith(
//                       suffixIcon: IconButton(
//                         icon: Icon(
//                           isPasswordVisible
//                               ? Icons.visibility
//                               : Icons.visibility_off,
//                         ),
//                         onPressed: () => setState(
//                             () => isPasswordVisible = !isPasswordVisible),
//                       ),
//                     ),
//                     obscureText: !isPasswordVisible,
//                     validator: (value) =>
//                         value?.isEmpty ?? true ? 'ກະລຸນາປ້ອນລະຫັດຜ່ານ' : null,
//                   ),
//                   const SizedBox(height: 10),
//                   Consumer(
//                     builder: (context, ref, child) {
//                       final ownersAsync = ref.watch(ownerNamesProvider);
//                       return ownersAsync.when(
//                         data: (owners) {
//                           // Ensure selectedName is in the list of owners
//                           if (selectedName != null &&
//                               !owners.contains(selectedName)) {
//                             selectedName =
//                                 null; // Reset if it's no longer valid
//                           }

//                           return Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Text('ຊື່ຜູ້ຄຸມ',
//                                   style: const TextStyle(fontSize: 16)),
//                               DropdownButtonFormField<String>(
//                                 decoration:
//                                     _buildInputDecoration('ເລືອກຊື່ຜູ້ຄຸມ'),
//                                 value: selectedName,
//                                 items: [
//                                   const DropdownMenuItem(
//                                     value: null,
//                                     child: Text('ບໍ່ມີ'),
//                                   ),
//                                   ...owners.map((name) => DropdownMenuItem(
//                                         value: name,
//                                         child: Text(name),
//                                       )),
//                                 ],
//                                 onChanged: (value) => setState(() {
//                                   selectedName = value;
//                                 }),
//                               ),
//                             ],
//                           );
//                         },
//                         loading: () => const CircularProgressIndicator(),
//                         error: (error, _) => Text('Error: $error'),
//                       );
//                     },
//                   ),
//                   const SizedBox(height: 10),
//                   Text('ສິດທິ', style: const TextStyle(fontSize: 16)),
//                   DropdownButtonFormField<String>(
//                     decoration: _buildInputDecoration('ເລືອກສິດທິ'),
//                     value: selectedRole,
//                     items: const [
//                       DropdownMenuItem(
//                         value: 'ເຈົ້າຂອງເຮືອບັກ',
//                         child: Text('ເຈົ້າຂອງເຮືອບັກ'),
//                       ),
//                       DropdownMenuItem(
//                         value: 'ຜູ້ຈັດການ',
//                         child: Text('ຜູ້ຈັດການ'),
//                       ),
//                     ],
//                     onChanged: (value) => setState(() {
//                       if (value != null) {
//                         selectedRole = value;
//                       }
//                     }),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text('ຍົກເລີກ'),
//             ),
//             TextButton(
//               onPressed: () async {
//                 if (formKey.currentState!.validate()) {
//                   try {
//                     final newUser = UserModel(
//                       id: user?.id ?? '',
//                       username: usernameController.text,
//                       email: emailController.text,
//                       password: passwordController.text,
//                       name: selectedName,
//                       role: selectedRole,
//                       uid: user?.uid,
//                     );

//                     if (user == null) {
//                       await ref
//                           .read(userListProvider.notifier)
//                           .addUser(newUser);
//                     } else {
//                       await ref
//                           .read(userListProvider.notifier)
//                           .updateUser(newUser);
//                     }

//                     if (context.mounted) {
//                       Navigator.pop(context);
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         SnackBar(
//                             content: Text(user == null
//                                 ? 'ເພີ່ມຜູ້ໃຊ້ສຳເລັດ'
//                                 : 'ແກ້ໄຂຜູ້ໃຊ້ສຳເລັດ')),
//                       );
//                     }
//                   } catch (e) {
//                     if (context.mounted) {
//                       ScaffoldMessenger.of(context).showSnackBar(
//                         SnackBar(content: Text('ເກີດຂໍ້ຜິດພາດ: $e')),
//                       );
//                     }
//                   }
//                 }
//               },
//               child: Text(user == null ? 'ເພີ່ມ' : 'ແກ້ໄຂ'),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // PDF Preview Screen
// class PdfPreviewScreen extends StatefulWidget {
//   final List<UserModel> users;
//   const PdfPreviewScreen({Key? key, required this.users}) : super(key: key);

//   @override
//   _PdfPreviewScreenState createState() => _PdfPreviewScreenState();
// }

// class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
//   pw.Font? laoFont;
//   pw.Font? englishFont;
//   Uint8List? logoImage;

//   @override
//   void initState() {
//     super.initState();
//     _loadAssets();
//   }

//   Future<void> _loadAssets() async {
//     // Load fonts
//     final laoFontData = await rootBundle.load("assets/fonts/Phetsarath-Regular.ttf");
//     final englishFontData = await rootBundle.load("assets/fonts/NotoSans-Regular.ttf");
    
//     // Load logo (add your logo.png to assets/images)
//     logoImage = (await rootBundle.load('images/logoreport.jpg')).buffer.asUint8List();

//     setState(() {
//       laoFont = pw.Font.ttf(laoFontData.buffer.asByteData());
//       englishFont = pw.Font.ttf(englishFontData.buffer.asByteData());
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: const Text('ລາຍງານຂໍ້ມູນຜູ້ໃຊ', style: TextStyle(color: Colors.white,fontWeight:FontWeight.bold)),
//         backgroundColor: const Color.fromARGB(255, 61, 5, 244),
//       ),
//       body: laoFont == null || englishFont == null || logoImage == null
//           ? const Center(child: CircularProgressIndicator())
//           : PdfPreview(
//               build: (format) => _generatePdf(
//                 format,
//                 widget.users,
//                 laoFont!,
//                 englishFont!,
//                 logoImage!,
//               ),
//             ),
//     );
//   }
//   Future<Uint8List> _generatePdf(
//   PdfPageFormat format,
//   List<UserModel> users,
//   pw.Font laoFont,
//   pw.Font englishFont,
//   Uint8List logoBytes,
// ) async {
//   final doc = pw.Document();
//   final logo = pw.MemoryImage(logoBytes);

//   doc.addPage(
//     pw.Page(
//       pageFormat: format,
//       build: (pw.Context context) {
//         return pw.Column(
//           crossAxisAlignment: pw.CrossAxisAlignment.center,
//           children: [
//             pw.Container(
//               alignment: pw.Alignment.center,
//               child: pw.Image(logo, width: 80, height: 80),
//             ),
//             pw.SizedBox(height: 5),
//             pw.Text(
//               'ລາຍງານຜູ້ໃຊ້',
//               style: pw.TextStyle(
//                 fontSize: 20,
//                 fontWeight: pw.FontWeight.bold,
//                 font: laoFont,
//               ),
//             ),
//             pw.SizedBox(height: 20),
//             pw.Table.fromTextArray(
//               context: context,
//               headers: [
//                 'ຊື່ຜູ້ໃຊ້',
//                 'ອີເມວ',
//                 'ຊື່ຜູ້ຄຸມ',
//                 'ສິດທິ'
//               ],
//               data: users.map((user) => [
//                 pw.Text(user.username, style: pw.TextStyle(font: englishFont)),
//                 pw.Text(user.email, style: pw.TextStyle(font: englishFont)),
//                 pw.Text(user.name ?? 'N/A', style: pw.TextStyle(font: laoFont)),
//                 pw.Text(user.role, style: pw.TextStyle(font: laoFont)),
//               ]).toList(),
//               headerStyle: pw.TextStyle(font: laoFont, fontSize: 12),
//               cellStyle: pw.TextStyle(font: laoFont, fontSize: 10),
//               headerDecoration: pw.BoxDecoration(
//                 color: PdfColors.grey300,
//               ),
//               cellAlignments: {
//                 0: pw.Alignment.centerLeft,
//                 1: pw.Alignment.centerLeft,
//                 2: pw.Alignment.centerLeft,
//                 3: pw.Alignment.centerLeft,
//               },
//             ),
//             pw.SizedBox(height: 20),
//             _buildReportFooter(laoFont, users.length), // Add total users count here
//           ],
//         );
//       },
//     ),
//   );

//   return doc.save();
// }

// pw.Widget _buildReportFooter(pw.Font laoFont, int totalUsers) {
//   return pw.Align(
//     alignment: pw.Alignment.centerRight,
//     child: pw.Text(
//       'ຈຳນວນຜູ້ໃຊ້ທັງໝົດ: $totalUsers ຄົນ',
//       style: pw.TextStyle(
//         font: laoFont,
//         fontSize: 12,
//         fontWeight: pw.FontWeight.bold,
//       ),
//     ),
//   ); 
// }
//   }
import 'dart:async';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart' show rootBundle;

// Providers
final firestoreProvider = Provider((ref) => FirebaseFirestore.instance);
final authProvider = Provider((ref) => FirebaseAuth.instance);

final ownerNamesProvider = FutureProvider<List<String>>((ref) async {
  try {
    final snapshot =
        await ref.watch(firestoreProvider).collection('tb_owner').get();
    final owners = snapshot.docs
        .map((doc) => doc['name'] as String)
        .whereType<String>()
        .toSet()
        .toList();
    return owners;
  } catch (e) {
    debugPrint('Error fetching owners: $e');
    return [];
  }
});

final userListProvider = StateNotifierProvider<UserListNotifier,
    AsyncValue<List<UserModel>>>((ref) {
  return UserListNotifier(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(authProvider),
  );
});

final searchQueryProvider = StateProvider<String>((ref) => '');
final searchControllerProvider =
    StateProvider<TextEditingController>((ref) => TextEditingController());

final passwordResetProvider =
    FutureProvider.family<void, String>((ref, email) async {
  try {
    await ref.watch(authProvider).sendPasswordResetEmail(email: email);
  } catch (e) {
    throw Exception('Failed to send password reset email: $e');
  }
});

// User Model
class UserModel {
  final String id;
  final String username;
  final String email;
  final String password;
  final String? name;
  final String role;
  final String? uid;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.password,
    this.name,
    required this.role,
    this.uid,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      id: id,
      username: map['_username'] ?? '',
      email: map['_email'] ?? '',
      password: map['_password'] ?? '',
      name: map['name'],
      role: map['role'] ?? 'ເຈົ້າຂອງເຮືອບັກ',
      uid: map['uid'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      '_username': username,
      '_email': email,
      '_password': password,
      'name': name,
      'role': role,
      'uid': uid,
    };
  }
}

// User List Notifier
class UserListNotifier extends StateNotifier<AsyncValue<List<UserModel>>> {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  StreamSubscription<QuerySnapshot>? _subscription;

  UserListNotifier({required this.firestore, required this.auth})
      : super(const AsyncValue.loading()) {
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    try {
      state = const AsyncValue.loading();
      _subscription?.cancel();
      _subscription =
          firestore.collection("tb_user").snapshots().listen((snapshot) {
        final users = snapshot.docs
            .map((doc) => UserModel.fromMap(doc.data(), doc.id))
            .toList();
        state = AsyncValue.data(users);
      });
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> addUser(UserModel user) async {
    try {
      final userCredential = await auth.createUserWithEmailAndPassword(
        email: user.email,
        password: user.password,
      );

      await firestore.collection("tb_user").add({
        ...user.toMap(),
        'uid': userCredential.user?.uid,
      });
    } catch (e) {
      throw Exception('Failed to add user: $e');
    }
  }

  Future<void> updateUser(UserModel user) async {
    try {
      await firestore.collection("tb_user").doc(user.id).update(user.toMap());

      final userAuth = auth.currentUser;
      if (userAuth != null && userAuth.email != user.email) {
        await userAuth.updateEmail(user.email);
      }
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  Future<void> updatePassword(String userId, String newPassword) async {
    try {
      final user = auth.currentUser;
      if (user != null) {
        await user.updatePassword(newPassword);
        await firestore.collection("tb_user").doc(userId).update({
          '_password': newPassword,
        });
      }
    } catch (e) {
      throw Exception('Failed to update password: $e');
    }
  }

  Future<void> deleteUser(String id) async {
    try {
      await firestore.collection("tb_user").doc(id).delete();

      final user = auth.currentUser;
      if (user != null && user.uid == id) {
        await user.delete();
      }
    } catch (e) {
      throw Exception('Failed to delete user: $e');
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

// Delete Dialog
void showDeleteDialog(BuildContext context, WidgetRef ref, String userId) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('ຢືນຢັນການລົບ'),
      content: const Text('ທ່ານຕ້ອງການລົບຂໍ້ມູນຜູ້ໃຊ້ນີ້ ຫຼື ບໍ່?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('ຍົກເລີກ'),
        ),
        TextButton(
          onPressed: () async {
            try {
              await ref.read(userListProvider.notifier).deleteUser(userId);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ລົບຂໍ້ມູນສຳເລັດ')),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('ເກີດຂໍ້ຜິດພາດ: $e')),
                );
              }
            }
          },
          child: const Text('ລົບ', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
}

// User Report Generator
class UserReportGenerator {
  Future<void> generateUserReport(BuildContext context, WidgetRef ref) async {
    debugPrint('Generating user report...');
    try {
      final userListAsync = ref.read(userListProvider);
      if (userListAsync is AsyncData<List<UserModel>>) {
        final users = userListAsync.value;
        if (context.mounted) {
          UserReportGenerator.showReport(context, users);
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ບໍ່ສາມາດດຶງຂໍ້ມູນຜູ້ໃຊ້ໄດ້')),
          );
        }
      }
    } catch (e) {
      debugPrint('Error generating report: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating report: $e')),
        );
      }
    }
  }

  static void showReport(BuildContext context, List<UserModel> users) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserPdfPreviewScreen(users: users),
      ),
    );
  }
}

// User PDF Preview Screen
class UserPdfPreviewScreen extends StatefulWidget {
  final List<UserModel> users;
  const UserPdfPreviewScreen({Key? key, required this.users}) : super(key: key);

  @override
  _UserPdfPreviewScreenState createState() => _UserPdfPreviewScreenState();
}

class _UserPdfPreviewScreenState extends State<UserPdfPreviewScreen> {
  @override
  void dispose() {
    debugPrint('Disposing _UserPdfPreviewScreenState...');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ພິມລາຍງານຜູ້ໃຊ້'),
        backgroundColor: const Color.fromARGB(255, 61, 5, 244),
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.print, color: Colors.white),
            onPressed: () => _printPdf(),
            tooltip: 'ພິມລາຍງານ',
          ),
        ],
      ),
      body: PdfPreview(
        build: (format) => _generatePdf(format),
        pdfFileName:
            'user_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
      ),
    );
  }

  Future<Uint8List> _generatePdf(PdfPageFormat format) async {
    debugPrint('Generating user report PDF...');
    final pdf = pw.Document();

    final phetsarathFontData =
        await rootBundle.load('assets/fonts/Phetsarath-Regular.ttf');
    final phetsarathFont = pw.Font.ttf(phetsarathFontData);
    final notoSansFontData =
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
    final notoSansFont = pw.Font.ttf(notoSansFontData);

    final logoImageData = await _loadImage('images/logoreport.jpg');
    final logoImage = logoImageData != null ? pw.MemoryImage(logoImageData) : null;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(40),
        header: (context) => _buildHeader(
          context,
          phetsarathFont,
          phetsarathFont,
          notoSansFont,
          logoImage,
          format,
        ),
        footer: (context) => _buildFooter(
          context,
          phetsarathFont,
          notoSansFont,
          context.pageNumber,
          context.pagesCount,
        ),
        build: (context) => [
          _buildContent(phetsarathFont, phetsarathFont, notoSansFont),
        ],
      ),
    );

    debugPrint('User report PDF generation completed.');
    return pdf.save();
  }

  Future<Uint8List?> _loadImage(String path) async {
    try {
      final data = await rootBundle.load(path);
      return data.buffer.asUint8List();
    } catch (e) {
      debugPrint('Error loading image $path: $e');
      return null;
    }
  }

  pw.Widget _buildHeader(
    pw.Context context,
    pw.Font phetsarathFont,
    pw.Font phetsarathBoldFont,
    pw.Font notoSansFont,
    pw.MemoryImage? logoImage,
    PdfPageFormat format,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (logoImage != null)
          pw.Image(
            logoImage,
            width: format.width * 0.2,
            height: format.width * 0.2,
          )
        else
          pw.Text(
            'No Logo Available',
            style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
          ),
        pw.SizedBox(height: 10),
        pw.Text(
          'ລາຍງານຂໍ້ມູນຜູ້ໃຊ້',
          style: pw.TextStyle(font: phetsarathBoldFont, fontSize: 24),
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'ວັນທີພິມ: ${DateFormat.yMd('lo_LA').add_Hms().format(DateTime.now())}',
              style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
            ),
            pw.Text(
              'ຈຳນວນຜູ້ໃຊ້: ${widget.users.length} ຄົນ',
              style: pw.TextStyle(font: phetsarathFont, fontSize: 12),
            ),
          ],
        ),
        pw.Divider(),
      ],
    );
  }

  pw.Widget _buildContent(
    pw.Font phetsarathFont,
    pw.Font phetsarathBoldFont,
    pw.Font notoSansFont,
  ) {
    return pw.Column(
      children: [
        pw.Table(
          border: pw.TableBorder.all(),
          columnWidths: {
            0: const pw.FlexColumnWidth(0.8), // ລຳດັບ
            1: const pw.FlexColumnWidth(2.5), // ຊື່ຜູ້ໃຊ້
            2: const pw.FlexColumnWidth(3), // ອີເມວ
            3: const pw.FlexColumnWidth(2.5), // ຜູ້ຄຸມ
            4: const pw.FlexColumnWidth(2), // ສິດທິ
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColors.grey300),
              children: [
                _buildTableHeader('ລຳດັບ', phetsarathBoldFont),
                _buildTableHeader('ຊື່ຜູ້ໃຊ້', phetsarathBoldFont),
                _buildTableHeader('ອີເມວ', phetsarathBoldFont),
                _buildTableHeader('ຜູ້ຄຸມ', phetsarathBoldFont),
                _buildTableHeader('ສິດທິ', phetsarathBoldFont),
              ],
            ),
            ...widget.users.asMap().entries.map((entry) {
              final index = entry.key;
              final user = entry.value;
              return pw.TableRow(
                children: [
                  _buildTableCell('${index + 1}', notoSansFont),
                  _buildTableCell(user.username, notoSansFont),
                  _buildTableCell(user.email, notoSansFont),
                  _buildTableCell(user.name ?? 'N/A', phetsarathFont),
                  _buildTableCell(user.role, phetsarathFont),
                ],
              );
            }).toList(),
          ],
        ),
        pw.SizedBox(height: 20),
      ],
    );
  }

  pw.Widget _buildTableHeader(String text, pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      alignment: pw.Alignment.center,
      child: pw.Text(
        text,
        style: pw.TextStyle(font: font, fontSize: 12),
        textAlign: pw.TextAlign.center,
      ),
    );
  }

  pw.Widget _buildTableCell(String text, pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(font: font, fontSize: 10),
        softWrap: true,
        overflow: pw.TextOverflow.clip,
      ),
    );
  }

  pw.Widget _buildFooter(
    pw.Context context,
    pw.Font phetsarathFont,
    pw.Font notoSansFont,
    int pageNumber,
    int pageCount,
  ) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Text(
        'ໜ້າທີ $pageNumber ຈາກ $pageCount',
        style: pw.TextStyle(font: phetsarathFont, fontSize: 10),
      ),
    );
  }

  Future<Uint8List> _printPdf() async {
    debugPrint('Printing user report PDF...');
    try {
      final pdfData = await _generatePdf(PdfPageFormat.a4);
      await Printing.layoutPdf(
        onLayout: (format) => Future.value(pdfData),
        name:
            'user_report_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
      );
      debugPrint('User report PDF printed successfully.');
      return pdfData;
    } catch (e) {
      debugPrint('Error printing PDF: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ເກີດຂໍ້ຜິດພາດໃບການພິມ: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      rethrow;
    }
  }
}

// User Screen
class User extends ConsumerWidget {
  const User({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchController = ref.watch(searchControllerProvider);
    final userListAsync = ref.watch(userListProvider);
    final searchQuery = ref.watch(searchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ຈັດການຜູ້ໃຊ້',
          style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        backgroundColor: const Color.fromARGB(255, 61, 5, 244),
        actions: [
          const Text(
            'ລາຍງານ',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
          ),
          IconButton(
            icon: const Icon(Icons.article_sharp, color: Colors.white),
            onPressed: () {
              final reportGenerator = UserReportGenerator();
              reportGenerator.generateUserReport(context, ref);
            },
            tooltip: 'ສ້າງ PDF',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showUserDialog(context, ref),
        backgroundColor: Colors.blueAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: TextField(
              controller: searchController,
              onChanged: (value) =>
                  ref.read(searchQueryProvider.notifier).state = value,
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
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          ref.read(searchQueryProvider.notifier).state = '';
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: userListAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Error: $error')),
              data: (users) {
                final filteredUsers = users.where((user) {
                  final username = user.username.toLowerCase();
                  final name = user.name?.toLowerCase() ?? '';
                  final query = searchQuery.toLowerCase();
                  return username.contains(query) || name.contains(query);
                }).toList();

                if (filteredUsers.isEmpty) {
                  return const Center(child: Text("ບໍ່ມີຂໍ້ມູນໃນລະບົບ"));
                }

                return ListView.builder(
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          vertical: 4, horizontal: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        title: Text(
                          "ຊື່: ${user.username}",
                          style: const TextStyle(
                              fontSize: 16, color: Colors.blue),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ລະຫັດຜ່ານ: ${user.password}"),
                            Text("ອີເມວ: ${user.email}"),
                            if (user.name != null && user.name!.isNotEmpty)
                              Text("ຜູ້ຄຸມ: ${user.name}"),
                            Text("ສິດທິ: ${user.role}"),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              showUserDialog(context, ref, user: user);
                            } else if (value == 'delete') {
                              showDeleteDialog(context, ref, user.id);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                leading: Icon(Icons.edit_sharp,
                                    color: Colors.blue),
                                title: Text('ແກ້ໄຂ'),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                leading: Icon(Icons.delete, color: Colors.red),
                                title: Text('ລົບ'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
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
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    );
  }

  void showUserDialog(BuildContext context, WidgetRef ref, {UserModel? user}) {
    final usernameController =
        TextEditingController(text: user?.username ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final passwordController =
        TextEditingController(text: user?.password ?? '');
    final newPasswordController = TextEditingController();
    String? selectedName = user?.name;
    String selectedRole = user?.role ?? 'ເຈົ້າຂອງເຮືອບັກ';
    bool isPasswordVisible = false;
    bool isNewPasswordVisible = false;

    if (user != null &&
        !['ເຈົ້າຂອງເຮືອບັກ', 'ຜູ້ຈັດການ'].contains(selectedRole)) {
      selectedRole = 'ເຈົ້າຂອງເຮືອບັກ';
    }

    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(user == null ? 'ເພີມຜູ້ໃຊ້' : 'ແກ້ໄຂຜູ້ໃຊ້'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ຊື່ຜູ້ໃຊ້', style: const TextStyle(fontSize: 16)),
                  TextFormField(
                    controller: usernameController,
                    decoration: _buildInputDecoration('ຊື່ຜູ້ໃຊ້'),
                    validator: (value) =>
                        value?.isEmpty ?? true ? 'ກະລຸນາປ້ອນຊື່ຜູ້ໃຊ້' : null,
                  ),
                  const SizedBox(height: 10),
                  Text('ອີເມວ', style: const TextStyle(fontSize: 16)),
                  TextFormField(
                    controller: emailController,
                    decoration: _buildInputDecoration('ອີເມວ'),
                    keyboardType: TextInputType.emailAddress,
                    enabled: user == null,
                    validator: (value) {
                      if (value?.isEmpty ?? true) return 'ກະລຸນາປ້ອນອີເມວ';
                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value!)) {
                        return 'ກະລຸນາປ້ອນອີເມວທີ່ຖືກຕ້ອງ';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Text('ລະຫັດຜ່ານ', style: const TextStyle(fontSize: 16)),
                  TextFormField(
                    controller: passwordController,
                    decoration: _buildInputDecoration('ລະຫັດຜ່ານ').copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () => setState(
                            () => isPasswordVisible = !isPasswordVisible),
                      ),
                    ),
                    obscureText: !isPasswordVisible,
                    enabled: user == null,
                    validator: (value) {
                      if (user == null && (value?.isEmpty ?? true)) {
                        return 'ກະລຸນາປ້ອນລະຫັດຜ່ານ';
                      }
                      return null;
                    },
                  ),
                  if (user != null) ...[
                    const SizedBox(height: 10),
                    Text('ລະຫັດຜ່ານໃໝ່', style: const TextStyle(fontSize: 16)),
                    TextFormField(
                      controller: newPasswordController,
                      decoration: _buildInputDecoration('ລະຫັດຜ່ານໃໝ່').copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            isNewPasswordVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () => setState(
                              () => isNewPasswordVisible = !isNewPasswordVisible),
                        ),
                      ),
                      obscureText: !isNewPasswordVisible,
                      validator: (value) {
                        if (value != null &&
                            value.isNotEmpty &&
                            value.length < 6) {
                          return 'ລະຫັດຜ່ານຕ້ອງມີຢ່າງໜ້ອຍ 6 ຕົວອັກສອນ';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () async {
                        try {
                          await ref
                              .read(passwordResetProvider(user.email).future);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('ສົ່ງອີເມວຣີເຊັດລະຫັດຜ່ານສຳເລັດ')),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('ເກີດຂໍ້ຜິດພາດ: $e')),
                            );
                          }
                        }
                      },
                      child: const Text('ສົ່ງລິ້ງຣີເຊັດລະຫັດຜ່ານ'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Consumer(
                    builder: (context, ref, child) {
                      final ownersAsync = ref.watch(ownerNamesProvider);
                      return ownersAsync.when(
                        data: (owners) {
                          if (selectedName != null &&
                              !owners.contains(selectedName)) {
                            selectedName = null;
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('ຊື່ເຈົ້າຂອງເຮືອບັກ',
                                  style: const TextStyle(fontSize: 16)),
                              DropdownButtonFormField<String>(
                                decoration:
                                    _buildInputDecoration('ເລືອກຊື່ເຈົ້າຂອງເຮືອບັກ'),
                                value: selectedName,
                                items: [
                                  const DropdownMenuItem(
                                    value: null,
                                    child: Text('ບໍ່ມີ'),
                                  ),
                                  ...owners.map((name) => DropdownMenuItem(
                                        value: name,
                                        child: Text(name),
                                      )),
                                ],
                                onChanged: (value) => setState(() {
                                  selectedName = value;
                                }),
                              ),
                            ],
                          );
                        },
                        loading: () => const CircularProgressIndicator(),
                        error: (error, _) => Text('Error: $error'),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text('ສິດທິ', style: const TextStyle(fontSize: 16)),
                  DropdownButtonFormField<String>(
                    decoration: _buildInputDecoration('ເລືອກສິດທິ'),
                    value: selectedRole,
                    items: const [
                      DropdownMenuItem(
                        value: 'ເຈົ້າຂອງເຮືອບັກ',
                        child: Text('ເຈົ້າຂອງເຮືອບັກ'),
                      ),
                      DropdownMenuItem(
                        value: 'ຜູ້ຈັດການ',
                        child: Text('ຜູ້ຈັດການ'),
                      ),
                    ],
                    onChanged: (value) => setState(() {
                      if (value != null) {
                        selectedRole = value;
                      }
                    }),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ຍົກເລີກ'),
            ),
            TextButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    final newUser = UserModel(
                      id: user?.id ?? '',
                      username: usernameController.text,
                      email: emailController.text,
                      password: newPasswordController.text.isNotEmpty
                          ? newPasswordController.text
                          : passwordController.text,
                      name: selectedName,
                      role: selectedRole,
                      uid: user?.uid,
                    );

                    if (user == null) {
                      await ref.read(userListProvider.notifier).addUser(newUser);
                    } else {
                      await ref
                          .read(userListProvider.notifier)
                          .updateUser(newUser);
                      if (newPasswordController.text.isNotEmpty) {
                        await ref
                            .read(userListProvider.notifier)
                            .updatePassword(user.id, newPasswordController.text);
                      }
                    }

                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(user == null
                                ? 'ເພີ່ມຜູ້ໃຊ້ສຳເລັດ'
                                : 'ແກ້ໄຂຜູ້ໃຊ້ສຳເລັດ')),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('ເກີດຂໍ້ຜິດພາດ: $e')),
                      );
                    }
                  }
                }
              },
              child: Text(user == null ? 'ເພີ່ມ' : 'ແກ້ໄຂ'),
            ),
          ],
        ),
      ),
    );
  }
}