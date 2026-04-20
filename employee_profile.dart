import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_view/photo_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ticket_app/auth/login_screen.dart';

class EmployeeProfile extends StatefulWidget {
  const EmployeeProfile({super.key});

  @override
  State<EmployeeProfile> createState() => _EmployeeProfileState();
}

class _EmployeeProfileState extends State<EmployeeProfile> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  String? _profileImageUrl;
  File? _imageFile;
  bool _isEditing = false;
  bool _isLoading = true;
  String? _empUserDocId; // Store tb_empuser document ID

  final FirebaseFirestore _store = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late String _userId;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _userId = _auth.currentUser?.uid ?? '';
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      User? currentUser = _auth.currentUser;
      if (currentUser != null) {
        String? userEmail = currentUser.email;

        // Fetch user data from tb_empuser
        QuerySnapshot employeeQuery = await _store
            .collection('tb_empuser')
            .where('uid', isEqualTo: _userId)
            .limit(1)
            .get();

        if (employeeQuery.docs.isEmpty) {
          _showErrorSnackBar('User not found in employee database');
          return;
        }

        var doc = employeeQuery.docs.first;
        _empUserDocId = doc.id;
        Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;

        if (mounted) {
          setState(() {
            _nameController.text = userData['_username'] ?? '';
            _emailController.text = userData['_email'] ?? userEmail ?? '';
          });
        }

        // Load profile data (including username from tb_profile)
        await _loadProfileData();
      } else {
        _showErrorSnackBar('No user logged in');
      }
    } catch (e) {
      _showErrorSnackBar('Error loading user data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadProfileData() async {
    try {
      DocumentSnapshot doc =
          await _store.collection('tb_profile').doc(_userId).get();

      if (doc.exists && doc.data() is Map<String, dynamic>) {
        Map<String, dynamic> profileData = doc.data()! as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _profileImageUrl = profileData['image'] ?? '';
            // Load username from tb_profile if available, otherwise keep from tb_empuser
            if (profileData['_username'] != null && profileData['_username'].toString().isNotEmpty) {
              _nameController.text = profileData['_username'];
            }
          });
        }
      }
    } catch (e) {
      _showErrorSnackBar('Error loading profile data: $e');
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted && _scaffoldKey.currentContext != null) {
      ScaffoldMessenger.of(_scaffoldKey.currentContext!).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _updateProfile() async {
    if (!mounted) return;

    try {
      String? imageUrl = _profileImageUrl;

      // Update image and username in tb_profile
      if (_imageFile != null) {
        final storageRef =
            FirebaseStorage.instance.ref().child('profile_images/$_userId.jpg');
        await storageRef.putFile(_imageFile!);
        imageUrl = await storageRef.getDownloadURL();
      }

      // Update both image and username in tb_profile
      await _store.collection('tb_profile').doc(_userId).set({
        'image': imageUrl ?? '',
        '_username': _nameController.text,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Also update username in tb_empuser for consistency
      if (_empUserDocId != null) {
        await _store.collection('tb_empuser').doc(_empUserDocId).update({
          '_username': _nameController.text,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) {
        setState(() {
          _isEditing = false;
          _profileImageUrl = imageUrl;
        });
        _showErrorSnackBar('Profile updated successfully!');
      }
    } catch (e) {
      _showErrorSnackBar('Failed to update profile: $e');
    }
  }

  Future<void> _pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null && mounted) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  void _showZoomableImage() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          height: 400,
          child: PhotoView(
            imageProvider: _imageFile != null
                ? FileImage(_imageFile!)
                : (_profileImageUrl != null && _profileImageUrl!.isNotEmpty
                    ? NetworkImage(_profileImageUrl!)
                    : const AssetImage('images/employee.jpg')) as ImageProvider,
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15.0),
          ),
          contentPadding: const EdgeInsets.only(
            top: 20.0,
            bottom: 16.0,
            left: 16.0,
            right: 16.0,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.help_outline,
                size: 50,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              const Text(
                'ເຈົ້າຕ້ອງການອອກຈາກບໍ?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.normal,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'ຍົກເລິກ',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 26, 19, 243),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                    ),
                    onPressed: () async {
                      try {
                        await _auth.signOut();
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.clear();
                        if (mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                                builder: (context) => const LoginScreen()),
                            (Route<dynamic> route) => false,
                          );
                        }
                      } catch (e) {
                        _showErrorSnackBar('Error signing out: $e');
                      }
                    },
                    child: const Text(
                      'ອອກຈາກລະບົບ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text(
          'ໂປຣໄຟລພະນັກງານ',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 2, 64, 114),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _isEditing ? Icons.cancel : Icons.edit,
              color: Colors.white,
            ),
            onPressed: () {
              if (mounted) {
                setState(() {
                  _isEditing = !_isEditing;
                });
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: _isEditing ? _pickImage : _showZoomableImage,
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: 60,
                              backgroundImage: _imageFile != null
                                  ? FileImage(_imageFile!)
                                  : (_profileImageUrl != null &&
                                          _profileImageUrl!.isNotEmpty
                                      ? NetworkImage(_profileImageUrl!)
                                      : const AssetImage('images/employee.jpg')) as ImageProvider,
                            ),
                            if (_isEditing)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.blue,
                                    shape: BoxShape.circle,
                                  ),
                                  child: IconButton(
                                    icon: const Icon(Icons.camera_alt,
                                        color: Colors.white, size: 20),
                                    onPressed: _pickImage,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildEditableField(
                      controller: _nameController,
                      label: 'ຊື່ ແລະ ນາມສະກຸນ',
                      icon: Icons.person,
                      iconColor: const Color.fromARGB(255, 26, 29, 234),
                      fontSize: 18,
                      readOnly: !_isEditing,
                    ),
                    _buildEditableField(
                      controller: _emailController,
                      label: 'ອີເມວ',
                      icon: Icons.email,
                      iconColor: Colors.grey, // Changed to grey to show it's disabled
                      fontSize: 16,
                      readOnly: true, // Always read-only now
                      keyboardType: TextInputType.emailAddress,
                      isDisabled: true, // New parameter to show it's disabled
                    ),
                    const SizedBox(height: 20),
                    if (_isEditing)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          TextButton(
                            onPressed: () {
                              if (mounted) {
                                setState(() {
                                  _isEditing = false;
                                  _loadUserData();
                                });
                              }
                            },
                            child: const Text(
                              'ຍົກເລິກ',
                              style: TextStyle(
                                color: Color.fromARGB(255, 59, 58, 58),
                                fontSize: 16,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _updateProfile,
                            child: const Text(
                              'ບັນທຶກ',
                              style: TextStyle(
                                color: Color.fromARGB(255, 5, 12, 212),
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                          onPressed: () => _showLogoutDialog(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(255, 236, 21, 6),
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 123),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'ອອກຈາກລະບົບ',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14.2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildEditableField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = true,
    double fontSize = 16,
    Color iconColor = Colors.black,
    bool isDisabled = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: readOnly,
        enabled: !isDisabled, // Disable the field if isDisabled is true
        style: TextStyle(
          fontSize: fontSize,
          color: isDisabled ? Colors.grey : Colors.black, // Grey text for disabled fields
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: isDisabled ? Colors.grey : null, // Grey label for disabled fields
          ),
          prefixIcon: Icon(icon, color: iconColor),
          border: const OutlineInputBorder(),
          disabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: Colors.grey.shade300), // Light grey border for disabled
          ),
        ),
      ),
    );
  }
}