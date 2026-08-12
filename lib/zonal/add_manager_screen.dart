// import 'package:flutter/material.dart';
//
// // --- Theme Colors matching your Dashboard ---
// class AppTheme {
//   static const Color primaryDark = Color(0xFF1A1F3D); // Dark Indigo
//   static const Color primaryLight = Color(0xFF4C51C6); // Bright Purple/Blue
//   static const Color background = Color(0xFFF8F9FD); // Very light grey
//   static const Color cardWhite = Colors.white;
//   static const Color textDark = Color(0xFF2D3142);
//   static const Color textGrey = Color(0xFF9E9E9E);
//   static const Color success = Color(0xFF00C853);
// }
//
// class AddManagerScreen extends StatefulWidget {
//   const AddManagerScreen({Key? key}) : super(key: key);
//
//   @override
//   _AddManagerScreenState createState() => _AddManagerScreenState();
// }
//
// class _AddManagerScreenState extends State<AddManagerScreen> {
//   final _formKey = GlobalKey<FormState>();
//
//   // Form Controllers
//   final _nameController = TextEditingController();
//   final _emailController = TextEditingController();
//   final _phoneController = TextEditingController();
//   final _passwordController = TextEditingController();
//
//   // State Logic
//   String? _selectedRole;
//   String? _selectedAssignment;
//   bool _obscurePassword = true;
//
//   // Mock Data (Replace with Firebase Stream/Future)
//   final List<String> _roles = ['Zonal Manager', 'District Manager', 'Branch Manager'];
//
//   // Logic: If Role is ZM, show Zones. If DM, show Districts.
//   final Map<String, List<String>> _assignmentOptions = {
//     'Zonal Manager': ['North Zone', 'South Zone', 'East Zone'],
//     'District Manager': ['Jaipur', 'Udaipur', 'Kota', 'Ajmer'],
//     'Branch Manager': ['Downtown Branch', 'Rural Branch A', 'Market Branch'],
//   };
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppTheme.background,
//       appBar: AppBar(
//         backgroundColor: Colors.transparent,
//         elevation: 0,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textDark),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: const Text(
//           "Add District Manager",
//           style: TextStyle(color: AppTheme.textDark, fontWeight: FontWeight.bold),
//         ),
//         centerTitle: true,
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
//         child: Form(
//           key: _formKey,
//           child: Column(
//             children: [
//               _buildProfileUploader(),
//               const SizedBox(height: 30),
//
//               // --- Section 1: Role Selection ---
//               _buildSectionHeader("Role & Assignment"),
//               _buildDropdown(
//                 label: "Select Role",
//                 icon: Icons.admin_panel_settings_outlined,
//                 value: _selectedRole,
//                 items: _roles,
//                 onChanged: (val) {
//                   setState(() {
//                     _selectedRole = val;
//                     _selectedAssignment = null; // Reset assignment on role change
//                   });
//                 },
//               ),
//               const SizedBox(height: 15),
//
//               // Animated visibility for Assignment Dropdown
//               AnimatedSwitcher(
//                 duration: const Duration(milliseconds: 300),
//                 child: _selectedRole != null
//                     ? _buildDropdown(
//                   key: ValueKey(_selectedRole), // vital for animation
//                   label: _getAssignmentLabel(_selectedRole!),
//                   icon: Icons.map_outlined,
//                   value: _selectedAssignment,
//                   items: _assignmentOptions[_selectedRole] ?? [],
//                   onChanged: (val) => setState(() => _selectedAssignment = val),
//                 )
//                     : const SizedBox.shrink(),
//               ),
//
//               const SizedBox(height: 25),
//
//               // --- Section 2: Personal Details ---
//               _buildSectionHeader("Personal Information"),
//               _buildTextField(
//                 controller: _nameController,
//                 label: "Full Name",
//                 icon: Icons.person_outline,
//               ),
//               const SizedBox(height: 15),
//               _buildTextField(
//                 controller: _emailController,
//                 label: "Email Address",
//                 icon: Icons.email_outlined,
//                 inputType: TextInputType.emailAddress,
//               ),
//               const SizedBox(height: 15),
//               _buildTextField(
//                 controller: _phoneController,
//                 label: "Phone Number",
//                 icon: Icons.phone_outlined,
//                 inputType: TextInputType.phone,
//               ),
//
//               const SizedBox(height: 25),
//
//               // --- Section 3: Security ---
//               _buildSectionHeader("Security"),
//               _buildTextField(
//                 controller: _passwordController,
//                 label: "Set Password",
//                 icon: Icons.lock_outline,
//                 isPassword: true,
//                 suffixIcon: IconButton(
//                   icon: Icon(
//                     _obscurePassword ? Icons.visibility_off : Icons.visibility,
//                     color: AppTheme.textGrey,
//                   ),
//                   onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
//                 ),
//               ),
//
//               const SizedBox(height: 40),
//
//               // --- Action Button ---
//               SizedBox(
//                 width: double.infinity,
//                 height: 56,
//                 child: ElevatedButton(
//                   onPressed: _handleSubmit,
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: AppTheme.primaryDark,
//                     elevation: 8,
//                     shadowColor: AppTheme.primaryDark.withOpacity(0.5),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(16),
//                     ),
//                   ),
//                   child: const Text(
//                     "Create Account",
//                     style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                       color: Colors.white,
//                       letterSpacing: 0.5,
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 30),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // --- Helper Methods ---
//
//   String _getAssignmentLabel(String role) {
//     if (role.contains('Zone')) return "Assign Zone";
//     if (role.contains('District')) return "Assign District";
//     if (role.contains('Branch')) return "Assign Branch";
//     return "Assign Area";
//   }
//
//   Widget _buildSectionHeader(String title) {
//     return Align(
//       alignment: Alignment.centerLeft,
//       child: Padding(
//         padding: const EdgeInsets.only(bottom: 12.0, left: 4),
//         child: Text(
//           title,
//           style: const TextStyle(
//             fontSize: 14,
//             fontWeight: FontWeight.w700,
//             color: AppTheme.textGrey,
//             letterSpacing: 0.5,
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildProfileUploader() {
//     return Center(
//       child: Stack(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(4),
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               border: Border.all(color: AppTheme.primaryLight.withOpacity(0.2), width: 2),
//             ),
//             child: const CircleAvatar(
//               radius: 45,
//               backgroundColor: Colors.white,
//               backgroundImage: NetworkImage("https://i.pravatar.cc/150?img=12"), // Placeholder
//             ),
//           ),
//           Positioned(
//             bottom: 0,
//             right: 0,
//             child: Container(
//               height: 32,
//               width: 32,
//               decoration: BoxDecoration(
//                 color: AppTheme.primaryDark,
//                 shape: BoxShape.circle,
//                 border: Border.all(color: Colors.white, width: 2),
//               ),
//               child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
//             ),
//           )
//         ],
//       ),
//     );
//   }
//
//   Widget _buildTextField({
//     required TextEditingController controller,
//     required String label,
//     required IconData icon,
//     TextInputType inputType = TextInputType.text,
//     bool isPassword = false,
//     Widget? suffixIcon,
//   }) {
//     return Container(
//       decoration: BoxDecoration(
//         color: AppTheme.cardWhite,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.03),
//             blurRadius: 10,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: TextFormField(
//         controller: controller,
//         obscureText: isPassword && _obscurePassword,
//         keyboardType: inputType,
//         style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textDark),
//         decoration: InputDecoration(
//           prefixIcon: Icon(icon, color: AppTheme.primaryLight),
//           suffixIcon: suffixIcon,
//           labelText: label,
//           labelStyle: const TextStyle(color: AppTheme.textGrey, fontWeight: FontWeight.normal),
//           border: InputBorder.none,
//           contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
//         ),
//         validator: (value) => value!.isEmpty ? "Required" : null,
//       ),
//     );
//   }
//
//   Widget _buildDropdown({
//     required String label,
//     required IconData icon,
//     required String? value,
//     required List<String> items,
//     required Function(String?) onChanged,
//     Key? key,
//   }) {
//     return Container(
//       key: key,
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
//       decoration: BoxDecoration(
//         color: AppTheme.cardWhite,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.03),
//             blurRadius: 10,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: DropdownButtonHideUnderline(
//         child: DropdownButtonFormField<String>(
//           value: value,
//           icon: const Icon(Icons.keyboard_arrow_down, color: AppTheme.primaryLight),
//           decoration: InputDecoration(
//             prefixIcon: Icon(icon, color: AppTheme.primaryLight),
//             labelText: label,
//             labelStyle: const TextStyle(color: AppTheme.textGrey),
//             border: InputBorder.none,
//           ),
//           items: items.map((String item) {
//             return DropdownMenuItem<String>(
//               value: item,
//               child: Text(
//                 item,
//                 style: const TextStyle(
//                     color: AppTheme.textDark,
//                     fontWeight: FontWeight.w600
//                 ),
//               ),
//             );
//           }).toList(),
//           onChanged: onChanged,
//         ),
//       ),
//     );
//   }
//
//   void _handleSubmit() {
//     if (_formKey.currentState!.validate()) {
//       if (_selectedRole == null || _selectedAssignment == null) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text("Please select a Role and Assignment")),
//         );
//         return;
//       }
//
//       // FIREBASE INTEGRATION LOGIC HERE
//       print("Creating $_selectedRole for $_selectedAssignment");
//     }
//   }
// }