import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  // 🔴 REPLACE WITH YOUR DETAILS
  final String cloudName = "dd4ltmvcj";
  final String uploadPreset = "kulu_upload";

  /// Upload document using file picker (for PDFs, docs, etc.)
  Future<String?> uploadDocument() async {
    try {
      // 1. Pick File
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'png', 'doc', 'docx'],
      );

      if (result != null && result.files.single.path != null) {
        File file = File(result.files.single.path!);
        return await _uploadToCloudinary(file);
      } else {
        // User canceled picker
        return null;
      }
    } catch (e) {
      print("Error uploading document: $e");
      return null;
    }
  }

  /// Upload image from camera or gallery (for KYC photos)
  Future<String?> uploadImage({
    required ImageSource source,
    String? folder,
    String? publicId,
  }) async {
    try {
      final ImagePicker picker = ImagePicker();

      // Pick image
      final XFile? pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 70, // Compress to reduce file size
        maxWidth: 1024,   // Limit resolution
        maxHeight: 1024,  // 🔥 Added height limit
      );

      if (pickedFile != null) {
        File file = File(pickedFile.path);
        return await _uploadToCloudinary(
          file,
          folder: folder,
          publicId: publicId,
        );
      } else {
        // User canceled picker
        return null;
      }
    } catch (e) {
      print("Error uploading image: $e");
      return null;
    }
  }

  /// Core upload function to Cloudinary
  Future<String?> _uploadToCloudinary(
      File file, {
        String? folder,
        String? publicId,
      }) async {
    try {
      print('📤 Starting upload to Cloudinary...');

      // Create Upload Request
      var uri = Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/auto/upload");
      var request = http.MultipartRequest("POST", uri);

      // Add file
      var multipartFile = await http.MultipartFile.fromPath('file', file.path);
      request.files.add(multipartFile);

      // Add required fields
      request.fields['upload_preset'] = uploadPreset;
      request.fields['resource_type'] = 'auto'; // Auto-detects pdf/image/video

      // Optional fields
      if (folder != null) {
        request.fields['folder'] = folder;
      }
      if (publicId != null) {
        request.fields['public_id'] = publicId;
      }

      print('📤 Uploading with preset: $uploadPreset');

      // Send Request with timeout
      var response = await request.send().timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          throw Exception('Upload timeout - check your internet connection');
        },
      );

      print('📥 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        var responseData = await response.stream.toBytes();
        var responseString = String.fromCharCodes(responseData);
        var jsonMap = jsonDecode(responseString);

        // Return the Secure URL
        String secureUrl = jsonMap['secure_url'];
        print('✅ Upload successful: $secureUrl');
        return secureUrl;
      } else {
        var responseData = await response.stream.toBytes();
        var responseString = String.fromCharCodes(responseData);
        print("❌ Upload Failed: ${response.statusCode}");
        print("Response: $responseString");

        // Try to parse error message
        try {
          var errorJson = jsonDecode(responseString);
          var errorMessage = errorJson['error']?['message'] ?? 'Unknown error';
          print("Error message: $errorMessage");
        } catch (e) {
          print("Could not parse error response");
        }

        return null;
      }
    } catch (e) {
      print("❌ Error uploading to Cloudinary: $e");
      return null;
    }
  }

  /// Upload file directly (for when you already have a File object)
  Future<String?> uploadFile(
      File file, {
        String? folder,
        String? publicId,
      }) async {
    return await _uploadToCloudinary(
      file,
      folder: folder,
      publicId: publicId,
    );
  }

  /// Delete file from Cloudinary (requires signed request - for backend use)
  /// Note: This requires API secret, should be done from backend
  Future<bool> deleteFile(String publicId) async {
    print('⚠️ Delete operation requires backend implementation with API secret');
    return false;
  }
}