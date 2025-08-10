import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smart_resume_builder/core/constants/app_colors.dart';
import 'package:smart_resume_builder/core/constants/app_theme.dart';
import 'package:smart_resume_builder/core/services/api_service.dart';
import 'package:smart_resume_builder/core/services/auth_service.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _templates = [];
  int? _editingTemplateIndex;
  final Map<String, TextEditingController> _formControllers = {};

  // Sample templates data
  final List<Map<String, dynamic>> sampleTemplates = [
    {
      'id': '1',
      'name': 'Professional Blue',
      'description': 'Clean professional design with blue accents',
      'style': 'modern',
      'sections': ['summary', 'experience', 'education', 'skills'],
      'previewColor': Colors.blue,
      'data': {
        'personal_info': {
          'name': 'John Doe',
          'email': 'john.doe@example.com',
          'phone': '(123) 456-7890',
          'address': '123 Main St, City, Country'
        },
        'summary': 'Experienced software developer with 5+ years in mobile and web applications.',
        'experience': [
          {
            'title': 'Senior Developer',
            'company': 'Tech Solutions Inc.',
            'duration': '2019 - Present',
            'description': 'Led team of 5 developers in creating enterprise applications.'
          },
          {
            'title': 'Junior Developer',
            'company': 'Web Works LLC',
            'duration': '2017 - 2019',
            'description': 'Developed and maintained company websites.'
          }
        ],
        'education': [
          {
            'degree': 'B.S. Computer Science',
            'institution': 'State University',
            'year': '2017'
          }
        ],
        'skills': ['Flutter', 'Dart', 'Firebase', 'UI/UX Design']
      }
    },
    {
      'id': '2',
      'name': 'Creative Red',
      'description': 'Modern creative layout with red highlights',
      'style': 'creative',
      'sections': ['summary', 'projects', 'skills', 'languages'],
      'previewColor': Colors.red,
      'data': {
        'personal_info': {
          'name': 'Jane Smith',
          'email': 'jane.smith@example.com',
          'phone': '(987) 654-3210',
          'address': '456 Creative Ave, Town, Country'
        },
        'summary': 'Creative designer and developer passionate about user experience.',
        'projects': [
          {
            'name': 'E-commerce App',
            'description': 'Developed a full-stack e-commerce solution with React and Node.js',
            'technologies': ['React', 'Node.js', 'MongoDB']
          },
          {
            'name': 'Portfolio Website',
            'description': 'Designed and built a portfolio website for a local artist',
            'technologies': ['HTML/CSS', 'JavaScript']
          }
        ],
        'skills': ['UI Design', 'Frontend Development', 'Prototyping'],
        'languages': ['English (Fluent)', 'Spanish (Intermediate)']
      }
    },
    {
      'id': '3',
      'name': 'Classic Black',
      'description': 'Traditional resume format with timeless elegance',
      'style': 'classic',
      'sections': ['summary', 'experience', 'education', 'certifications'],
      'previewColor': Colors.black,
      'data': {
        'personal_info': {
          'name': 'Robert Johnson',
          'email': 'robert.j@example.com',
          'phone': '(555) 123-4567',
          'address': '789 Professional Blvd, City, Country'
        },
        'summary': 'Finance professional with expertise in investment strategies and portfolio management.',
        'experience': [
          {
            'title': 'Financial Analyst',
            'company': 'Global Finance Corp',
            'duration': '2018 - Present',
            'description': 'Analyzed market trends and provided investment recommendations.'
          }
        ],
        'education': [
          {
            'degree': 'MBA in Finance',
            'institution': 'Business University',
            'year': '2018'
          },
          {
            'degree': 'B.S. Economics',
            'institution': 'State College',
            'year': '2016'
          }
        ],
        'certifications': ['CFA Level II', 'FRM Part I']
      }
    },
    {
      'id': '4',
      'name': 'Minimalist Green',
      'description': 'Simple and clean design with green accents',
      'style': 'minimalist',
      'sections': ['summary', 'skills', 'projects', 'education'],
      'previewColor': Colors.green,
      'data': {
        'personal_info': {
          'name': 'Sarah Williams',
          'email': 'sarah.w@example.com',
          'phone': '(222) 333-4444',
          'address': '321 Minimal St, Town, Country'
        },
        'summary': 'UX/UI designer focused on creating intuitive user experiences.',
        'skills': ['Figma', 'Adobe XD', 'User Research', 'Prototyping'],
        'projects': [
          {
            'name': 'Mobile Banking App',
            'description': 'Redesigned the user interface for a mobile banking application',
            'technologies': ['Figma', 'iOS Human Interface']
          }
        ],
        'education': [
          {
            'degree': 'B.A. Design',
            'institution': 'Art Institute',
            'year': '2020'
          }
        ]
      }
    },
    {
      'id': '5',
      'name': 'Academic Purple',
      'description': 'Formal layout ideal for academic and research positions',
      'style': 'academic',
      'sections': ['summary', 'education', 'publications', 'research'],
      'previewColor': Colors.purple,
      'data': {
        'personal_info': {
          'name': 'Dr. Michael Chen',
          'email': 'm.chen@example.com',
          'phone': '(777) 888-9999',
          'address': '555 Academic Way, City, Country'
        },
        'summary': 'Research scientist specializing in biotechnology and genetic engineering.',
        'education': [
          {
            'degree': 'Ph.D. Biotechnology',
            'institution': 'Research University',
            'year': '2022'
          },
          {
            'degree': 'M.S. Biology',
            'institution': 'Science College',
            'year': '2018'
          }
        ],
        'publications': [
          {
            'title': 'CRISPR-based genome editing techniques',
            'journal': 'Journal of Genetic Engineering',
            'year': '2021'
          }
        ],
        'research': [
          {
            'title': 'Gene Therapy Applications',
            'institution': 'BioTech Labs',
            'duration': '2019-2022',
            'description': 'Developed novel delivery methods for gene therapy treatments'
          }
        ]
      }
    }
  ];

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  @override
  void dispose() {
    // Dispose all text controllers
    for (var controller in _formControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadTemplates() async {
    setState(() {
      _isLoading = true;
    });

    // In a real app, you would fetch from API
    // final apiService = context.read<ApiService>();
    // final response = await apiService.getTemplates();
    
    // For demo, using sample data
    await Future.delayed(const Duration(seconds: 1));
    
    setState(() {
      _templates = sampleTemplates;
      _isLoading = false;
    });
  }

  void _startEditingTemplate(int index) {
    setState(() {
      _editingTemplateIndex = index;
      _initializeFormControllers(_templates[index]['data']);
    });
  }

  void _initializeFormControllers(Map<String, dynamic> templateData) {
    // Clear existing controllers
    for (var controller in _formControllers.values) {
      controller.dispose();
    }
    _formControllers.clear();

    // Initialize controllers for all fields
    _formControllers['name'] = TextEditingController(text: templateData['personal_info']['name'] ?? '');
    _formControllers['email'] = TextEditingController(text: templateData['personal_info']['email'] ?? '');
    _formControllers['phone'] = TextEditingController(text: templateData['personal_info']['phone'] ?? '');
    _formControllers['address'] = TextEditingController(text: templateData['personal_info']['address'] ?? '');
    _formControllers['summary'] = TextEditingController(text: templateData['summary'] ?? '');

    // Initialize dynamic sections
    if (templateData['experience'] != null) {
      for (int i = 0; i < templateData['experience'].length; i++) {
        _formControllers['exp_title_$i'] = TextEditingController(text: templateData['experience'][i]['title'] ?? '');
        _formControllers['exp_company_$i'] = TextEditingController(text: templateData['experience'][i]['company'] ?? '');
        _formControllers['exp_duration_$i'] = TextEditingController(text: templateData['experience'][i]['duration'] ?? '');
        _formControllers['exp_desc_$i'] = TextEditingController(text: templateData['experience'][i]['description'] ?? '');
      }
    }

    if (templateData['education'] != null) {
      for (int i = 0; i < templateData['education'].length; i++) {
        _formControllers['edu_degree_$i'] = TextEditingController(text: templateData['education'][i]['degree'] ?? '');
        _formControllers['edu_institution_$i'] = TextEditingController(text: templateData['education'][i]['institution'] ?? '');
        _formControllers['edu_year_$i'] = TextEditingController(text: templateData['education'][i]['year'] ?? '');
      }
    }

    if (templateData['skills'] != null) {
      _formControllers['skills'] = TextEditingController(text: templateData['skills'].join(', '));
    }
  }

  Future<void> _saveTemplate() async {
    if (_editingTemplateIndex == null) return;

    // Get the updated data from form controllers
    final updatedData = {
      'personal_info': {
        'name': _formControllers['name']?.text ?? '',
        'email': _formControllers['email']?.text ?? '',
        'phone': _formControllers['phone']?.text ?? '',
        'address': _formControllers['address']?.text ?? '',
      },
      'summary': _formControllers['summary']?.text ?? '',
    };

    // Update experience
    final template = _templates[_editingTemplateIndex!];
    if (template['sections'].contains('experience')) {
      final experiences = [];
      int i = 0;
      while (_formControllers.containsKey('exp_title_$i')) {
        experiences.add({
          'title': _formControllers['exp_title_$i']?.text ?? '',
          'company': _formControllers['exp_company_$i']?.text ?? '',
          'duration': _formControllers['exp_duration_$i']?.text ?? '',
          'description': _formControllers['exp_desc_$i']?.text ?? '',
        });
        i++;
      }
      updatedData['experience'] = experiences;
    }

    // Update education
    if (template['sections'].contains('education')) {
      final educations = [];
      int i = 0;
      while (_formControllers.containsKey('edu_degree_$i')) {
        educations.add({
          'degree': _formControllers['edu_degree_$i']?.text ?? '',
          'institution': _formControllers['edu_institution_$i']?.text ?? '',
          'year': _formControllers['edu_year_$i']?.text ?? '',
        });
        i++;
      }
      updatedData['education'] = educations;
    }

    // Update skills
    if (template['sections'].contains('skills')) {
      updatedData['skills'] = _formControllers['skills']?.text.split(', ') ?? [];
    }

    // In a real app, you would save to API here
    // final apiService = context.read<ApiService>();
    // await apiService.updateTemplate(_templates[_editingTemplateIndex!]['id'], updatedData);

    setState(() {
      _templates[_editingTemplateIndex!]['data'] = updatedData;
      _editingTemplateIndex = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Template saved successfully')),
    );
  }

  Future<void> _downloadResume() async {
    // For now, just show a preview dialog
    if (_editingTemplateIndex == null) return;

    final template = _templates[_editingTemplateIndex!];
    final data = template['data'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${template['name']} Resume Preview'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data['personal_info']['name'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(data['personal_info']['email']),
              Text(data['personal_info']['phone']),
              Text(data['personal_info']['address']),
              const SizedBox(height: 16),
              const Text('Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(data['summary']),
              if (data['experience'] != null) ...[
                const SizedBox(height: 16),
                const Text('Experience', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                for (var exp in data['experience']) ...[
                  const SizedBox(height: 8),
                  Text('${exp['title']} at ${exp['company']} (${exp['duration']})',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(exp['description']),
                ],
              ],
              if (data['education'] != null) ...[
                const SizedBox(height: 16),
                const Text('Education', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                for (var edu in data['education']) ...[
                  const SizedBox(height: 8),
                  Text('${edu['degree']} - ${edu['institution']} (${edu['year']})'),
                ],
              ],
              if (data['skills'] != null) ...[
                const SizedBox(height: 16),
                const Text('Skills', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(data['skills'].join(', ')),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              // In a real app, this would generate and save the PDF
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('PDF generation would happen here')),
              );
              Navigator.pop(context);
            },
            child: const Text('Download PDF'),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplatePreview(Map<String, dynamic> template, int index) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: () => _startEditingTemplate(index),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    template['name'],
                    style: AppTheme.h4.copyWith(color: template['previewColor']),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: template['previewColor'],
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(template['description']),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: template['sections']
                    .map<Widget>((section) => Chip(
                          label: Text(
                            section.toString().toUpperCase(),
                            style: const TextStyle(fontSize: 10),
                          ),
                          backgroundColor: template['previewColor'].withOpacity(0.1),
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditTemplateForm(Map<String, dynamic> template) {
    final data = template['data'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Editing: ${template['name']}',
            style: AppTheme.h3,
          ),
          const SizedBox(height: 20),
          const Text('Personal Information', style: AppTheme.h4),
          _buildTextField('Name', 'name'),
          _buildTextField('Email', 'email'),
          _buildTextField('Phone', 'phone'),
          _buildTextField('Address', 'address'),
          const SizedBox(height: 20),
          const Text('Professional Summary', style: AppTheme.h4),
          _buildTextField('Summary', 'summary', maxLines: 3),
          
          if (template['sections'].contains('experience')) ...[
            const SizedBox(height: 20),
            const Text('Work Experience', style: AppTheme.h4),
            for (int i = 0; i < (data['experience']?.length ?? 0); i++) ...[
              _buildTextField('Job Title', 'exp_title_$i'),
              _buildTextField('Company', 'exp_company_$i'),
              _buildTextField('Duration', 'exp_duration_$i'),
              _buildTextField('Description', 'exp_desc_$i', maxLines: 2),
              const SizedBox(height: 10),
            ],
          ],
          
          if (template['sections'].contains('education')) ...[
            const SizedBox(height: 20),
            const Text('Education', style: AppTheme.h4),
            for (int i = 0; i < (data['education']?.length ?? 0); i++) ...[
              _buildTextField('Degree', 'edu_degree_$i'),
              _buildTextField('Institution', 'edu_institution_$i'),
              _buildTextField('Year', 'edu_year_$i'),
              const SizedBox(height: 10),
            ],
          ],
          
          if (template['sections'].contains('skills')) ...[
            const SizedBox(height: 20),
            const Text('Skills (comma separated)', style: AppTheme.h4),
            _buildTextField('Skills', 'skills', maxLines: 2),
          ],
          
          const SizedBox(height: 30),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                onPressed: () => setState(() { _editingTemplateIndex = null; }),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: _saveTemplate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: const Text('Save Template'),
              ),
              ElevatedButton(
                onPressed: _downloadResume,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                ),
                child: const Text('Preview & Download'),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, String controllerKey, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _formControllers[controllerKey],
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        maxLines: maxLines,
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
        title: const Text('Resume Templates'),
        actions: [
          if (_editingTemplateIndex != null)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveTemplate,
            ),
        ],
      ),
      body: _editingTemplateIndex == null
          ? ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _templates.length,
              itemBuilder: (context, index) {
                return _buildTemplatePreview(_templates[index], index);
              },
            )
          : _buildEditTemplateForm(_templates[_editingTemplateIndex!]),
    );
  }
}