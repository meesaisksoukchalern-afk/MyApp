import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Providers
final firestoreProvider = Provider((ref) => FirebaseFirestore.instance);
final authProvider = Provider((ref) => FirebaseAuth.instance);

final empNamesProvider = FutureProvider<List<String>>((ref) async {
  try {
    final snapshot = await ref.watch(firestoreProvider).collection('tb_emp').get();
    return snapshot.docs
        .map((doc) => doc['emp_name'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
  } catch (e) {
    debugPrint('Error fetching employee names: $e');
    return [];
  }
});

final licenseProvider = FutureProvider<List<String>>((ref) async {
  try {
    // 🔁 Changed from tb_fer to tb_owner
    final snapshot = await ref.watch(firestoreProvider).collection('tb_queue').get();
    return snapshot.docs
        .map((doc) => doc['licenseplate'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
  } catch (e) {
    debugPrint('Error fetching license plates from tb_owner: $e');
    return [];
  }
});

final userListProvider =
    StateNotifierProvider<UserListNotifier, AsyncValue<List<UserModel>>>((ref) {
  return UserListNotifier(
    firestore: ref.watch(firestoreProvider),
    auth: ref.watch(authProvider),
  );
});

final searchQueryProvider = StateProvider<String>((ref) => '');
final searchControllerProvider =
    StateProvider<TextEditingController>((ref) => TextEditingController());

final passwordResetProvider = FutureProvider.family<void, String>((ref, email) async {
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
  final String? empName;
  final String role;
  final String? uid;
  final String? licenseplate;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.password,
    this.empName,
    required this.role,
    this.uid,
    this.licenseplate,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      id: id,
      username: map['_username'] ?? '',
      email: map['_email'] ?? '',
      password: map['_password'] ?? '',
      empName: map['emp_name'] as String?,
      role: map['role'] ?? 'ຜູ້ໃຊ້',
      uid: map['uid'] as String?,
      licenseplate: map['licenseplate'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      '_username': username,
      '_email': email,
      '_password': password,
      'emp_name': empName,
      'role': role,
      'uid': uid,
      'licenseplate': licenseplate,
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
      _subscription = firestore.collection("tb_empuser").snapshots().listen((snapshot) {
        final users = snapshot.docs
            .map((doc) =>
                UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList();
        state = AsyncValue.data(users);
      }, onError: (error) {
        state = AsyncValue.error(error, StackTrace.current);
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
      await firestore.collection("tb_empuser").add({
        ...user.toMap(),
        'uid': userCredential.user?.uid,
      });
    } catch (e) {
      throw Exception('Failed to add user: $e');
    }
  }

  Future<void> updateUser(UserModel user, String currentPassword, String oldEmail) async {
    try {
      final oldUserDoc = await firestore.collection("tb_empuser").doc(user.id).get();
      final oldUserData = oldUserDoc.data();

      if (oldUserData != null) {
        final oldEmail = oldUserData['_email'] as String?;
        final oldPassword = oldUserData['_password'] as String?;
        final uid = oldUserData['uid'] as String?;

        final isEmailChanged = oldEmail != null && oldEmail != user.email;
        final isPasswordChanged = user.password.isNotEmpty && oldPassword != user.password;

        if (uid != null && (isEmailChanged || isPasswordChanged)) {
          UserCredential userCredential = await auth.signInWithEmailAndPassword(
            email: oldEmail ?? user.email,
            password: currentPassword,
          );

          User? firebaseUser = userCredential.user;

          if (firebaseUser != null) {
            final credential = EmailAuthProvider.credential(
              email: oldEmail ?? user.email,
              password: currentPassword,
            );

            await firebaseUser.reauthenticateWithCredential(credential);

            if (isEmailChanged) {
              await firebaseUser.updateEmail(user.email);
            }

            if (isPasswordChanged) {
              await firebaseUser.updatePassword(user.password);
            }
          }
        }

        final updatedUserMap = user.toMap();
        if (!isPasswordChanged) {
          updatedUserMap['_password'] = oldPassword;
        }

        await firestore.collection("tb_empuser").doc(user.id).update(updatedUserMap);
      } else {
        throw Exception('Old user data not found');
      }
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  Future<void> deleteUser(String id) async {
    try {
      final userDoc = await firestore.collection("tb_empuser").doc(id).get();
      final userData = userDoc.data();

      if (userData != null) {
        final uid = userData['uid'] as String?;
        if (uid != null) {
          final adminUser = auth.currentUser;
          if (adminUser != null && adminUser.uid == uid) {
            await adminUser.delete();
          }
        }
      }

      await firestore.collection("tb_empuser").doc(id).delete();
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

class UserEmp extends ConsumerWidget {
  const UserEmp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchController = ref.watch(searchControllerProvider);
    final userListAsync = ref.watch(userListProvider);
    final searchQuery = ref.watch(searchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ຈັດການຜູ້ໃຊ້',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Color.fromARGB(255, 61, 5, 244),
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
                if (users.isEmpty) {
                  return const Center(child: Text("No users found in the system"));
                }

                final filteredUsers = users.where((user) =>
                    user.username.toLowerCase().contains(searchQuery.toLowerCase()) ||
                    user.email.toLowerCase().contains(searchQuery.toLowerCase())).toList();

                return ListView.builder(
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    return Card(
                      margin:
                          const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        title: Text(
                          "ຊື່: ${user.username}",
                          style: const TextStyle(fontSize: 16, color: Colors.blue),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("ລະຫັດຜ່ານ: ${user.password}"),
                            Text("ອີເມວ: ${user.email}"),
                            Text("ເລກປ້າຍ: ${user.licenseplate ?? 'N/A'}"),
                            if (user.empName != null && user.empName!.isNotEmpty)
                              Text("ພະນັກງານ: ${user.empName}"),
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
                                leading:
                                    Icon(Icons.edit_sharp, color: Colors.blue),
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
    final usernameController = TextEditingController(text: user?.username ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final passwordController = TextEditingController();
    final currentPasswordController = TextEditingController();

    String? selectedEmpName = user?.empName;
    String? selectedLicensePlate = user?.licenseplate;
    String selectedRole = user?.role ?? 'ພະນັກງານ';

    bool isPasswordVisible = false;
    bool isCurrentPasswordVisible = false;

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
                    enabled: true,
                    validator: (value) {
                      if (value?.isEmpty ?? true) return 'ກະລຸນາປ້ອນອີເມວ';
                      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value!)) {
                        return 'ກະລຸນາປ້ອນອີເມວທີ່ຖືກຕ້ອງ';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  if (user != null) ...[
                    Text('ລະຫັດຜ່ານປັດຈຸບັນ', style: const TextStyle(fontSize: 16)),
                    TextFormField(
                      controller: currentPasswordController,
                      decoration: _buildInputDecoration('ລະຫັດຜ່ານປັດຈຸບັນ').copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            isCurrentPasswordVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () => setState(() =>
                              isCurrentPasswordVisible = !isCurrentPasswordVisible),
                        ),
                      ),
                      obscureText: !isCurrentPasswordVisible,
                      validator: (value) {
                        final isEmailChanged = emailController.text != user!.email;
                        final isPasswordChanged = passwordController.text.isNotEmpty;
                        if ((isEmailChanged || isPasswordChanged) &&
                            (value?.isEmpty ?? true)) {
                          return 'ກະລຸນາປ້ອນລະຫັດຜ່ານປັດຈຸບັນ';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    Text('ລະຫັດຜ່ານໃໝ່ (ຖ້າຕ້ອງການປ່ຽນ)',
                        style: const TextStyle(fontSize: 16)),
                    TextFormField(
                      controller: passwordController,
                      decoration: _buildInputDecoration('ລະຫັດຜ່ານໃໝ່').copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            isPasswordVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () =>
                              setState(() => isPasswordVisible = !isPasswordVisible),
                        ),
                      ),
                      obscureText: !isPasswordVisible,
                      validator: (value) {
                        if (value != null && value.isNotEmpty && value.length < 6) {
                          return 'ຕ້ອງມີຢ່າງນ້ອຍ 6 ຕົວອັກສອນ';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () async {
                        try {
                          await ref.read(passwordResetProvider(user.email).future);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('ສົ່ງອີເມວຣີເຊັດລະຫັດຜ່ານສຳເລັດ')),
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
                  ] else ...[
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
                          onPressed: () =>
                              setState(() => isPasswordVisible = !isPasswordVisible),
                        ),
                      ),
                      obscureText: !isPasswordVisible,
                      validator: (value) {
                        if (value?.isEmpty ?? true) {
                          return 'ກະລຸນາປ້ອນລະຫັດຜ່ານ';
                        }
                        if (value != null && value.length < 6) {
                          return 'ຕ້ອງມີຢ່າງນ້ອຍ 6 ຕົວອັກສອນ';
                        }
                        return null;
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  // 🚗 License Plate Dropdown - Now uses tb_owner
                  Consumer(
                    builder: (context, ref, child) {
                      final licenseAsync = ref.watch(licenseProvider);
                      return licenseAsync.when(
                        data: (licenses) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('ເລກປ້າຍ', style: TextStyle(fontSize: 16)),
                            DropdownButtonFormField<String?>(
                              value: licenses.contains(selectedLicensePlate)
                                  ? selectedLicensePlate
                                  : null,
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('ບໍ່ມີເລກປ້າຍ'),
                                ),
                                ...licenses.map((license) => DropdownMenuItem(
                                      value: license,
                                      child: Text(license),
                                    )),
                              ],
                              onChanged: (value) =>
                                  setState(() => selectedLicensePlate = value),
                              decoration: _buildInputDecoration('ເລືອກເລກປ້າຍ'),
                            ),
                          ],
                        ),
                        loading: () => const CircularProgressIndicator(),
                        error: (error, _) => Text('Error: $error',
                            style: const TextStyle(color: Colors.red)),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  // 👨‍💼 Employee Name Dropdown - Still uses tb_emp
                  Consumer(
                    builder: (context, ref, child) {
                      final empNamesAsync = ref.watch(empNamesProvider);
                      return empNamesAsync.when(
                        data: (empNames) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('ພະນັກງານ', style: TextStyle(fontSize: 16)),
                            DropdownButtonFormField<String?>(
                              value: empNames.contains(selectedEmpName)
                                  ? selectedEmpName
                                  : null,
                              items: [
                                const DropdownMenuItem(
                                  value: null,
                                  child: Text('ບໍ່ມີພະນັກງານ'),
                                ),
                                ...empNames.map((name) => DropdownMenuItem(
                                      value: name,
                                      child: Text(name),
                                    )),
                              ],
                              onChanged: (value) =>
                                  setState(() => selectedEmpName = value),
                              decoration: _buildInputDecoration('ເລືອກພະນັກງານ'),
                            ),
                          ],
                        ),
                        loading: () => const CircularProgressIndicator(),
                        error: (error, _) => Text('Error: $error',
                            style: const TextStyle(color: Colors.red)),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ສິດທິ', style: TextStyle(fontSize: 16)),
                      DropdownButtonFormField<String>(
                        value: const ['ພະນັກງານ', 'ເຈົ້າຂອງເຮືອບັກ']
                                .contains(selectedRole)
                            ? selectedRole
                            : 'ພະນັກງານ',
                        items: const [
                          DropdownMenuItem(
                              value: 'ພະນັກງານ', child: Text('ພະນັກງານ')),
                          DropdownMenuItem(
                              value: 'ເຈົ້າຂອງເຮືອບັກ',
                              child: Text('ເຈົ້າຂອງເຮືອບັກ')),
                        ],
                        onChanged: (value) =>
                            setState(() => selectedRole = value ?? 'ພະນັກງານ'),
                        decoration: _buildInputDecoration('ເລືອກສິດທິ'),
                        validator: (value) =>
                            value == null ? 'ກະລຸນາເລືອກສິດທິ' : null,
                      ),
                    ],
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
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final newUser = UserModel(
                    id: user?.id ?? '',
                    username: usernameController.text,
                    email: emailController.text,
                    password: passwordController.text.isNotEmpty
                        ? passwordController.text
                        : user?.password ?? '',
                    empName: selectedEmpName,
                    role: selectedRole,
                    licenseplate: selectedLicensePlate,
                    uid: user?.uid,
                  );
                  try {
                    if (user == null) {
                      await ref.read(userListProvider.notifier).addUser(newUser);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('ເພີ່ມຜູ້ໃຊ້ສຳເລັດ')),
                        );
                      }
                    } else {
                      await ref.read(userListProvider.notifier).updateUser(
                            newUser,
                            currentPasswordController.text,
                            user.email,
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('ອັບເດດຜູ້ໃຊ້ສຳເລັດ')),
                        );
                      }
                    }
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('ເກີດຂໍ້ຜິດພາດ: $e')),
                      );
                    }
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 24, 6, 224)),
              child: const Text('ບັນທຶກ', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}