import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ticket_app/admin/add_owner.dart';
import 'package:ticket_app/admin/queue.dart';
import 'package:ticket_app/admin/service.dart';
import 'package:ticket_app/auth/login_screen.dart';
import 'package:ticket_app/auth/user.dart';

// App Page Enum
enum AppPage {
  addowner('ເຈົ້າຂອງເຮືອບັກ'),
  queue('ອອກຄິວ'),
  service('ຄ່າບໍລິການ'),
  user('ຜູ້ໃຊ້');

  final String label;
  const AppPage(this.label);
}

class Home extends ConsumerWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Return an instance of _HomeContent with const constructor
    return const _HomeContent();
  }
}

class _HomeContent extends StatefulWidget {
  // Add const constructor
  const _HomeContent({Key? key}) : super(key: key);

  @override
  _HomeContentState createState() => _HomeContentState();
}

class _HomeContentState extends State<_HomeContent> {
  File? _image;
  String _username = "User";

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Use display_username key for showing the logged-in user's name
      _username = prefs.getString('display_username') ?? "User";
      final imagePath = prefs.getString('image_path');
      if (imagePath != null) {
        _image = File(imagePath);
      }
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? pickedFile =
        await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('image_path', pickedFile.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            // color: const Color(0xFFE91E63),
            color: Color.fromARGB(255, 43, 6, 225),
            child: SafeArea(
              child: Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundImage:
                            _image != null ? FileImage(_image!) : null,
                        child: _image == null
                            ? const Icon(
                                Icons.person,
                                size: 40,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _pickImage,
                          child: const CircleAvatar(
                            radius: 15,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.edit,
                              color:Color.fromARGB(255, 26, 19, 247),
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      _username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    child: IconButton(
                      icon: const Icon(
                        Icons.logout,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: () => _showLogoutDialog(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
            Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(30.0),
              crossAxisCount: 3,
              childAspectRatio: 0.75,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: AppPage.values.map((page) {
              IconData iconData;
              Color iconColor;
              switch (page) {
                case AppPage.addowner:
                iconData = Icons.person_add_alt_1_outlined;
                iconColor = const Color.fromARGB(255, 36, 97, 241);
                break;
                case AppPage.queue:
                iconData = Icons.queue;
                iconColor = const Color.fromARGB(255, 36, 97, 241);
                break;
                case AppPage.service:
                iconData = Icons.car_repair;
                iconColor = const Color.fromARGB(255, 36, 97, 241);
                break;
                case AppPage.user:
                iconData = Icons.people;
                iconColor = const Color.fromARGB(255, 36, 97, 241);
                break;
              }
              return _buildGridItem(page, iconData, iconColor);
              }).toList(),
            ),
            ),
          ],
          ),
        );
        }

        Widget _buildGridItem(AppPage page, IconData iconData, Color iconColor) {
        return InkWell(
          onTap: () => _pushPage(context, page),
          child: LayoutBuilder(
          builder: (context, constraints) {
            return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                iconData,
                color: iconColor,
                size: constraints.maxWidth * 0.6,
              ),
              ),
              const SizedBox(height: 4),
              Text(
              page.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
              ),
            ],
            );
          },
          ),
        );
        }

        void _pushPage(BuildContext context, AppPage page) {
        switch (page) {
          case AppPage.addowner:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddOwner()),
          );
          break;
          case AppPage.queue:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => Queue()),
          );
          break;
          case AppPage.service:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const Service()),
          );
          break;
          case AppPage.user:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const User()),
          );
          break;
        }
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
                color: const Color.fromARGB(255, 244, 13, 13),
              ),
              const SizedBox(height: 16),
              const Text(
                'ເຈົ້າຕ້ອງການອອກຈາກລະບົບບໍ່ ?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 246, 8, 8),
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
                        color: Color.fromARGB(221, 248, 246, 246),
                        fontSize: 16,
                        fontWeight: FontWeight.bold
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
                    onPressed: () {
                      // Clear display username when logging out
                      SharedPreferences.getInstance().then((prefs) {
                        prefs.remove('display_username');
                      });

                      Navigator.of(context).pop();
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const LoginScreen()),
                      );
                    },
                    child: const Text(
                      'ອອກຈາກລະບົບ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold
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
}
