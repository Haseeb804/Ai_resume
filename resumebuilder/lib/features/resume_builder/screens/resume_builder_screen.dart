import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/api_service.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';
import 'package:url_launcher/url_launcher.dart';

class ResumeBuilderScreen extends StatefulWidget {
  const ResumeBuilderScreen({super.key});

  @override
  State<ResumeBuilderScreen> createState() => _ResumeBuilderScreenState();
}

class _ResumeBuilderScreenState extends State<ResumeBuilderScreen> {
  bool _isLoading = false;
  bool _isGeneratingPdf = false;
  Map<String, dynamic>? _generatedResumeData;
  String? _pdfUrl;
  final List<Map<String, dynamic>> _chatMessages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _chatHistory = [];
  bool _showChatHistory = false;
  String _selectedTemplate = 'professional';
  String? _currentSessionId;

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
    _addWelcomeMessage();
  }

  Future<void> _loadChatHistory() async {
    final apiService = context.read<ApiService>();
    final sessions = await apiService.getChatSessions();
    
    if (sessions != null) {
      setState(() {
        _chatHistory.clear();
        _chatHistory.addAll(sessions.map((session) => {
          'id': session['id'],
          'title': session['session_title'] ?? 'Resume Session',
          'timestamp': DateTime.parse(session['last_activity']),
          'preview': session['session_summary'] ?? 'Resume generated',
        }).toList());
      });
    }
  }

  void _addWelcomeMessage() {
    _chatMessages.add({
      'sender': 'ai',
      'text': 'Welcome to Smart Resume Builder! 🎯\n\nI can help you create a professional resume tailored to your needs. Just describe:\n\n• Your target job role and experience level\n• Your key skills and qualifications\n• Any specific requirements or industry focus\n\nFor example:\n"Create a mid-level software engineer resume focusing on React and Node.js"\n"Build a entry-level marketing resume for digital marketing roles"\n"Generate a senior data analyst resume with Python and SQL experience"',
      'timestamp': DateTime.now(),
      'isWelcome': true,
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final message = _messageController.text.trim();
    _messageController.clear();

    // Add user message to chat
    setState(() {
      _chatMessages.add({
        'sender': 'user',
        'text': message,
        'timestamp': DateTime.now(),
      });
      _isLoading = true;
      _generatedResumeData = null;
      _pdfUrl = null;
    });

    _scrollToBottom();

    final apiService = context.read<ApiService>();

    try {
      // Get user profile data
      final userProfileResponse = await apiService.getUserProfile();
      final userProfile = userProfileResponse?['profile'] ?? {};

      // Add typing indicator
      setState(() {
        _chatMessages.add({
          'sender': 'ai',
          'text': '...',
          'timestamp': DateTime.now(),
          'isTyping': true,
        });
      });

      _scrollToBottom();

      // Use session-based API to persist chat history
      final response = await apiService.generateResumeWithSession(
        message: message,
        userProfile: userProfile,
        sessionId: _currentSessionId,
        templateId: _selectedTemplate,
      );

      // Remove typing indicator
      setState(() {
        _chatMessages.removeWhere((msg) => msg['isTyping'] == true);
      });

      if (response != null && response['success'] == true) {
        final resumeData = response['data'];
        final sessionId = response['session_id'];
        
        setState(() {
          _currentSessionId = sessionId;
          _generatedResumeData = resumeData;
          _chatMessages.add({
            'sender': 'ai',
            'text': 'Perfect! I\'ve created a comprehensive resume tailored to your requirements. Here\'s what I\'ve included:',
            'timestamp': DateTime.now(),
            'resumeData': resumeData,
          });
        });

        // Save resume to backend
        await _saveResumeToBackend(resumeData, message);

        // Refresh chat history
        await _loadChatHistory();

      } else {
        setState(() {
          _chatMessages.add({
            'sender': 'ai',
            'text': 'I apologize, but I couldn\'t generate your resume at the moment. Please try again with a more specific description of the position and your background.',
            'timestamp': DateTime.now(),
          });
        });
      }
    } catch (e) {
      setState(() {
        _chatMessages.removeWhere((msg) => msg['isTyping'] == true);
        _chatMessages.add({
          'sender': 'ai',
          'text': 'I encountered an error while generating your resume. Please check your connection and try again.',
          'timestamp': DateTime.now(),
        });
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  Future<void> _saveResumeToBackend(Map<String, dynamic> resumeData, String prompt) async {
    final apiService = context.read<ApiService>();
    
    try {
      final title = _extractTitleFromMessage(prompt);
      await apiService.createResume({
        'title': title,
        'template_id': _selectedTemplate,
        'content': resumeData,
        'prompt': prompt,
        'is_draft': false,
      });
    } catch (e) {
      print('Error saving resume to backend: $e');
    }
  }

  String _extractTitleFromMessage(String message) {
    // Extract job role from message for title
    final words = message.toLowerCase().split(' ');
    final jobKeywords = [
      'engineer', 'developer', 'manager', 'analyst', 'designer', 'specialist',
      'coordinator', 'director', 'consultant', 'administrator', 'assistant',
      'supervisor', 'lead', 'senior', 'junior', 'intern'
    ];
    
    String extractedRole = '';
    for (int i = 0; i < words.length; i++) {
      if (jobKeywords.contains(words[i])) {
        if (i > 0 && !['entry', 'mid', 'senior', 'junior'].contains(words[i - 1])) {
          extractedRole = '${words[i - 1].capitalize()} ${words[i].capitalize()}';
        } else {
          extractedRole = words[i].capitalize();
        }
        break;
      }
    }
    
    return extractedRole.isNotEmpty ? '$extractedRole Resume' : 'Custom Resume';
  }

  String _extractPreviewFromResumeData(Map<String, dynamic> resumeData) {
    final summary = resumeData['professional_summary'];
    if (summary != null && summary.toString().isNotEmpty) {
      final text = summary.toString();
      return text.length > 100 ? '${text.substring(0, 100)}...' : text;
    }
    
    final personalInfo = resumeData['personal_info'];
    if (personalInfo != null && personalInfo['full_name'] != null) {
      return 'Resume for ${personalInfo['full_name']}';
    }
    
    return 'Custom resume generated';
  }

  Future<void> _generatePdf() async {
    if (_generatedResumeData == null) return;

    setState(() {
      _isGeneratingPdf = true;
      _pdfUrl = null;
    });

    final apiService = context.read<ApiService>();

    try {
      final response = await apiService.generateResumePdf(
        resumeData: _generatedResumeData!,
        templateId: _selectedTemplate,
      );

      if (response != null) {
        String pdfUrl = response;
        // Check if URL is absolute, if not prepend base URL
        if (!pdfUrl.startsWith('http')) {
          pdfUrl = '${ApiService.baseUrl}$pdfUrl';
        }
        print('PDF URL: $pdfUrl');

        setState(() {
          _pdfUrl = pdfUrl;
          _chatMessages.add({
            'sender': 'ai',
            'text': '📄 Your professional resume PDF has been generated successfully! You can now download it.',
            'timestamp': DateTime.now(),
            'pdfUrl': pdfUrl,
          });
        });
        _scrollToBottom();
      } else {
        _showErrorSnackBar('Failed to generate PDF. Please try again.');
      }
    } catch (e) {
      _showErrorSnackBar('Error generating PDF: ${e.toString()}');
    } finally {
      setState(() {
        _isGeneratingPdf = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _startNewChat() {
    setState(() {
      _chatMessages.clear();
      _generatedResumeData = null;
      _pdfUrl = null;
      _messageController.clear();
    });
    _addWelcomeMessage();
  }

  void _loadChatFromHistory(Map<String, dynamic> chatItem) {
    setState(() {
      _chatMessages.clear();
      _generatedResumeData = chatItem['data'];
      _showChatHistory = false;
      
      _chatMessages.add({
        'sender': 'ai',
        'text': 'I\'ve loaded your previous resume: ${chatItem['title']}',
        'timestamp': chatItem['timestamp'],
        'resumeData': chatItem['data'],
      });
    });
    _scrollToBottom();
  }

  Widget _buildChatMessage(Map<String, dynamic> message) {
    final isUser = message['sender'] == 'user';
    final isWelcome = message['isWelcome'] == true;
    final isTyping = message['isTyping'] == true;
    final hasResumeData = message['resumeData'] != null;
    final hasPdfUrl = message['pdfUrl'] != null;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          // Message bubble
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) ...[
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.primary,
                  child: Icon(
                    isWelcome ? Icons.waving_hand : Icons.smart_toy,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.primary : Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isTyping)
                        const _TypingIndicator()
                      else
                        Text(
                          message['text'],
                          style: TextStyle(
                            color: isUser ? Colors.white : Colors.black87,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                      
                      // Resume data preview
                      if (hasResumeData)
                        _buildResumePreview(message['resumeData']),
                      
                      // PDF download button
                      if (hasPdfUrl)
                        _buildPdfDownloadButton(message['pdfUrl']),
                    ],
                  ),
                ),
              ),
              if (isUser) ...[
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.grey[300],
                  child: const Icon(
                    Icons.person,
                    color: Colors.grey,
                    size: 16,
                  ),
                ),
              ],
            ],
          ),
          
          // timestamp
          Padding(
            padding: EdgeInsets.only(
              top: 4,
              left: isUser ? 0 : 40,
              right: isUser ? 40 : 0,
            ),
            child: Text(
              _formatTimestamp(message['timestamp']),
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumePreview(Map<String, dynamic> resumeData) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.description, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Resume Preview',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              _buildGeneratePdfButton(),
            ],
          ),
          const SizedBox(height: 12),
          
          // Personal Info
          if (resumeData['personal_info'] != null)
            _buildSectionPreview('Personal Information', [
              resumeData['personal_info']['full_name']?.toString() ?? '',
              resumeData['personal_info']['email']?.toString() ?? '',
              resumeData['personal_info']['phone']?.toString() ?? '',
              resumeData['personal_info']['location']?.toString() ?? '',
            ].where((item) => item.isNotEmpty).toList()),
          
          // Professional Summary
          if (resumeData['professional_summary'] != null)
            _buildSectionPreview('Professional Summary', [
              resumeData['professional_summary'].toString()
            ]),
          
          // Skills
          if (resumeData['skills'] != null && resumeData['skills'].isNotEmpty)
            _buildSectionPreview('Core Skills', 
              (resumeData['skills'] as List).map((skill) => skill.toString()).take(8).toList()),
          
          // Experience
          if (resumeData['experience'] != null && resumeData['experience'].isNotEmpty)
            _buildExperiencePreview(resumeData['experience']),
          
          // Education
          if (resumeData['education'] != null && resumeData['education'].isNotEmpty)
            _buildEducationPreview(resumeData['education']),
          
          // Projects
          if (resumeData['projects'] != null && resumeData['projects'].isNotEmpty)
            _buildProjectsPreview(resumeData['projects']),
          
          // Certifications
          if (resumeData['certifications'] != null && resumeData['certifications'].isNotEmpty)
            _buildCertificationsPreview(resumeData['certifications']),
          
          // Languages
          if (resumeData['languages'] != null && resumeData['languages'].isNotEmpty)
            _buildLanguagesPreview(resumeData['languages']),
        ],
      ),
    );
  }

  Widget _buildSectionPreview(String title, List<String> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          ...items.take(2).map((item) => Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 2),
            child: Text(
              item.length > 100 ? '${item.substring(0, 100)}...' : item,
              style: const TextStyle(fontSize: 12),
            ),
          )),
          if (items.length > 2)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '... and ${items.length - 2} more items',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExperiencePreview(List<dynamic> experience) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Professional Experience',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          ...experience.take(2).map((exp) {
            final title = exp['title']?.toString() ?? 'Position';
            final company = exp['company']?.toString() ?? 'Company';
            return Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 2),
              child: Text(
                '$title at $company',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            );
          }),
          if (experience.length > 2)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '... and ${experience.length - 2} more positions',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEducationPreview(List<dynamic> education) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Education',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          ...education.take(2).map((edu) {
            final degree = edu['degree']?.toString() ?? 'Degree';
            final institution = edu['institution']?.toString() ?? 'Institution';
            return Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 2),
              child: Text(
                '$degree from $institution',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            );
          }),
          if (education.length > 2)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '... and ${education.length - 2} more qualifications',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProjectsPreview(List<dynamic> projects) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Key Projects',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          ...projects.take(2).map((project) {
            final name = project['name']?.toString() ?? 'Project';
            return Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 2),
              child: Text(
                name,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            );
          }),
          if (projects.length > 2)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '... and ${projects.length - 2} more projects',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCertificationsPreview(List<dynamic> certifications) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Certifications',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          ...certifications.take(2).map((cert) {
            final name = cert['name']?.toString() ?? 'Certification';
            return Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 2),
              child: Text(
                name,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            );
          }),
          if (certifications.length > 2)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                '... and ${certifications.length - 2} more certifications',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLanguagesPreview(List<dynamic> languages) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Languages',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              languages.take(3).map((lang) {
                if (lang is Map && lang['name'] != null) {
                  final proficiency = lang['proficiency'] ?? 'Proficient';
                  return '${lang['name']} ($proficiency)';
                }
                return lang.toString();
              }).join(', ') + (languages.length > 3 ? ', and more...' : ''),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratePdfButton() {
    return ElevatedButton.icon(
      onPressed: _generatedResumeData != null && !_isGeneratingPdf ? _generatePdf : null,
      icon: _isGeneratingPdf 
        ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : const Icon(Icons.picture_as_pdf, size: 16),
      label: Text(_isGeneratingPdf ? 'Generating...' : 'Generate PDF'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: const TextStyle(fontSize: 12),
      ),
    );
  }

  Widget _buildPdfDownloadButton(String pdfUrl) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      child: ElevatedButton.icon(
        onPressed: () => _launchUrl(pdfUrl),
        icon: const Icon(Icons.download, size: 18),
        label: const Text('Download PDF'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    return '${difference.inDays}d ago';
  }

  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _showErrorSnackBar('Could not open PDF. Please try again.');
      }
    } catch (e) {
      _showErrorSnackBar('Error opening PDF: ${e.toString()}');
    }
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary,
            AppColors.primary.withOpacity(0.8),
          ],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Smart Resume Builder',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'AI-powered resume creation made simple',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert,
                  color: Colors.white,
                  size: 28,
                ),
                onSelected: (String result) {
                  switch (result) {
                    case 'history':
                      setState(() {
                        _showChatHistory = !_showChatHistory;
                      });
                      break;
                    case 'new_chat':
                      _startNewChat();
                      break;
                    case 'templates':
                      _showTemplateSelector();
                      break;
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'history',
                    child: ListTile(
                      leading: Icon(Icons.history),
                      title: Text('Chat History'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'new_chat',
                    child: ListTile(
                      leading: Icon(Icons.add_circle_outline),
                      title: Text('New Chat'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'templates',
                    child: ListTile(
                      leading: Icon(Icons.design_services),
                      title: Text('Templates'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (_showChatHistory) ...[
            const SizedBox(height: 20),
            _buildChatHistoryWidget(),
          ],
        ],
      ),
    );
  }

  Widget _buildChatHistoryWidget() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Recent Chats',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _chatHistory.length,
              itemBuilder: (context, index) {
                final chat = _chatHistory[index];
                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.white24,
                    child: Icon(Icons.description, color: Colors.white),
                  ),
                  title: Text(
                    chat['title'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Text(
                    chat['preview'],
                    style: const TextStyle(color: Colors.white70),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    _formatTimestamp(chat['timestamp']),
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                  onTap: () => _loadChatFromHistory(chat),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showTemplateSelector() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final maxHeight = MediaQuery.of(context).size.height * 0.6;
        return SizedBox(
          height: maxHeight,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Template',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...['professional', 'modern', 'creative', 'minimal'].map(
                    (template) => ListTile(
                      leading: Radio<String>(
                        value: template,
                        groupValue: _selectedTemplate,
                        onChanged: (value) {
                          setState(() {
                            _selectedTemplate = value!;
                          });
                          Navigator.pop(context);
                        },
                      ),
                      title: Text(template.capitalize()),
                      subtitle: Text(_getTemplateDescription(template)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    );
  }

  String _getTemplateDescription(String template) {
    switch (template) {
      case 'professional':
        return 'Clean and professional design suitable for corporate roles';
      case 'modern':
        return 'Contemporary design with modern styling elements';
      case 'creative':
        return 'Eye-catching design perfect for creative industries';
      case 'minimal':
        return 'Simple and elegant design focusing on content';
      default:
        return 'Professional template design';
    }
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    hintText: 'Describe the resume you want to create...',
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 15,
                    ),
                  ),
                  maxLines: null,
                  textInputAction: TextInputAction.newline,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(25),
              ),
              child: IconButton(
                onPressed: _isLoading ? null : _sendMessage,
                icon: _isLoading 
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send, color: Colors.white),
                iconSize: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _chatMessages.isEmpty 
              ? const Center(
                  child: Text(
                    'Start a conversation to build your resume',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  itemCount: _chatMessages.length,
                  itemBuilder: (context, index) {
                    return _buildChatMessage(_chatMessages[index]);
                  },
                ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => __TypingIndicatorState();
}

class __TypingIndicatorState extends State<_TypingIndicator>
    with TickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('AI is typing'),
        const SizedBox(width: 8),
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Row(
              children: List.generate(3, (index) {
                return AnimatedContainer(
                  duration: Duration(milliseconds: 150 * (index + 1)),
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  height: 6,
                  width: 6,
                  decoration: BoxDecoration(
                    color: Colors.grey[600]?.withOpacity(
                      ((_animationController.value + index * 0.3) % 1.0),
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }
}

extension StringCapitalization on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }
}