import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ---------------------------------------------------------------------------
// 1. MEMBER LIST SCREEN (Vault Style)
// ---------------------------------------------------------------------------
class MemberDocumentRepositoryScreen extends StatelessWidget {
  const MemberDocumentRepositoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Document Vault",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 8, offset: const Offset(0, 4))],
            ),
            child: const TextField(
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: "Search member ID...",
                icon: Icon(Icons.search, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(height: 24),

          Text("Recent Members", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
          const SizedBox(height: 12),

          // Member List
          _buildMemberVaultCard(context, "Suresh Raina", "LN-8821", 4, 4), // 100%
          _buildMemberVaultCard(context, "Anita Desai", "LN-9921", 3, 4),  // 75%
          _buildMemberVaultCard(context, "Mohan Lal", "LN-1102", 1, 4),    // 25%
        ],
      ),
    );
  }

  Widget _buildMemberVaultCard(BuildContext context, String name, String id, int completed, int total) {
    double progress = completed / total;
    Color progressColor = progress == 1.0 ? Colors.green : (progress > 0.5 ? Colors.blue : Colors.orange);

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => ViewDocumentsScreen(memberName: name)));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 5))],
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 50, width: 50,
                  child: CircularProgressIndicator(
                    value: progress,
                    backgroundColor: const Color(0xFFF1F5F9),
                    color: progressColor,
                    strokeWidth: 4,
                  ),
                ),
                Text("${(progress * 100).toInt()}%", style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: progressColor)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))),
                  Text("Loan ID: $id", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.folder_open, color: Color(0xFF0F172A), size: 20),
            )
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. DOCUMENT GALLERY SCREEN (Grid Layout)
// ---------------------------------------------------------------------------
class ViewDocumentsScreen extends StatelessWidget {
  final String memberName;
  const ViewDocumentsScreen({super.key, required this.memberName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: Text(memberName, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(onPressed: (){}, icon: const Icon(Icons.download_rounded, color: Colors.blue)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("KYC Documents", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
            const SizedBox(height: 20),

            // Grid Layout
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 0.8,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: [
                _buildGridDoc("Aadhaar Front", "Verified", "https://images.unsplash.com/photo-1563225536-e63327150993?q=80&w=2000&auto=format&fit=crop"),
                _buildGridDoc("Aadhaar Back", "Verified", "https://images.unsplash.com/photo-1563225536-e63327150993?q=80&w=2000&auto=format&fit=crop"),
                _buildGridDoc("PAN Card", "Pending", "https://images.unsplash.com/photo-1563225536-e63327150993?q=80&w=2000&auto=format&fit=crop"),
                _buildGridDoc("Member Photo", "Live", "https://images.unsplash.com/photo-1633332755192-727a05c4013d?q=80&w=2080&auto=format&fit=crop"),
              ],
            ),

            const SizedBox(height: 30),

            // Meta Data Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security, color: Colors.white, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Secure Storage", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        Text("Documents are encrypted.", style: GoogleFonts.plusJakartaSans(color: Colors.white60, fontSize: 11)),
                      ],
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildGridDoc(String title, String status, String imageUrl) {
    bool isVerified = status == "Verified";
    Color statusColor = isVerified ? Colors.green : (status == "Pending" ? Colors.orange : Colors.blue);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 5, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Preview
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Details Footer
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF334155))),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(isVerified ? Icons.check_circle : Icons.access_time_filled, size: 12, color: statusColor),
                    const SizedBox(width: 4),
                    Text(status, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w600, color: statusColor)),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}