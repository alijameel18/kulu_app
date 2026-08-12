import 'package:flutter/material.dart';

import 'kyc_form_section.dart';

class KYCVerificationScreen extends StatefulWidget {
  @override
  State<KYCVerificationScreen> createState() => _KYCVerificationScreenState();
}

class _KYCVerificationScreenState extends State<KYCVerificationScreen> {
  final TextEditingController _bankAccController = TextEditingController();
  final TextEditingController _ifscController = TextEditingController();
  Map<String, String?> _uploadedFiles = {};
  String? _selectedAddressProof;
  bool _isUploading = false;
  String? _uploadingKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('KYC Verification')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: KYCFormSection(
          bankAccController: _bankAccController,
          ifscController: _ifscController,
          selectedAddressProof: _selectedAddressProof,
          onAddressProofChanged: (value) {
            setState(() => _selectedAddressProof = value);
          },
          uploadedFiles: _uploadedFiles,
          onUploadComplete: (fileKey, cloudinaryUrl) {
            setState(() {
              if (cloudinaryUrl == null) {
                // Upload started
                _isUploading = true;
                _uploadingKey = fileKey;
              } else {
                // Upload completed
                _isUploading = false;
                _uploadingKey = null;
                if (cloudinaryUrl.isNotEmpty) {
                  _uploadedFiles[fileKey] = cloudinaryUrl;
                }
              }
            });
          },
          isUploading: _isUploading,
          uploadingKey: _uploadingKey,
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _submitKYC,
        icon: Icon(Icons.check),
        label: Text('Submit KYC'),
      ),
    );
  }

  Future<void> _submitKYC() async {
    // Save Cloudinary URLs to your database
    final kycData = {
      'bank_account': _bankAccController.text,
      'ifsc_code': _ifscController.text,
      'address_proof_type': _selectedAddressProof,
      'aadhaar_front_url': _uploadedFiles['aadhaar_front'],
      'aadhaar_back_url': _uploadedFiles['aadhaar_back'],
      'address_proof_url': _uploadedFiles['address_proof'],
      'submitted_at': DateTime.now(),
    };

    print('KYC Data with Cloudinary URLs: $kycData');
    // await FirebaseFirestore.instance.collection('kyc').add(kycData);
  }
}