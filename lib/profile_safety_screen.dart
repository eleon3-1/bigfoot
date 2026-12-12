import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

class ProfileSafetyScreen extends StatefulWidget {
  const ProfileSafetyScreen({super.key});

  @override
  State<ProfileSafetyScreen> createState() =>
      _ProfileSafetyScreenState();
}

class _ProfileSafetyScreenState extends State<ProfileSafetyScreen> {
  final nameController = TextEditingController();
  final contactController = TextEditingController();
  final phoneController = TextEditingController();

  final storage = const FlutterSecureStorage();
  final picker = ImagePicker();

  Uint8List? profilePhoto;

  String visibility = 'Private';
  bool shareLocation = false;
  bool isLoading = true;
  bool isSaving = false;

  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    nameController.dispose();
    contactController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  // Load the saved profile
  Future<void> loadProfile() async {
    try {
      if (user == null) return;

      final savedProfile = await storage.read(
        key: 'bigfoot.profile.v1.${user!.uid}',
      );

      if (!mounted) return;

      if (savedProfile != null) {
        final data = jsonDecode(savedProfile);

        nameController.text = data['fullName'] ?? '';
        contactController.text = data['contactName'] ?? '';
        phoneController.text = data['contactPhone'] ?? '';

        visibility = data['isPublic'] == true
            ? 'Public'
            : 'Private';

        shareLocation = data['shareLocation'] ?? false;

        if (data['photo'] != null) {
          profilePhoto = base64Decode(data['photo']);
        }
      } else {
        nameController.text = user!.displayName ?? '';
      }
    } catch (e) {
      if (mounted) {
        showMessage('Could not load profile');
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // Select a profile picture
  Future<void> selectPhoto() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 80,
        requestFullMetadata: false,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        profilePhoto = bytes;
      });
    } catch (e) {
      if (mounted) {
        showMessage('Could not select photo');
      }
    }
  }

  // Save profile information
  Future<void> saveProfile() async {
    if (user == null || isSaving) return;

    final name = nameController.text.trim();
    final contact = contactController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty) {
      showMessage('Enter your full name');
      return;
    }

    if (contact.isNotEmpty && phone.isEmpty) {
      showMessage('Enter an emergency phone number');
      return;
    }

    if (phone.isNotEmpty && contact.isEmpty) {
      showMessage('Enter an emergency contact name');
      return;
    }

    if (phone.isNotEmpty) {
      final digits = phone.replaceAll(RegExp(r'\D'), '');

      if (digits.length < 7 ||
          digits.length > 15 ||
          !RegExp(r'^\+?[0-9 ().-]+$').hasMatch(phone)) {
        showMessage('Enter a valid phone number');
        return;
      }
    }

    setState(() {
      isSaving = true;
    });

    try {
      final profile = {
        'fullName': name,
        'contactName': contact,
        'contactPhone': phone,
        'isPublic': visibility == 'Public',
        'shareLocation': shareLocation,
        'photo': profilePhoto == null
            ? null
            : base64Encode(profilePhoto!),
      };

      await storage.write(
        key: 'bigfoot.profile.v1.${user!.uid}',
        value: jsonEncode(profile),
      );

      if (mounted) {
        showMessage('Profile saved successfully');
      }
    } catch (e) {
      if (mounted) {
        showMessage('Could not save profile');
      }
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Safety'),
        centerTitle: true,
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Profile picture and full name
                  Row(
                    children: [
                      GestureDetector(
                        onTap: selectPhoto,
                        child: CircleAvatar(
                          radius: 45,
                          backgroundColor: Colors.green.shade100,

                          backgroundImage: profilePhoto != null
                              ? MemoryImage(profilePhoto!)
                              : null,

                          child: profilePhoto == null
                              ? const Icon(
                                  Icons.person,
                                  size: 50,
                                  color: Colors.green,
                                )
                              : null,
                        ),
                      ),

                      const SizedBox(width: 20),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [

                            TextField(
                              controller: nameController,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                suffixIcon: Icon(Icons.edit),
                              ),
                            ),

                            TextButton.icon(
                              onPressed: selectPhoto,
                              icon: const Icon(
                                Icons.add_a_photo_outlined,
                              ),
                              label: const Text('Edit Photo'),
                            ),

                            if (profilePhoto != null)
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    profilePhoto = null;
                                  });
                                },
                                child: const Text(
                                  'Remove Photo',
                                  style: TextStyle(
                                    color: Colors.red,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 35),

                  // Emergency contact
                  const Text(
                    'Emergency Contact',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: contactController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone',
                      prefixIcon: Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 35),

                  // Privacy settings
                  const Text(
                    'Privacy',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                    initialValue: visibility,

                    decoration: const InputDecoration(
                      labelText: 'Profile Visibility',
                      prefixIcon: Icon(Icons.visibility_outlined),
                      border: OutlineInputBorder(),
                    ),

                    items: const [
                      DropdownMenuItem(
                        value: 'Public',
                        child: Text('Public'),
                      ),

                      DropdownMenuItem(
                        value: 'Private',
                        child: Text('Private'),
                      ),
                    ],

                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          visibility = value;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(5),
                    ),

                    child: SwitchListTile(
                      title: const Text('Share Live Location'),
                      subtitle: const Text(
                        'Preference only. Location sharing '
                        'is not connected yet.',
                      ),

                      activeThumbColor: Colors.green,
                      value: shareLocation,

                      onChanged: (value) {
                        setState(() {
                          shareLocation = value;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 35),

                  // Save button
                  Center(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(250, 55),
                      ),

                      onPressed: isSaving ? null : saveProfile,

                      child: Text(
                        isSaving ? 'Saving...' : 'Save',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}