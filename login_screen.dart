import 'dart:io'; // For InternetAddress and SocketException
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:ticket_app/components/employee_screen.dart';
import 'package:ticket_app/components/home.dart';
import 'package:ticket_app/components/owner_screen.dart'; // Correct import

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Connectivity _connectivity = Connectivity(); // Initialize Connectivity

  bool _isPasswordVisible = false;
  bool _rememberMe = false;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = false; // Added to show loading state

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _usernameController.text = prefs.getString('username') ?? '';
      _passwordController.text = prefs.getString('password') ?? '';
      _rememberMe = prefs.getBool('rememberMe') ?? false;
    });
  }

  Future<void> _saveCredentials(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', username);
    await prefs.setString('password', password);
    await prefs.setBool('rememberMe', _rememberMe);
  }

  Future<void> _clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('username');
    await prefs.remove('password');
    await prefs.remove('rememberMe');
  }

  // Improved network check
  Future<bool> _checkInternetConnection() async {
    try {
      var connectivityResult = await _connectivity.checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        return false;
      }
      // Simplified to rely on connectivity_plus result
      return true;
    } catch (e) {
      print("Connectivity check failed: $e");
      return false; // Fallback to false if any error occurs
    }
  }

  Future<void> _login() async {
    if (_formKey.currentState?.validate() ?? false) {
      if (!mounted) return;

      // Check internet connection before proceeding
      if (!await _checkInternetConnection()) {
        _showErrorDialog('ບໍ່ມີຄວາມສາມາດເຊື່ອມຕໍ່ອິນເຕີເນັດ. ກະລຸນາກວດສອບການເຊື່ອມຕໍ່.');
        return;
      }

      setState(() => _isLoading = true); // Show loading indicator
      try {
        String input = _usernameController.text.trim();
        String password = _passwordController.text.trim();

        bool isEmail = input.contains('@');
        String? email;
        QuerySnapshot userQuery;
        String displayName = input; // Default to input as display name

        // Check if the input is an email or username
        if (isEmail) {
          email = input; // Directly assign email if input is an email
        } else {
          // Search in tb_user collection for the username
          userQuery = await _firestore
              .collection('tb_user')
              .where('_username', isEqualTo: input)
              .limit(1) // Optimize query with limit
              .get();

          if (userQuery.docs.isEmpty) {
            // Search in tb_empuser collection for the username
            userQuery = await _firestore
                .collection('tb_empuser')
                .where('_username', isEqualTo: input)
                .limit(1) // Optimize query with limit
                .get();

            if (userQuery.docs.isEmpty) {
              if (mounted) {
                _showErrorDialog('ຊື່ບໍ່ຖຶກຕ້ອງ');
              }
              return;
            }
          }

          // Get the email from Firestore
          email = userQuery.docs.first.get('_email') as String?;
          if (email == null || email.isEmpty) {
            if (mounted) {
              _showErrorDialog('ບໍ່ພົບອີເມວຂອງຜູ້ໃຊ້');
            }
            return;
          }
        }

        // Ensure email is not null before proceeding
        UserCredential userCredential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        // Fetch user role from Firestore
        var userDoc = await _firestore
            .collection('tb_user')
            .where('uid', isEqualTo: userCredential.user!.uid)
            .limit(1) // Optimize query
            .get();

        if (userDoc.docs.isEmpty) {
          userDoc = await _firestore
              .collection('tb_empuser')
              .where('uid', isEqualTo: userCredential.user!.uid)
              .limit(1) // Optimize query
              .get();
        }

        if (userDoc.docs.isEmpty) {
          throw Exception('ບໍ່ພົບຂໍ້ມູນຜູ້ໃຊ້');
        }

        // Get user's full name if available, otherwise use username
        if (userDoc.docs.first.data().containsKey('_name')) {
          displayName = userDoc.docs.first.get('_name') as String? ?? displayName;
        }

        String role = userDoc.docs.first.get('role') as String;
        debugPrint('User role: $role');

        // Save or clear credentials based on "Remember Me"
        if (_rememberMe) {
          _saveCredentials(input, password);
        } else {
          _clearCredentials();
        }

        // Save display username
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('display_username', displayName);

        // Navigate based on role
        if (mounted) {
          if (role == 'ຜູ້ຈັດການ') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Home()),
            );
          } else if (role == 'ເຈົ້າຂອງເຮືອບັກ') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const OwnerScreen()),
            );
          } else if (role == 'ພະນັກງານ') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const EmployeeScreen()),
            );
          } else {
            _showErrorDialog('ທ່ານບໍ່ມີສິດທິເຂົ້າສູ່ລະບົບນີ້');
          }
        }
      } on FirebaseAuthException catch (e) {
        String errorMessage;
        switch (e.code) {
          case 'wrong-password':
            errorMessage = 'ລະຫັດຜ່ານຂອງທ່ານບໍ່ຖຶກຕ້ອງ. ກະລຸນາລອງໃໝ່.';
            break;
          case 'invalid-credential':
            errorMessage = 'ລະຫັດຜ່ານບໍ່ຖຶກຕ້ອງ, ກະລຸນາປ້ອນໃໝ່.';
            break;
          case 'user-disabled':
            errorMessage = 'ບັນຊີນີ້ຖືກປິດໃຊ້ງານ. ກະລຸນາຕິດຕໍ່ຝ່າຍສະໜັບສະໜູນ.';
            break;
          case 'user-not-found':
            errorMessage = 'ບໍ່ພົບຜູ້ໃຊ້. ກະລຸນາກວດເບິ່ງຊື່ຜູ້ໃຊ້ ຫລື ອີເມວ.';
            break;
          case 'invalid-email':
            errorMessage = 'ທີ່ຢູ່ອີເມວບໍ່ຖຶກຕ້ອງ. ກະລຸນາກວດເບິ່ງ ແລະ ລອງໃໝ່.';
            break;
          case 'operation-not-allowed':
            errorMessage =
                'ການເຂົ້າລະບົບດ້ວຍອີເມວ/ລະຫັດຜ່ານຖືກປິດໃຊ້ງານ. ກະລຸນາຕິດຕໍ່ຝ່າຍສະໜັບສະໜູນ.';
            break;
          case 'too-many-requests':
            errorMessage = 'ມີຄວາມພະຍາຍາມຫຼາຍເກີນໄປ. ກະລຸນາລອງໃໝ່ໃນພາຍຫຼັງ.';
            break;
          default:
            errorMessage = 'ເກີດຂໍ້ຜິດພາດ: ${e.message}';
        }
        if (mounted) _showErrorDialog(errorMessage);
      } on SocketException catch (_) {
        if (mounted) _showErrorDialog('ບໍ່ສາມາດເຊື່ອມຕໍ່ກັບເຊີເວີ. ກະລຸນາກວດສອບອິນເຕີເນັດ.');
      } catch (e) {
        print("ຂໍ້ຜິດພາດທົ່ວໄປ: $e");
        if (mounted) _showErrorDialog('ເກີດຂໍ້ຜິດພາດທີ່ຄາດບໍ່ເຖິງ.');
      } finally {
        if (mounted) setState(() => _isLoading = false); // Hide loading indicator
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ລະຫັດຜິດພາດ'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: Colors.red,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 10),
                Image.asset('images/person_login.jpg', height: 280),
                const Center(
                  child: Text(
                    'ເຂົ້າສູ່ລະບົບ',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 4, 27, 234),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Form(
                  key: _formKey,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            hintText: "ຊື່ຜູ້ໃຊ້ / ອີເມວ",
                            prefixIcon: const Icon(Icons.person,
                                color: Color.fromARGB(255, 245, 9, 56)),
                            filled: true,
                            fillColor: Colors.grey.shade200,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'ກະລຸນາປ້ອນຊື່ຜູ້ໃຊ້';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: !_isPasswordVisible,
                          decoration: InputDecoration(
                            hintText: "ລະຫັດຜ່ານ",
                            prefixIcon: const Icon(Icons.lock,
                                color: Color.fromARGB(255, 254, 17, 40)),
                            filled: true,
                            fillColor: Colors.grey.shade200,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _isPasswordVisible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                color: Colors.grey,
                              ),
                              onPressed: () {
                                setState(() {
                                  _isPasswordVisible = !_isPasswordVisible;
                                });
                              },
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'ກະລຸນາປ້ອນລະຫັດຜ່ານ';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Checkbox(
                              value: _rememberMe,
                              onChanged: (value) {
                                setState(() {
                                  _rememberMe = value ?? false;
                                });
                              },
                            ),
                            const Text(
                              'ຈື່ຂໍ້ມູນຂອງຂ້ອຍ',
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        GestureDetector(
                          onTap: _isLoading ? null : _login,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              height: 45,
                              width: MediaQuery.of(context).size.width * 0.9,
                              color: _isLoading
                                  ? Colors.grey // Disable button during loading
                                  : const Color.fromARGB(255, 12, 43, 218),
                              child: Center(
                                child: _isLoading
                                    ? const CircularProgressIndicator(
                                        color: Colors.white,
                                      )
                                    : const Text(
                                        "ເຂົ້າສູ່ລະບົບ",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}