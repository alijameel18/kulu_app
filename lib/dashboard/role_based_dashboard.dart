// // ---------------------------------------------------------------------------
// // 🌍 ROLE BASED DASHBOARD (Dynamic for DM, Branch, FO, Member)
// // ---------------------------------------------------------------------------
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
//
// class RoleBasedDashboard extends StatelessWidget {
//   final String role;
//   const RoleBasedDashboard({super.key, required this.role});
//
//   @override
//   Widget build(BuildContext context) {
//     final config = _getRoleConfig(role);
//
//     return Scaffold(
//       backgroundColor: const Color(0xFFF8FAFC),
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         centerTitle: false,
//         iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
//         title: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(role, style: GoogleFonts.inter(color: config.accentColor, fontSize: 12, fontWeight: FontWeight.bold)),
//             Text("Dashboard", style: GoogleFonts.inter(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 20)),
//           ],
//         ),
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             // Hero Card
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.all(24),
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(colors: [config.accentColor, config.accentColor.withOpacity(0.7)]),
//                 borderRadius: BorderRadius.circular(24),
//                 boxShadow: [BoxShadow(color: config.accentColor.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(config.statTitle, style: GoogleFonts.inter(color: Colors.white70, fontSize: 14)),
//                   const SizedBox(height: 8),
//                   Text(config.statValue, style: GoogleFonts.inter(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 30),
//
//             // Actions
//             Text("Quick Actions", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
//             const SizedBox(height: 15),
//             GridView.builder(
//               shrinkWrap: true,
//               physics: const NeverScrollableScrollPhysics(),
//               gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.5, crossAxisSpacing: 15, mainAxisSpacing: 15),
//               itemCount: config.actions.length,
//               itemBuilder: (ctx, index) {
//                 return Container(
//                   decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 4)]),
//                   child: Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Icon(config.actions[index]['icon'], color: config.accentColor, size: 28),
//                       const SizedBox(height: 8),
//                       Text(config.actions[index]['label'], style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: const Color(0xFF334155))),
//                     ],
//                   ),
//                 );
//               },
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   RoleConfig _getRoleConfig(String role) {
//     switch (role) {
//       case 'District Manager':
//         return RoleConfig(
//             accentColor: Colors.blue,
//             statTitle: "District Collection",
//             statValue: "₹ 24,00,000",
//             actions: [{'label': 'Add Branch', 'icon': Icons.store}, {'label': 'Assign BM', 'icon': Icons.person_add}, {'label': 'Reports', 'icon': Icons.bar_chart}, {'label': 'Issues', 'icon': Icons.warning}]
//         );
//       case 'Branch':
//         return RoleConfig(
//             accentColor: Colors.teal,
//             statTitle: "Branch Cash",
//             statValue: "₹ 4,50,000",
//             actions: [{'label': 'Disburse', 'icon': Icons.money}, {'label': 'Staff', 'icon': Icons.groups}, {'label': 'Vault', 'icon': Icons.lock}, {'label': 'EOD', 'icon': Icons.summarize}]
//         );
//       case 'ABM':
//         return RoleConfig(
//             accentColor: Colors.cyan,
//             statTitle: "Pending Approvals",
//             statValue: "15 Files",
//             actions: [{'label': 'Verify', 'icon': Icons.verified}, {'label': 'Assign FO', 'icon': Icons.directions_walk}, {'label': 'Track', 'icon': Icons.gps_fixed}, {'label': 'Audit', 'icon': Icons.checklist}]
//         );
//       case 'Field Officer':
//         return RoleConfig(
//             accentColor: Colors.green,
//             statTitle: "Today's Target",
//             statValue: "₹ 25,000",
//             actions: [{'label': 'Collect', 'icon': Icons.qr_code}, {'label': 'New Member', 'icon': Icons.person_add}, {'label': 'Route', 'icon': Icons.map}, {'label': 'Sync', 'icon': Icons.sync}]
//         );
//       case 'Member':
//         return RoleConfig(
//             accentColor: const Color(0xFF0F172A),
//             statTitle: "Loan Outstanding",
//             statValue: "₹ 45,0000",
//             actions: [{'label': 'Pay EMI', 'icon': Icons.payment}, {'label': 'History', 'icon': Icons.history}, {'label': 'Apply Loan', 'icon': Icons.request_quote}, {'label': 'Support', 'icon': Icons.headset_mic}]
//         );
//       default:
//         return RoleConfig(accentColor: Colors.grey, statTitle: "Unknown", statValue: "N/A", actions: []);
//     }
//   }
// }
//
// class RoleConfig {
//   final Color accentColor;
//   final String statTitle;
//   final String statValue;
//   final List<Map<String, dynamic>> actions;
//   RoleConfig({required this.accentColor, required this.statTitle, required this.statValue, required this.actions});
// }