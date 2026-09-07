import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import '../../../../core/constants/app_colors.dart';
import '../../data/repositories/profile_api.dart';

class OrphanageVerificationScreen extends StatefulWidget {
  const OrphanageVerificationScreen({super.key});

  @override
  State<OrphanageVerificationScreen> createState() => _OrphanageVerificationScreenState();
}

class _OrphanageVerificationScreenState extends State<OrphanageVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _yearsController = TextEditingController();
  final _directorNameController = TextEditingController();
  final _fundingSourceController = TextEditingController();
  
  final ProfileApi _api = ProfileApi();
  bool _isUploading = false;
  bool _isLoadingStatus = true;
  bool _isSuccess = false;
  String? _adminNotes;
  String? _currentStatus;
  
  final List<File> _documents = [];

  @override
  void initState() {
    super.initState();
    _loadPreviousVerification();
  }

  Future<void> _loadPreviousVerification() async {
    try {
      final data = await _api.getMyVerification();
      if (mounted) {
        setState(() {
          if (data.isNotEmpty) {
            _currentStatus = data['status'];
            _adminNotes = data['admin_notes'];
            
            // Pre-fill answers if they exist
            if (data['answers'] != null) {
              final Map<String, dynamic> answers = data['answers'];
              _yearsController.text = answers['years_operating']?.toString() ?? '';
              _directorNameController.text = answers['director_name']?.toString() ?? '';
              _fundingSourceController.text = answers['funding_source']?.toString() ?? '';
            }
          }
          _isLoadingStatus = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingStatus = false);
      }
    }
  }

  Future<void> _pickDocuments() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'doc', 'docx'],
    );

    if (result != null) {
      setState(() {
        _documents.addAll(result.paths.where((path) => path != null).map((path) => File(path!)));
      });
    }
  }

  void _removeDocument(int index) {
    setState(() {
      _documents.removeAt(index);
    });
  }

  Future<void> _submitVerification() async {
    if (_formKey.currentState!.validate()) {
      if (_documents.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please upload at least one document'), backgroundColor: Colors.red)
        );
        return;
      }
      
      setState(() => _isUploading = true);
      
      try {
        final answers = {
          'years_operating': _yearsController.text,
          'director_name': _directorNameController.text,
          'funding_source': _fundingSourceController.text,
        };
        
        await _api.submitVerification(answers, _documents);
        
        setState(() => _isSuccess = true);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red)
        );
      } finally {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  void dispose() {
    _yearsController.dispose();
    _directorNameController.dispose();
    _fundingSourceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _isSuccess ? null : AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Verification',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: _isSuccess ? _buildSuccessView() : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isLoadingStatus)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else ...[
                if (_currentStatus == 'rejected' && _adminNotes != null && _adminNotes!.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 24),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.error_outline, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Verification Rejected',
                              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Reason: $_adminNotes',
                          style: const TextStyle(color: Colors.red, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.primaryBlue),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'To ensure trust and transparency on the platform, we require all orphanages to verify their identity and operational status.',
                        style: TextStyle(color: AppColors.primaryBlue, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              const Text('Questionnaire', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              
              _buildTextField(
                controller: _yearsController,
                label: 'How many years have you been operating?',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),
              
              _buildTextField(
                controller: _directorNameController,
                label: '(Full name of director / Founder)',
              ),
              const SizedBox(height: 16),
              
              _buildTextField(
                controller: _fundingSourceController,
                label: 'Primary source of funding',
                maxLines: 3,
              ),
              
              const SizedBox(height: 32),
              const Text('Official Documents', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Please upload clear copies of your registration certificate and tax exemption documents (if applicable).',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 16),
              
              if (_documents.isNotEmpty) ...[
                const SizedBox(height: 16),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _documents.length,
                    itemBuilder: (context, index) {
                      final doc = _documents[index];
                      final ext = p.extension(doc.path).toLowerCase();
                      final isImage = ['.jpg', '.jpeg', '.png'].contains(ext);

                      return Stack(
                        children: [
                          Container(
                            width: 100,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: isImage
                                  ? Image.file(doc, fit: BoxFit.cover)
                                  : Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          ext == '.pdf' ? Icons.picture_as_pdf : Icons.description,
                                          size: 40,
                                          color: ext == '.pdf' ? Colors.red : Colors.blue,
                                        ),
                                        const SizedBox(height: 4),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          child: Text(
                                            p.basename(doc.path),
                                            style: const TextStyle(fontSize: 10),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          Positioned(
                            top: -8,
                            right: 4,
                            child: IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, color: Colors.white, size: 14),
                              ),
                              onPressed: () => _removeDocument(index),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
              
              const SizedBox(height: 16),
              
              InkWell(
                onTap: _pickDocuments,
                child: Container(
                  height: 120,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F8F9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8ECF4), style: BorderStyle.solid),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_upload_outlined, color: AppColors.primaryBlue, size: 40),
                      const SizedBox(height: 8),
                      Text(_documents.isEmpty ? 'Tap to upload documents' : 'Tap to add more', style: const TextStyle(color: AppColors.primaryBlue, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      const Text('JPG, PNG, PDF, or DOC (Max 5MB)', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 40),
              
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isUploading ? null : _submitVerification,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: _isUploading 
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Submit for Review', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 20),
              ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.pending_actions_rounded, color: Colors.orange, size: 80),
            ),
            const SizedBox(height: 32),
            const Text(
              'Documents Submitted!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your verification request has been successfully submitted. Our team will review your documents. Your status is now Pending.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey, height: 1.5),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  // Pop back to profile screen and maybe return true to trigger a reload
                  Navigator.pop(context, true);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                ),
                child: const Text('Back to Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: (value) => value == null || value.isEmpty ? 'This field is required' : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFF7F8F9),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE8ECF4)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE8ECF4)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryBlue),
            ),
          ),
        ),
      ],
    );
  }
}
