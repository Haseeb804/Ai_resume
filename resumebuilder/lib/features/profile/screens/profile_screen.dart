import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/api_service.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _isSaving = false;

  // Profile fields
  String? _fullName;
  String? _email;
  String? _phone;
  String? _location;
  String? _linkedinUrl;
  String? _githubUrl;
  String? _summary;
  List<String> _skills = [];
  List<Map<String, dynamic>> _experience = [];
  List<Map<String, dynamic>> _education = [];
  List<Map<String, dynamic>> _projects = [];
  List<String> _languages = [];
  List<Map<String, dynamic>> _certifications = [];

  // Controllers for text fields
  final TextEditingController _skillsController = TextEditingController();
  final TextEditingController _languagesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
    });

    final apiService = context.read<ApiService>();
    final authService = context.read<AuthService>();

    try {
      final user = authService.user;
      if (user != null) {
        // Initially fill from auth user info
        setState(() {
          _email = user.email;
          _fullName = user.displayName ?? '';
          // profile pic can be fetched from user.photoURL if needed
        });
      }

      final response = await apiService.getUserProfile();

      if (response != null && response['success'] == true) {
        final profile = response['profile'];
        setState(() {
          _fullName = profile['full_name'] ?? _fullName;
          _email = profile['email'] ?? _email;
          _phone = profile['phone'];
          _location = profile['location'];
          _linkedinUrl = profile['linkedin_url'];
          _githubUrl = profile['github_url'];
          _summary = profile['summary'];
          _skills = List<String>.from(profile['skills'] ?? []);
          _experience = List<Map<String, dynamic>>.from(profile['experience'] ?? []);
          _education = List<Map<String, dynamic>>.from(profile['education'] ?? []);
          _projects = List<Map<String, dynamic>>.from(profile['projects'] ?? []);
          _languages = List<String>.from(profile['languages'] ?? []);
          _certifications = List<Map<String, dynamic>>.from(profile['certifications'] ?? []);

          _skillsController.text = _skills.join(', ');
          _languagesController.text = _languages.join(', ');
        });
      }
    } catch (e) {
      // Handle error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load profile: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    _formKey.currentState!.save();

    setState(() {
      _isSaving = true;
    });

    final apiService = context.read<ApiService>();

    final profileData = {
      'full_name': _fullName,
      'email': _email,
      'phone': _phone,
      'location': _location,
      'linkedin_url': _linkedinUrl,
      'github_url': _githubUrl,
      'summary': _summary,
      'skills': _skills,
      'experience': _experience,
      'education': _education,
      'projects': _projects,
      'languages': _languages,
      'certifications': _certifications,
      'profile_completed': true,
    };

    try {
      final response = await apiService.updateUserProfile(profileData);

      if (response != null && response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save profile')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error saving profile')),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  void dispose() {
    _skillsController.dispose();
    _languagesController.dispose();
    super.dispose();
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildTextField({
    String? label,
    String? initialValue,
    TextEditingController? controller,
    bool enabled = true,
    int maxLines = 1,
    FormFieldSetter<String>? onSaved,
    FormFieldValidator<String>? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        initialValue: controller == null ? initialValue : null,
        enabled: enabled,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        onSaved: onSaved,
        validator: validator,
      ),
    );
  }

  Widget _buildExperienceItem(Map<String, dynamic> exp) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            _buildTextField(
              label: 'Title',
              initialValue: exp['title'],
              onSaved: (val) => exp['title'] = val,
            ),
            _buildTextField(
              label: 'Company',
              initialValue: exp['company'],
              onSaved: (val) => exp['company'] = val,
            ),
            _buildTextField(
              label: 'Duration',
              initialValue: exp['duration'],
              onSaved: (val) => exp['duration'] = val,
            ),
            _buildTextField(
              label: 'Description',
              initialValue: exp['description'],
              onSaved: (val) => exp['description'] = val,
              maxLines: 3,
            ),
            _buildTextField(
              label: 'Achievements (comma separated)',
              initialValue: exp['achievements']?.join(', '),
              onSaved: (val) {
                exp['achievements'] = val?.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList() ?? [];
              },
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _experience.remove(exp);
                  });
                },
                child: const Text('Remove'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEducationItem(Map<String, dynamic> edu) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            _buildTextField(
              label: 'Degree',
              initialValue: edu['degree'],
              onSaved: (val) => edu['degree'] = val,
            ),
            _buildTextField(
              label: 'School',
              initialValue: edu['school'],
              onSaved: (val) => edu['school'] = val,
            ),
            _buildTextField(
              label: 'Duration',
              initialValue: edu['duration'],
              onSaved: (val) => edu['duration'] = val,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _education.remove(edu);
                  });
                },
                child: const Text('Remove'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectItem(Map<String, dynamic> proj) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            _buildTextField(
              label: 'Project Name',
              initialValue: proj['name'],
              onSaved: (val) => proj['name'] = val,
            ),
            _buildTextField(
              label: 'Description',
              initialValue: proj['description'],
              onSaved: (val) => proj['description'] = val,
              maxLines: 3,
            ),
            _buildTextField(
              label: 'Technologies',
              initialValue: proj['technologies'],
              onSaved: (val) => proj['technologies'] = val,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _projects.remove(proj);
                  });
                },
                child: const Text('Remove'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCertificationItem(Map<String, dynamic> cert) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            _buildTextField(
              label: 'Certification Name',
              initialValue: cert['name'],
              onSaved: (val) => cert['name'] = val,
            ),
            _buildTextField(
              label: 'Issuer',
              initialValue: cert['issuer'],
              onSaved: (val) => cert['issuer'] = val,
            ),
            _buildTextField(
              label: 'Date',
              initialValue: cert['date'],
              onSaved: (val) => cert['date'] = val,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  setState(() {
                    _certifications.remove(cert);
                  });
                },
                child: const Text('Remove'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: _isSaving ? const CircularProgressIndicator() : const Icon(Icons.save),
            onPressed: _isSaving ? null : _saveProfile,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildTextField(
                label: 'Full Name',
                initialValue: _fullName,
                onSaved: (val) => _fullName = val,
                validator: (val) => val == null || val.isEmpty ? 'Full name is required' : null,
              ),
              _buildTextField(
                label: 'Email',
                initialValue: _email,
                enabled: false,
              ),
              _buildTextField(
                label: 'Phone',
                initialValue: _phone,
                onSaved: (val) => _phone = val,
              ),
              _buildTextField(
                label: 'Location',
                initialValue: _location,
                onSaved: (val) => _location = val,
              ),
              _buildTextField(
                label: 'LinkedIn URL',
                initialValue: _linkedinUrl,
                onSaved: (val) => _linkedinUrl = val,
              ),
              _buildTextField(
                label: 'GitHub URL',
                initialValue: _githubUrl,
                onSaved: (val) => _githubUrl = val,
              ),
              _buildTextField(
                label: 'Summary',
                initialValue: _summary,
                onSaved: (val) => _summary = val,
                maxLines: 3,
              ),
              _buildTextField(
                label: 'Skills (comma separated)',
                controller: _skillsController,
                onSaved: (val) {
                  _skills = val?.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList() ?? [];
                },
              ),
              _buildTextField(
                label: 'Languages (comma separated)',
                controller: _languagesController,
                onSaved: (val) {
                  _languages = val?.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList() ?? [];
                },
              ),
              // Experience editing UI
              _buildSectionTitle('Experience'),
              ..._experience.map((exp) => _buildExperienceItem(exp)).toList(),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _experience.add({
                      'title': '',
                      'company': '',
                      'duration': '',
                      'description': '',
                      'achievements': <String>[],
                    });
                  });
                },
                child: const Text('Add Experience'),
              ),
              const SizedBox(height: 20),

              // Education editing UI
              _buildSectionTitle('Education'),
              ..._education.map((edu) => _buildEducationItem(edu)).toList(),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _education.add({
                      'degree': '',
                      'school': '',
                      'duration': '',
                    });
                  });
                },
                child: const Text('Add Education'),
              ),
              const SizedBox(height: 20),

              // Projects editing UI
              _buildSectionTitle('Projects'),
              ..._projects.map((proj) => _buildProjectItem(proj)).toList(),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _projects.add({
                      'name': '',
                      'description': '',
                      'technologies': '',
                    });
                  });
                },
                child: const Text('Add Project'),
              ),
              const SizedBox(height: 20),

              // Certifications editing UI
              _buildSectionTitle('Certifications'),
              ..._certifications.map((cert) => _buildCertificationItem(cert)).toList(),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _certifications.add({
                      'name': '',
                      'issuer': '',
                      'date': '',
                    });
                  });
                },
                child: const Text('Add Certification'),
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                child: _isSaving ? const CircularProgressIndicator() : const Text('Save Profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}