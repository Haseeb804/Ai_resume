import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/api_service.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';

class SuggestionsScreen extends StatefulWidget {
  const SuggestionsScreen({super.key});

  @override
  State<SuggestionsScreen> createState() => _SuggestionsScreenState();
}

class _SuggestionsScreenState extends State<SuggestionsScreen> {
  bool _isLoading = false;
  List<String> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    setState(() {
      _isLoading = true;
    });

    final apiService = context.read<ApiService>();
    final authService = context.read<AuthService>();

    try {
      // For demo, use a fixed job role and fetch user profile from backend
      final profileResponse = await apiService.getUserProfile();

      if (profileResponse != null && profileResponse['success'] == true) {
        final profile = profileResponse['profile'];

        final suggestions = await apiService.getAiSuggestions('Software Engineer', profile);

        if (suggestions != null) {
          setState(() {
            _suggestions = suggestions;
          });
        }
      }
    } catch (e) {
      // Handle error
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Suggestions'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _suggestions.isEmpty
              ? const Center(child: Text('No suggestions available'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _suggestions.length,
                  itemBuilder: (context, index) {
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        leading: const Icon(Icons.lightbulb_outline),
                        title: Text(_suggestions[index]),
                      ),
                    );
                  },
                ),
    );
  }
}
