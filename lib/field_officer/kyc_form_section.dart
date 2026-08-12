import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';

class KYCFormSection extends StatefulWidget {
  // Controllers and State
  final TextEditingController bankAccController;
  final TextEditingController ifscController;
  final String? selectedAddressProof;
  final Function(String?) onAddressProofChanged;

  // Upload state
  final Map<String, String?> uploadedFiles;
  final Function(String fileKey, String? fileUrl) onUploadComplete;

  const KYCFormSection({
    super.key,
    required this.bankAccController,
    required this.ifscController,
    required this.selectedAddressProof,
    required this.onAddressProofChanged,
    required this.uploadedFiles,
    required this.onUploadComplete, required bool isUploading, String? uploadingKey,
  });

  @override
  State<KYCFormSection> createState() => _KYCFormSectionState();
}

class _KYCFormSectionState extends State<KYCFormSection> {
  // 🔥 Use your CloudinaryService
  final CloudinaryService _cloudinaryService = CloudinaryService();

  // Track which file is currently uploading
  String? _uploadingKey;
  bool get _isUploading => _uploadingKey != null;

  @override
  Widget build(BuildContext context) {
    final List<String> _addressProofOptions = [
      "Voter ID",
      "Electricity Bill",
      "Ration Card"
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. IDENTITY PROOF SECTION
        _buildSectionTitle("Identity Proof (Aadhaar)"),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildUploadCard("Front Side", "aadhaar_front")),
            const SizedBox(width: 12),
            Expanded(child: _buildUploadCard("Back Side", "aadhaar_back")),
          ],
        ),

        const SizedBox(height: 30),

        // 2. ADDRESS PROOF SECTION
        _buildSectionTitle("Address Proof"),
        const SizedBox(height: 12),
        _buildDropdownField("Select Document Type", _addressProofOptions),
        const SizedBox(height: 12),
        _buildUploadCard("Upload Document Photo", "address_proof", isWide: true),

        const SizedBox(height: 30),

        // 3. BANK DETAILS SECTION
        _buildSectionTitle("Bank Details"),
        const SizedBox(height: 12),
        _buildTextField(
          "Bank Account Number",
          Icons.account_balance,
          widget.bankAccController,
          isNumber: true,
        ),
        const SizedBox(height: 16),
        _buildTextField("IFSC Code", Icons.code, widget.ifscController),
      ],
    );
  }

  Widget _buildUploadCard(String label, String fileKey, {bool isWide = false}) {
    bool isUploaded = widget.uploadedFiles[fileKey] != null &&
        widget.uploadedFiles[fileKey]!.isNotEmpty;
    bool isCurrentlyUploading = _uploadingKey == fileKey;
    String? fileUrl = widget.uploadedFiles[fileKey];

    return GestureDetector(
      onTap: () {
        if (!isUploaded && !_isUploading) {
          _showImagePicker(fileKey);
        } else if (isUploaded) {
          _showUploadedOptions(fileKey, fileUrl!);
        }
      },
      child: Container(
        height: isWide ? 100 : 130,
        width: double.infinity,
        decoration: BoxDecoration(
          color: isUploaded ? const Color(0xFFF0FDF4) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: isUploaded
              ? Border.all(color: Colors.green, width: 1.5)
              : Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
          boxShadow: isUploaded
              ? []
              : [
            BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 4,
              offset: const Offset(0, 2),
            )
          ],
        ),
        child: isCurrentlyUploading
            ? const Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF0F172A),
          ),
        )
            : isUploaded
            ? _buildUploadedState(fileUrl!)
            : _buildEmptyState(label),
      ),
    );
  }

  Widget _buildEmptyState(String label) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: const Icon(
            Icons.cloud_upload_outlined,
            color: Color(0xFF64748B),
            size: 24,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF334155),
          ),
        ),
        Text(
          "Tap to upload",
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildUploadedState(String fileUrl) {
    String displayName = _extractFileName(fileUrl);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.check_circle, color: Colors.green, size: 28),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Column(
            children: [
              Text(
                displayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Tap to view/replace",
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  color: Colors.blue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Text(
          "Uploaded",
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            color: Colors.green,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _extractFileName(String url) {
    try {
      Uri uri = Uri.parse(url);
      List<String> segments = uri.pathSegments;
      if (segments.isNotEmpty) {
        String fileName = segments.last;
        // Remove any query parameters
        fileName = fileName.split('?').first;
        return fileName.length > 15 ? "${fileName.substring(0, 15)}..." : fileName;
      }
    } catch (e) {
      print('Error extracting filename: $e');
    }
    return "Document";
  }

  void _showImagePicker(String key) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Select Source",
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildPickerOption(Icons.camera_alt, "Camera", key),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildPickerOption(Icons.photo_library, "Gallery", key),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showUploadedOptions(String fileKey, String fileUrl) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Document Options",
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.visibility, color: Color(0xFF0F172A)),
              title: Text(
                "View Document",
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(context);
                _viewDocument(fileUrl);
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh, color: Colors.orange),
              title: Text(
                "Replace Document",
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(context);
                _showImagePicker(fileKey);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: Text(
                "Remove Document",
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              onTap: () {
                Navigator.pop(context);
                _removeDocument(fileKey);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _removeDocument(String fileKey) {
    widget.onUploadComplete(fileKey, null);
    _showSnackBar('Document removed', Colors.orange);
  }

  Widget _buildPickerOption(IconData icon, String label, String key) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        _uploadImage(key, label.toLowerCase());
      },
      child: Container(
        height: 90,
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: const Color(0xFF0F172A)),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadImage(String fileKey, String source) async {
    try {
      // Set uploading state
      setState(() {
        _uploadingKey = fileKey;
      });

      // Determine image source
      ImageSource imageSource = source == 'camera'
          ? ImageSource.camera
          : ImageSource.gallery;

      // 🔥 Use CloudinaryService to upload
      final cloudinaryUrl = await _cloudinaryService.uploadImage(
        source: imageSource,
        folder: 'kyc_documents',
        publicId: 'kyc_${fileKey}_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (cloudinaryUrl != null && cloudinaryUrl.isNotEmpty) {
        // Success
        widget.onUploadComplete(fileKey, cloudinaryUrl);
        if (mounted) {
          _showSnackBar('✓ Document uploaded successfully!', Colors.green);
        }
      } else if (cloudinaryUrl == null) {
        // User cancelled or no file picked
        if (mounted) {
          setState(() {
            _uploadingKey = null;
          });
        }
      } else {
        // Failed
        widget.onUploadComplete(fileKey, null);
        if (mounted) {
          _showSnackBar('✗ Upload failed. Please try again.', Colors.red);
        }
      }
    } catch (e) {
      print('Error uploading image: $e');
      widget.onUploadComplete(fileKey, null);
      if (mounted) {
        _showSnackBar('✗ Error: ${e.toString()}', Colors.red);
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingKey = null;
        });
      }
    }
  }

  void _viewDocument(String url) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Document Preview',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            // Image
            Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
                maxWidth: MediaQuery.of(context).size.width * 0.9,
              ),
              child: Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(50.0),
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Padding(
                    padding: const EdgeInsets.all(50.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, color: Colors.red, size: 50),
                        const SizedBox(height: 10),
                        Text(
                          'Failed to load image',
                          style: GoogleFonts.plusJakartaSans(),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF334155),
      ),
    );
  }

  Widget _buildTextField(
      String label,
      IconData icon,
      TextEditingController controller, {
        bool isNumber = false,
      }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 4,
            offset: const Offset(0, 2),
          )
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w500,
          color: const Color(0xFF0F172A),
          fontSize: 14,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.plusJakartaSans(
            color: Colors.grey,
            fontSize: 14,
          ),
          prefixIcon: Icon(icon, color: const Color(0xFF64748B), size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 16,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownField(String label, List<String> items) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 4,
            offset: const Offset(0, 2),
          )
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          value: widget.selectedAddressProof,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: GoogleFonts.plusJakartaSans(
              color: Colors.grey,
              fontSize: 14,
            ),
            border: InputBorder.none,
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF64748B),
          ),
          items: items
              .map((e) => DropdownMenuItem(
            value: e,
            child: Text(
              e,
              style: GoogleFonts.plusJakartaSans(fontSize: 14),
            ),
          ))
              .toList(),
          onChanged: widget.onAddressProofChanged,
        ),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}