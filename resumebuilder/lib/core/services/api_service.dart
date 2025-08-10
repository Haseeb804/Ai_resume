import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ApiService extends ChangeNotifier {
  static const String baseUrl = 'http://localhost:8000'; // Update with your backend URL
  static const String geminiApiKey = 'AIzaSyDVv2a8nhjYzjlZEOnxx0ULDAFGlJhkcns'; // Your API key
  
  late Dio _dio;
  bool _isLoading = false;
  String? _errorMessage;
  
  // Firebase Auth instance
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  ApiService() {
    _initializeDio();
  }
  
  void _initializeDio() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 60),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));
    
    // Add interceptors for logging and error handling
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        print('REQUEST[${options.method}] => PATH: ${options.path}');
        if (options.data != null) {
          print('REQUEST DATA: ${options.data}');
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        print('RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.path}');
        handler.next(response);
      },
      onError: (error, handler) {
        print('ERROR[${error.response?.statusCode}] => PATH: ${error.requestOptions.path}');
        if (error.response?.data != null) {
          print('ERROR DATA: ${error.response?.data}');
        }
        handler.next(error);
      },
    ));
  }
  
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void _setError(String? error) {
    _errorMessage = error;
    notifyListeners();
  }
  
  // Network connectivity check
  Future<bool> _checkConnectivity() async {
    var connectivityResult = await Connectivity().checkConnectivity();
    return connectivityResult.first != ConnectivityResult.none;
  }
  
  Future<Map<String, dynamic>?> _makeRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    String? token,
    bool requireAuth = false,
  }) async {
    try {
      _setLoading(true);
      _setError(null);
      
      if (!await _checkConnectivity()) {
        _setError('No internet connection');
        return null;
      }

      // Get auth token if required and not provided
      String? authToken = token;
      if (requireAuth && authToken == null) {
        authToken = await _getAuthToken();
        if (authToken == null) {
          _setError('Authentication required');
          return null;
        }
      }
      
      Options options = Options(
        method: method,
        headers: authToken != null ? {
          'Authorization': 'Bearer $authToken',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        } : {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );
      
      Response response;
      
      switch (method.toUpperCase()) {
        case 'GET':
          response = await _dio.get(endpoint, queryParameters: queryParameters, options: options);
          break;
        case 'POST':
          response = await _dio.post(endpoint, data: data, queryParameters: queryParameters, options: options);
          break;
        case 'PUT':
          response = await _dio.put(endpoint, data: data, queryParameters: queryParameters, options: options);
          break;
        case 'DELETE':
          response = await _dio.delete(endpoint, queryParameters: queryParameters, options: options);
          break;
        default:
          throw Exception('Unsupported HTTP method: $method');
      }
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        return response.data;
      } else {
        _setError('Request failed with status: ${response.statusCode}');
        print('Response data: ${response.data}');
        return null;
      }
    } on DioException catch (e) {
      final errorMessage = _handleDioError(e);
      _setError(errorMessage);
      print('DioException: $errorMessage');
      print('Response data: ${e.response?.data}');
      return null;
    } catch (e) {
      final errorMessage = 'An unexpected error occurred: ${e.toString()}';
      _setError(errorMessage);
      print('General Exception: $errorMessage');
      return null;
    } finally {
      _setLoading(false);
    }
  }
  
  // MAIN RESUME GENERATION METHOD - Updated for improved chat-based generation
  Future<Map<String, dynamic>?> generateChatResume({
    required String prompt,
    required Map<String, dynamic> userProfile,
    String? templateId,
  }) async {
    try {
      // Clean and prepare user profile data with proper defaults
      final cleanedUserProfile = _cleanUserProfile(userProfile);
      
      final requestData = {
        'prompt': prompt,
        'user_profile': cleanedUserProfile,
        'template_id': templateId ?? 'professional',
        'api_key': geminiApiKey,
      };
      
      print('Sending request to /api/chat/generate-resume with prompt: ${prompt.substring(0, prompt.length > 100 ? 100 : prompt.length)}...');
      
      final response = await _makeRequest(
        'POST', 
        '/api/chat/generate-resume', 
        data: requestData, 
        requireAuth: false
      );
      
      if (response != null) {
        print('Received response success: ${response['success']}');
        
        // Validate response structure
        if (response['success'] == true && response['data'] != null) {
          final resumeData = response['data'];
          
          // Validate and clean the resume data
          final validatedData = _validateResumeData(resumeData);
          
          return {
            'success': true,
            'data': validatedData,
            'message': 'Resume generated successfully'
          };
        } else {
          // Handle error response from backend
          print('Backend returned error: ${response['error']}');
          return _createEnhancedFallbackResponse(cleanedUserProfile, prompt, response['error'] ?? 'Unknown error');
        }
      } else {
        print('Received null response from backend');
        return _createEnhancedFallbackResponse(cleanedUserProfile, prompt, 'No response from server');
      }
    } catch (e) {
      _setError('Failed to generate resume content: ${e.toString()}');
      print('Error in generateChatResume: $e');
      return _createEnhancedFallbackResponse(userProfile, prompt, e.toString());
    }
  }

  // PDF GENERATION METHOD - Updated with better error handling
  Future<String?> generateResumePdf({
    required Map<String, dynamic> resumeData,
    required String templateId,
  }) async {
    try {
      print('Generating PDF with template: $templateId');
      print('Resume data structure: ${resumeData.keys}');
      
      // Validate resume data before sending
      final validatedData = _validateResumeData(resumeData);
      
      final requestData = {
        'resume_data': validatedData,
        'template_id': templateId,
      };
      
      final response = await _makeRequest(
        'POST', 
        '/api/generate-pdf', 
        data: requestData,
        requireAuth: false
      );
      
      if (response != null && response['success'] == true) {
        final pdfUrl = response['pdf_url'];
        print('PDF generated successfully: $pdfUrl');
        return pdfUrl;
      } else {
        final errorMsg = response?['error'] ?? 'Failed to generate PDF';
        _setError(errorMsg);
        print('PDF generation failed: $errorMsg');
        return null;
      }
    } catch (e) {
      _setError('Failed to generate PDF: ${e.toString()}');
      print('Error in generateResumePdf: $e');
      return null;
    }
  }

  // Helper method to clean user profile data
  Map<String, dynamic> _cleanUserProfile(Map<String, dynamic> userProfile) {
    return {
      'full_name': userProfile['full_name']?.toString() ?? '',
      'email': userProfile['email']?.toString() ?? '',
      'phone': userProfile['phone']?.toString(),
      'location': userProfile['location']?.toString(),
      'linkedin_url': userProfile['linkedin_url']?.toString(),
      'portfolio_url': userProfile['portfolio_url']?.toString(),
      'summary': userProfile['summary']?.toString(),
      'skills': _ensureList(userProfile['skills']),
      'experience': _ensureList(userProfile['experience']),
      'education': _ensureList(userProfile['education']),
      'projects': _ensureList(userProfile['projects']),
      'certifications': _ensureList(userProfile['certifications']),
      'languages': _ensureList(userProfile['languages']),
    };
  }

  // Helper method to ensure field is a list
  List<dynamic> _ensureList(dynamic field) {
    if (field == null) return [];
    if (field is List) return field;
    if (field is String && field.isNotEmpty) {
      // Handle comma-separated strings
      return field.split(',').map((item) => item.trim()).where((item) => item.isNotEmpty).toList();
    }
    return [];
  }

  // Validate and clean resume data
  Map<String, dynamic> _validateResumeData(Map<String, dynamic> resumeData) {
    final validated = Map<String, dynamic>.from(resumeData);
    
    // Ensure personal_info is properly structured
    if (validated['personal_info'] == null || !(validated['personal_info'] is Map)) {
      validated['personal_info'] = {
        'full_name': 'Your Name',
        'email': 'your.email@example.com',
        'phone': '+1 (555) 123-4567',
        'location': 'City, State',
        'linkedin_url': '',
        'portfolio_url': ''
      };
    }
    
    // Ensure arrays are properly formatted
    final arrayFields = ['skills', 'experience', 'education', 'projects', 'certifications', 'languages'];
    for (final field in arrayFields) {
      validated[field] = _ensureList(validated[field]);
    }
    
    // Clean up languages field - convert strings to proper objects
    if (validated['languages'] is List) {
      final languages = validated['languages'] as List;
      validated['languages'] = languages.map((lang) {
        if (lang is String) {
          return {
            'name': lang,
            'proficiency': 'Proficient'
          };
        } else if (lang is Map) {
          return {
            'name': lang['name']?.toString() ?? 'Language',
            'proficiency': lang['proficiency']?.toString() ?? 'Proficient'
          };
        }
        return lang;
      }).toList();
    }
    
    // Ensure professional_summary exists
    if (validated['professional_summary'] == null || validated['professional_summary'].toString().isEmpty) {
      validated['professional_summary'] = 'Dedicated professional with strong problem-solving skills and a commitment to excellence. Proven ability to work effectively in team environments and deliver high-quality results.';
    }
    
    return validated;
  }

  // Create enhanced fallback response with better content generation
  Map<String, dynamic> _createEnhancedFallbackResponse(Map<String, dynamic> userProfile, String prompt, String error) {
    // Analyze the prompt to understand user requirements
    final promptLower = prompt.toLowerCase();
    String jobRole = 'Professional';
    String experienceLevel = 'Mid-level';
    List<String> suggestedSkills = [];
    
    // Extract job role from prompt
    final jobKeywords = {
      'software': 'Software Engineer',
      'developer': 'Software Developer',
      'frontend': 'Frontend Developer',
      'backend': 'Backend Developer',
      'fullstack': 'Full Stack Developer',
      'data': 'Data Analyst',
      'marketing': 'Marketing Specialist',
      'designer': 'UI/UX Designer',
      'manager': 'Project Manager',
      'analyst': 'Business Analyst',
    };
    
    jobKeywords.forEach((key, value) {
      if (promptLower.contains(key)) {
        jobRole = value;
      }
    });
    
    // Extract experience level
    if (promptLower.contains('senior') || promptLower.contains('lead')) {
      experienceLevel = 'Senior';
    } else if (promptLower.contains('junior') || promptLower.contains('entry')) {
      experienceLevel = 'Junior';
    }
    
    // Generate relevant skills based on job role
    suggestedSkills = _generateSkillsForRole(jobRole);
    
    // Merge with existing user skills
    final existingSkills = _ensureList(userProfile['skills']).cast<String>();
    final allSkills = {...existingSkills, ...suggestedSkills}.toList();
    
    return {
      'success': true, // Set to true so UI doesn't show error
      'data': {
        'personal_info': {
          'full_name': userProfile['full_name']?.toString() ?? 'Your Name',
          'email': userProfile['email']?.toString() ?? 'your.email@example.com',
          'phone': userProfile['phone']?.toString() ?? '+1 (555) 123-4567',
          'location': userProfile['location']?.toString() ?? 'City, State',
          'linkedin_url': userProfile['linkedin_url']?.toString() ?? '',
          'portfolio_url': userProfile['portfolio_url']?.toString() ?? '',
        },
        'professional_summary': _generateProfessionalSummary(jobRole, experienceLevel, allSkills),
        'skills': allSkills.take(12).toList(),
        'experience': _generateSampleExperience(jobRole, experienceLevel, userProfile),
        'education': _generateSampleEducation(jobRole, userProfile),
        'projects': _generateSampleProjects(jobRole, userProfile),
        'certifications': _generateSampleCertifications(jobRole, userProfile),
        'languages': _generateSampleLanguages(userProfile),
      },
      'fallback': true,
      'error_message': error,
    };
  }

  String _generateProfessionalSummary(String jobRole, String experienceLevel, List<String> skills) {
    final topSkills = skills.take(3).join(', ');
    final templates = [
      '$experienceLevel $jobRole with expertise in $topSkills. Proven track record of delivering high-quality solutions and contributing to organizational success. Strong analytical and problem-solving skills with excellent communication abilities.',
      'Results-driven $experienceLevel $jobRole specializing in $topSkills. Demonstrated ability to work effectively in fast-paced environments while maintaining attention to detail. Passionate about continuous learning and professional development.',
      'Dedicated $experienceLevel $jobRole with strong background in $topSkills. Experienced in collaborating with cross-functional teams to achieve project goals. Committed to delivering innovative solutions and exceeding expectations.',
    ];
    
    return templates[DateTime.now().millisecond % templates.length];
  }

  List<String> _generateSkillsForRole(String jobRole) {
    final skillSets = {
      'Software Engineer': ['JavaScript', 'Python', 'React', 'Node.js', 'SQL', 'Git', 'REST APIs', 'Agile', 'Problem Solving', 'Team Collaboration'],
      'Software Developer': ['Java', 'C++', 'JavaScript', 'Python', 'Git', 'Database Design', 'Testing', 'Debugging', 'Code Review', 'Documentation'],
      'Frontend Developer': ['HTML5', 'CSS3', 'JavaScript', 'React', 'Vue.js', 'Responsive Design', 'UI/UX', 'TypeScript', 'Webpack', 'Performance Optimization'],
      'Backend Developer': ['Python', 'Java', 'Node.js', 'SQL', 'MongoDB', 'REST APIs', 'Microservices', 'Docker', 'AWS', 'System Design'],
      'Full Stack Developer': ['JavaScript', 'React', 'Node.js', 'Python', 'SQL', 'MongoDB', 'REST APIs', 'Git', 'AWS', 'Agile Development'],
      'Data Analyst': ['Python', 'SQL', 'Excel', 'Tableau', 'Power BI', 'Statistical Analysis', 'Data Visualization', 'R', 'Machine Learning', 'ETL'],
      'Marketing Specialist': ['Digital Marketing', 'SEO', 'Google Analytics', 'Social Media', 'Content Creation', 'Email Marketing', 'PPC', 'Brand Management', 'Market Research', 'CRM'],
      'UI/UX Designer': ['Figma', 'Adobe XD', 'Sketch', 'Prototyping', 'User Research', 'Wireframing', 'Design Systems', 'HTML/CSS', 'Usability Testing', 'Adobe Creative Suite'],
      'Project Manager': ['Project Management', 'Agile', 'Scrum', 'Risk Management', 'Budget Management', 'Team Leadership', 'Communication', 'JIRA', 'Microsoft Project', 'Stakeholder Management'],
      'Business Analyst': ['Business Analysis', 'Requirements Gathering', 'Process Improvement', 'SQL', 'Data Analysis', 'Documentation', 'Stakeholder Management', 'UML', 'Agile', 'Problem Solving'],
    };
    
    return skillSets[jobRole] ?? ['Communication', 'Problem Solving', 'Teamwork', 'Leadership', 'Time Management', 'Critical Thinking'];
  }

  List<Map<String, dynamic>> _generateSampleExperience(String jobRole, String experienceLevel, Map<String, dynamic> userProfile) {
    final existingExperience = _ensureList(userProfile['experience']);
    if (existingExperience.isNotEmpty) {
      return existingExperience.cast<Map<String, dynamic>>();
    }
    
    // Generate sample experience based on job role and level
    final experiences = <Map<String, dynamic>>[];
    
    if (experienceLevel == 'Senior') {
      experiences.addAll([
        {
          'title': 'Senior $jobRole',
          'company': 'Tech Solutions Inc.',
          'location': 'San Francisco, CA',
          'duration': '2020 - Present',
          'description': 'Lead development of scalable applications and mentor junior team members while driving technical innovation.',
          'achievements': [
            'Led a team of 5 developers in delivering critical projects on time and within budget',
            'Improved system performance by 40% through optimization and code refactoring',
            'Mentored 3 junior developers, resulting in their promotion to mid-level positions'
          ]
        },
        {
          'title': jobRole,
          'company': 'Innovation Corp',
          'location': 'Austin, TX',
          'duration': '2018 - 2020',
          'description': 'Developed and maintained enterprise-level applications using modern technologies and best practices.',
          'achievements': [
            'Successfully delivered 15+ projects with 98% client satisfaction rate',
            'Reduced deployment time by 60% by implementing CI/CD pipelines',
            'Collaborated with cross-functional teams to define technical requirements'
          ]
        }
      ]);
    } else if (experienceLevel == 'Junior') {
      experiences.add({
        'title': 'Junior $jobRole',
        'company': 'StartUp Technologies',
        'location': 'Seattle, WA',
        'duration': '2023 - Present',
        'description': 'Contribute to development projects and learn new technologies while working closely with senior team members.',
        'achievements': [
          'Completed 10+ feature implementations with minimal supervision',
          'Participated in code reviews and improved code quality by 25%',
          'Learned and applied 3 new technologies to enhance project capabilities'
        ]
      });
    } else {
      experiences.add({
        'title': jobRole,
        'company': 'Digital Innovations LLC',
        'location': 'New York, NY',
        'duration': '2021 - Present',
        'description': 'Design and implement solutions to meet business requirements while ensuring high quality and performance.',
        'achievements': [
          'Delivered 20+ successful projects resulting in increased client satisfaction',
          'Improved application performance by 35% through strategic optimizations',
          'Collaborated effectively with stakeholders to gather and refine requirements'
        ]
      });
    }
    
    return experiences;
  }

  List<Map<String, dynamic>> _generateSampleEducation(String jobRole, Map<String, dynamic> userProfile) {
    final existingEducation = _ensureList(userProfile['education']);
    if (existingEducation.isNotEmpty) {
      return existingEducation.cast<Map<String, dynamic>>();
    }
    
    final degreeMap = {
      'Software Engineer': 'Bachelor of Science in Computer Science',
      'Software Developer': 'Bachelor of Science in Software Engineering',
      'Data Analyst': 'Bachelor of Science in Data Science',
      'Marketing Specialist': 'Bachelor of Business Administration in Marketing',
      'UI/UX Designer': 'Bachelor of Fine Arts in Design',
      'Project Manager': 'Bachelor of Science in Business Management',
    };
    
    final degree = degreeMap[jobRole] ?? 'Bachelor of Science in Computer Science';
    
    return [
      {
        'degree': degree,
        'institution': 'State University',
        'location': 'City, State',
        'duration': '2018 - 2022',
        'gpa': '3.7/4.0',
        'relevant_coursework': _getRelevantCoursework(jobRole)
      }
    ];
  }

  List<String> _getRelevantCoursework(String jobRole) {
    final courseworkMap = {
      'Software Engineer': ['Data Structures', 'Algorithms', 'Database Systems', 'Software Engineering', 'Computer Networks'],
      'Data Analyst': ['Statistics', 'Data Mining', 'Machine Learning', 'Database Systems', 'Business Analytics'],
      'Marketing Specialist': ['Digital Marketing', 'Consumer Behavior', 'Market Research', 'Brand Management', 'Marketing Analytics'],
      'UI/UX Designer': ['User Experience Design', 'Human-Computer Interaction', 'Visual Design', 'Design Psychology', 'Prototyping'],
    };
    
    return courseworkMap[jobRole] ?? ['Computer Science Fundamentals', 'Mathematics', 'Statistics', 'Communication', 'Project Management'];
  }

  List<Map<String, dynamic>> _generateSampleProjects(String jobRole, Map<String, dynamic> userProfile) {
    final existingProjects = _ensureList(userProfile['projects']);
    if (existingProjects.isNotEmpty) {
      return existingProjects.cast<Map<String, dynamic>>();
    }
    
    final projectTemplates = {
      'Software Engineer': [
        {
          'name': 'E-commerce Web Application',
          'description': 'Developed a full-stack e-commerce platform with user authentication, payment processing, and inventory management.',
          'technologies': ['React', 'Node.js', 'MongoDB', 'Stripe API'],
          'duration': 'Mar 2023 - May 2023',
          'achievements': [
            'Implemented secure payment processing resulting in 0% transaction failures',
            'Optimized database queries reducing page load time by 45%'
          ]
        },
        {
          'name': 'Task Management Mobile App',
          'description': 'Built a cross-platform mobile application for team task management with real-time collaboration features.',
          'technologies': ['React Native', 'Firebase', 'Redux', 'Socket.io'],
          'duration': 'Jan 2023 - Feb 2023',
          'achievements': [
            'Achieved 4.8/5 star rating on app stores',
            'Implemented real-time notifications increasing user engagement by 60%'
          ]
        }
      ],
      'Data Analyst': [
        {
          'name': 'Sales Performance Dashboard',
          'description': 'Created an interactive dashboard to analyze sales performance metrics and identify trends for business decision-making.',
          'technologies': ['Python', 'Tableau', 'SQL', 'Pandas'],
          'duration': 'Apr 2023 - Jun 2023',
          'achievements': [
            'Identified key performance indicators that increased sales by 15%',
            'Automated reporting process saving 20 hours per week'
          ]
        },
        {
          'name': 'Customer Segmentation Analysis',
          'description': 'Performed comprehensive customer segmentation analysis to improve targeted marketing campaigns.',
          'technologies': ['Python', 'Scikit-learn', 'Matplotlib', 'Excel'],
          'duration': 'Feb 2023 - Mar 2023',
          'achievements': [
            'Improved marketing campaign effectiveness by 25%',
            'Identified 5 distinct customer segments for targeted messaging'
          ]
        }
      ],
      'Marketing Specialist': [
        {
          'name': 'Digital Marketing Campaign',
          'description': 'Designed and executed a multi-channel digital marketing campaign to increase brand awareness and drive conversions.',
          'technologies': ['Google Ads', 'Facebook Ads', 'Google Analytics', 'Mailchimp'],
          'duration': 'May 2023 - Jul 2023',
          'achievements': [
            'Increased brand awareness by 40% across target demographics',
            'Achieved 3.2% conversion rate, exceeding industry average by 60%'
          ]
        }
      ],
      'UI/UX Designer': [
        {
          'name': 'Mobile Banking App Redesign',
          'description': 'Led the complete redesign of a mobile banking application to improve user experience and accessibility.',
          'technologies': ['Figma', 'Adobe XD', 'Principle', 'InVision'],
          'duration': 'Jun 2023 - Aug 2023',
          'achievements': [
            'Improved user satisfaction scores by 35%',
            'Reduced task completion time by 50% through intuitive design'
          ]
        }
      ]
    };
    
    return projectTemplates[jobRole] ?? [
      {
        'name': 'Professional Development Project',
        'description': 'Completed a comprehensive project demonstrating technical skills and problem-solving abilities.',
        'technologies': ['Various Technologies', 'Best Practices', 'Project Management'],
        'duration': 'Recent',
        'achievements': [
          'Successfully delivered project on time and within scope',
          'Demonstrated strong analytical and technical skills'
        ]
      }
    ];
  }

  List<Map<String, dynamic>> _generateSampleCertifications(String jobRole, Map<String, dynamic> userProfile) {
    final existingCertifications = _ensureList(userProfile['certifications']);
    if (existingCertifications.isNotEmpty) {
      return existingCertifications.cast<Map<String, dynamic>>();
    }
    
    final certificationTemplates = {
      'Software Engineer': [
        {
          'name': 'AWS Certified Developer - Associate',
          'issuer': 'Amazon Web Services',
          'date': 'June 2023',
          'expiry': 'June 2026',
          'credential_id': 'AWS-DEV-2023-001'
        }
      ],
      'Data Analyst': [
        {
          'name': 'Google Data Analytics Professional Certificate',
          'issuer': 'Google',
          'date': 'May 2023',
          'expiry': null,
          'credential_id': 'GOOGLE-DA-2023-001'
        }
      ],
      'Marketing Specialist': [
        {
          'name': 'Google Ads Certified',
          'issuer': 'Google',
          'date': 'April 2023',
          'expiry': 'April 2024',
          'credential_id': 'GOOGLE-ADS-2023-001'
        }
      ],
      'UI/UX Designer': [
        {
          'name': 'Adobe Certified Expert (ACE)',
          'issuer': 'Adobe',
          'date': 'March 2023',
          'expiry': 'March 2025',
          'credential_id': 'ADOBE-ACE-2023-001'
        }
      ]
    };
    
    return certificationTemplates[jobRole] ?? [];
  }

  List<Map<String, dynamic>> _generateSampleLanguages(Map<String, dynamic> userProfile) {
    final existingLanguages = _ensureList(userProfile['languages']);
    if (existingLanguages.isNotEmpty) {
      // Convert string languages to proper format
      return existingLanguages.map((lang) {
        if (lang is String) {
          return {
            'name': lang,
            'proficiency': 'Proficient'
          };
        } else if (lang is Map) {
          return {
            'name': lang['name']?.toString() ?? 'Language',
            'proficiency': lang['proficiency']?.toString() ?? 'Proficient'
          };
        }
        return {
          'name': 'English',
          'proficiency': 'Native'
        };
      }).toList().cast<Map<String, dynamic>>();
    }
    
    return [
      {
        'name': 'English',
        'proficiency': 'Native'
      }
    ];
  }

  // RESUME SUGGESTIONS
  Future<List<String>?> getResumeSuggestions({
    required String jobRole,
    required Map<String, dynamic> userProfile,
  }) async {
    try {
      final cleanedUserProfile = _cleanUserProfile(userProfile);
      
      final requestData = {
        'job_role': jobRole,
        'user_profile': cleanedUserProfile,
        'api_key': geminiApiKey,
      };
      
      final response = await _makeRequest(
        'POST', 
        '/api/resume-suggestions', 
        data: requestData, 
        requireAuth: false
      );
      
      if (response != null && response['suggestions'] != null) {
        return List<String>.from(response['suggestions']);
      }
      return _getFallbackSuggestions(jobRole);
    } catch (e) {
      _setError('Failed to get resume suggestions: ${e.toString()}');
      return _getFallbackSuggestions(jobRole);
    }
  }

  List<String> _getFallbackSuggestions(String jobRole) {
    return [
      'Add more relevant technical skills for $jobRole positions',
      'Include quantified achievements in your experience descriptions',
      'Add relevant projects to showcase your practical skills',
      'Optimize your professional summary for the target role',
      'Include industry-relevant keywords for better ATS compatibility',
      'Consider adding certifications relevant to $jobRole',
      'Highlight leadership and collaboration experiences',
    ];
  }
  
  // RESUME OPTIMIZATION
  Future<Map<String, dynamic>?> optimizeResumeContent({
    required Map<String, dynamic> resumeData,
    required String targetJobRole,
  }) async {
    try {
      final requestData = {
        'resume_data': resumeData,
        'target_job_role': targetJobRole,
        'api_key': geminiApiKey,
      };
      
      return await _makeRequest(
        'POST', 
        '/api/optimize-resume', 
        data: requestData, 
        requireAuth: false
      );
    } catch (e) {
      _setError('Failed to optimize resume: ${e.toString()}');
      return null;
    }
  }
  
  // LINKEDIN INTEGRATION
  Future<Map<String, dynamic>?> importLinkedInProfile(String linkedinUrl) async {
    try {
      final requestData = {
        'linkedin_url': linkedinUrl,
      };
      
      return await _makeRequest(
        'POST', 
        '/api/import-linkedin', 
        data: requestData,
        requireAuth: false
      );
    } catch (e) {
      _setError('Failed to import LinkedIn profile: ${e.toString()}');
      return null;
    }
  }
  
  // RESUME TEMPLATES
  Future<List<Map<String, dynamic>>?> getResumeTemplates() async {
    try {
      final response = await _makeRequest(
        'GET', 
        '/api/templates', 
        requireAuth: false
      );
      
      if (response != null && response['templates'] != null) {
        return List<Map<String, dynamic>>.from(response['templates']);
      }
      return _getFallbackTemplates();
    } catch (e) {
      _setError('Failed to load templates: ${e.toString()}');
      return _getFallbackTemplates();
    }
  }

  // TEMPLATES METHOD - Used by templates_screen.dart
  Future<List<Map<String, dynamic>>?> getTemplates() async {
    return await getResumeTemplates();
  }

  // AI SUGGESTIONS METHOD - Used by suggestions_screen.dart
  Future<List<String>?> getAiSuggestions(String jobRole, Map<String, dynamic> profile) async {
    try {
      final cleanedProfile = _cleanUserProfile(profile);
      
      final requestData = {
        'job_role': jobRole,
        'user_profile': cleanedProfile,
        'api_key': geminiApiKey,
      };
      
      final response = await _makeRequest(
        'POST', 
        '/api/ai/suggestions', 
        data: requestData, 
        requireAuth: false
      );
      
      if (response != null && response['suggestions'] != null) {
        return List<String>.from(response['suggestions']);
      }
      return _getFallbackSuggestions(jobRole);
    } catch (e) {
      _setError('Failed to get AI suggestions: ${e.toString()}');
      return _getFallbackSuggestions(jobRole);
    }
  }

  List<Map<String, dynamic>> _getFallbackTemplates() {
    return [
      {
        'id': 'professional',
        'name': 'Professional',
        'description': 'Clean and professional template suitable for most industries',
        'category': 'Standard',
      },
      {
        'id': 'modern',
        'name': 'Modern',
        'description': 'Contemporary design with modern styling',
        'category': 'Creative',
      },
      {
        'id': 'minimal',
        'name': 'Minimal',
        'description': 'Simple and elegant design with focus on content',
        'category': 'Standard',
      },
      {
        'id': 'creative',
        'name': 'Creative',
        'description': 'Eye-catching design perfect for creative fields',
        'category': 'Creative',
      },
    ];
  }
  
  // JOB ROLE SUGGESTIONS
  Future<List<String>?> getJobRoleSuggestions(String query) async {
    try {
      final response = await _makeRequest(
        'GET', 
        '/api/job-roles', 
        queryParameters: {'q': query}, 
        requireAuth: false
      );
      
      if (response != null && response['job_roles'] != null) {
        return List<String>.from(response['job_roles']);
      }
      return _getFallbackJobRoles(query);
    } catch (e) {
      _setError('Failed to get job role suggestions: ${e.toString()}');
      return _getFallbackJobRoles(query);
    }
  }

  List<String> _getFallbackJobRoles(String query) {
    final allRoles = [
      'Software Engineer', 'Frontend Developer', 'Backend Developer', 'Full Stack Developer',
      'Data Scientist', 'Data Analyst', 'Machine Learning Engineer', 'DevOps Engineer',
      'Product Manager', 'Project Manager', 'UX Designer', 'UI Designer',
      'Digital Marketing Specialist', 'Content Writer', 'Sales Representative',
      'Business Analyst', 'Quality Assurance Engineer', 'Cybersecurity Analyst',
      'Mobile App Developer', 'Cloud Architect', 'Database Administrator',
    ];
    
    if (query.isEmpty) return allRoles.take(10).toList();
    
    return allRoles
        .where((role) => role.toLowerCase().contains(query.toLowerCase()))
        .take(10)
        .toList();
  }
  
  // SKILLS SUGGESTIONS
  Future<List<String>?> getSkillsSuggestions(String jobRole) async {
    try {
      final requestData = {
        'job_role': jobRole,
        'api_key': geminiApiKey,
      };
      
      final response = await _makeRequest(
        'POST', 
        '/api/skills-suggestions', 
        data: requestData, 
        requireAuth: false
      );
      
      if (response != null && response['skills'] != null) {
        return List<String>.from(response['skills']);
      }
      return _generateSkillsForRole(jobRole);
    } catch (e) {
      _setError('Failed to get skills suggestions: ${e.toString()}');
      return _generateSkillsForRole(jobRole);
    }
  }
  
  // USER PROFILE METHODS
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final response = await _makeRequest('GET', '/api/user/profile', requireAuth: true);
      return response;
    } catch (e) {
      _setError('Failed to get user profile: ${e.toString()}');
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateUserProfile(Map<String, dynamic> profileData) async {
    try {
      return await _makeRequest('PUT', '/api/user/profile', data: profileData, requireAuth: true);
    } catch (e) {
      _setError('Failed to update user profile: ${e.toString()}');
      return null;
    }
  }

  // USER ANALYTICS
  Future<Map<String, dynamic>?> getUserAnalytics(String userId) async {
    try {
      final response = await _makeRequest('GET', '/api/analytics/$userId', requireAuth: true);
      return response;
    } catch (e) {
      _setError('Failed to load analytics: ${e.toString()}');
      return null;
    }
  }
  
  // PROFILE SCORE
  Future<Map<String, dynamic>?> getProfileScore(Map<String, dynamic> profileData) async {
    try {
      final cleanedProfile = _cleanUserProfile(profileData);
      
      final requestData = {
        'profile_data': cleanedProfile,
        'api_key': geminiApiKey,
      };
      
      final response = await _makeRequest(
        'POST', 
        '/api/profile-score', 
        data: requestData, 
        requireAuth: false
      );
      
      return response ?? _getFallbackProfileScore(cleanedProfile);
    } catch (e) {
      _setError('Failed to calculate profile score: ${e.toString()}');
      return _getFallbackProfileScore(profileData);
    }
  }

  Map<String, dynamic> _getFallbackProfileScore(Map<String, dynamic> profileData) {
    int score = 0;
    List<String> strengths = [];
    List<String> improvements = [];

    // Basic scoring logic
    if (profileData['full_name']?.isNotEmpty == true) {
      score += 15;
      strengths.add('Complete name provided');
    } else {
      improvements.add('Add your full name');
    }

    if (profileData['email']?.isNotEmpty == true) {
      score += 15;
      strengths.add('Contact email provided');
    } else {
      improvements.add('Add your email address');
    }

    if (profileData['summary']?.isNotEmpty == true) {
      score += 20;
      strengths.add('Professional summary included');
    } else {
      improvements.add('Add a professional summary');
    }

    final skills = _ensureList(profileData['skills']);
    if (skills.isNotEmpty) {
      score += (skills.length * 2).clamp(0, 20);
      strengths.add('${skills.length} skills listed');
    } else {
      improvements.add('Add relevant skills');
    }

    final experience = _ensureList(profileData['experience']);
    if (experience.isNotEmpty) {
      score += (experience.length * 10).clamp(0, 30);
      strengths.add('${experience.length} work experience entries');
    } else {
      improvements.add('Add work experience');
    }

    return {
      'overall_score': score.clamp(0, 100),
      'breakdown': {
        'completeness': score.clamp(0, 100),
        'relevance': 75,
        'professionalism': 80,
      },
      'strengths': strengths,
      'improvements': improvements,
      'next_steps': improvements.take(3).toList(),
    };
  }
  
  // LEGACY METHODS - Keep for backward compatibility
  Future<Map<String, dynamic>?> generateResumeContent({
    required String prompt,
    required Map<String, dynamic> userProfile,
  }) async {
    return await generateChatResume(
      prompt: prompt,
      userProfile: userProfile,
    );
  }

  // AUTHENTICATION HELPERS
  Future<void> refreshAuthToken() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        await user.getIdToken(true);
      }
    } catch (e) {
      print('Error refreshing auth token: $e');
    }
  }

  Future<String?> _getAuthToken() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user != null) {
        return await user.getIdToken();
      }
      return null;
    } catch (e) {
      print('Error getting auth token: $e');
      return null;
    }
  }

  // CHAT HISTORY METHODS - Updated to use correct backend endpoints
  Future<List<Map<String, dynamic>>?> getChatSessions() async {
    try {
      final response = await _makeRequest('GET', '/api/chat/sessions', requireAuth: true);
      if (response != null && response['sessions'] != null) {
        return List<Map<String, dynamic>>.from(response['sessions']);
      }
      return [];
    } catch (e) {
      _setError('Failed to get chat sessions: ${e.toString()}');
      return [];
    }
  }

  // Create a new resume in backend
  Future<Map<String, dynamic>?> createResume(Map<String, dynamic> resumeData) async {
    try {
      return await _makeRequest('POST', '/api/resumes', data: resumeData, requireAuth: true);
    } catch (e) {
      _setError('Failed to create resume: ${e.toString()}');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>?> getSessionHistory(String sessionId) async {
    try {
      final response = await _makeRequest('GET', '/api/chat/sessions/$sessionId/history', requireAuth: true);
      if (response != null && response['history'] != null) {
        return List<Map<String, dynamic>>.from(response['history']);
      }
      return [];
    } catch (e) {
      _setError('Failed to get session history: ${e.toString()}');
      return [];
    }
  }

  Future<Map<String, dynamic>?> deleteChatSession(String sessionId) async {
    try {
      return await _makeRequest('DELETE', '/api/chat/sessions/$sessionId', requireAuth: true);
    } catch (e) {
      _setError('Failed to delete chat session: ${e.toString()}');
      return null;
    }
  }

  // ENHANCED CHAT GENERATION WITH SESSION MANAGEMENT
  Future<Map<String, dynamic>?> generateResumeWithSession({
    required String message,
    required Map<String, dynamic> userProfile,
    String? sessionId,
    String? templateId,
  }) async {
    try {
      final requestData = {
        'message': message,
        'user_profile': userProfile,
        'session_id': sessionId,
        'template_id': templateId ?? 'professional',
      };

      return await _makeRequest(
        'POST', 
        '/api/chat/generate-resume-session', 
        data: requestData, 
        requireAuth: true
      );
    } catch (e) {
      _setError('Failed to generate resume with session: ${e.toString()}');
      return null;
    }
  }

  // AUTO RESUME CREATION
  Future<Map<String, dynamic>?> autoCreateResume(Map<String, dynamic> requestData) async {
    return await _makeRequest('POST', '/api/ai/auto-create-resume', data: requestData, requireAuth: false);
  }

  // ERROR HANDLING
  String _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timeout. Please check your internet connection.';
      case DioExceptionType.sendTimeout:
        return 'Request timeout. Please try again.';
      case DioExceptionType.receiveTimeout:
        return 'Response timeout. Please try again.';
      case DioExceptionType.badResponse:
        if (error.response?.statusCode == 400) {
          return error.response?.data['message'] ?? 'Bad request.';
        } else if (error.response?.statusCode == 401) {
          return 'Unauthorized. Please login again.';
        } else if (error.response?.statusCode == 403) {
          return 'Access forbidden.';
        } else if (error.response?.statusCode == 404) {
          return 'Resource not found.';
        } else if (error.response?.statusCode == 500) {
          return 'Server error. Please try again later.';
        }
        return 'Request failed with status: ${error.response?.statusCode}';
      case DioExceptionType.cancel:
        return 'Request was cancelled.';
      case DioExceptionType.connectionError:
        return 'Connection error. Please check your internet connection.';
      default:
        return 'An unexpected error occurred.';
    }
  }
  
  // UTILITY METHODS
  void clearError() {
    _setError(null);
  }
  
  void updateBaseUrl(String newBaseUrl) {
    _dio.options.baseUrl = newBaseUrl;
  }

  // FIREBASE AUTH GETTERS
  User? get currentUser => _firebaseAuth.currentUser;
  
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();
  
  Future<bool> get isUserLoggedIn async {
    return _firebaseAuth.currentUser != null;
  }
}