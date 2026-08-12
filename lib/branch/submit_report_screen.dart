import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SubmitReportScreen extends StatefulWidget {
  const SubmitReportScreen({Key? key}) : super(key: key);

  @override
  _SubmitReportScreenState createState() => _SubmitReportScreenState();
}

class _SubmitReportScreenState extends State<SubmitReportScreen> {
  // Form State
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _issuesController = TextEditingController();
  bool _isCashVerified = false;
  bool _isStaffAttendanceVerified = false;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF1E3A8A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Submit Daily Report",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF1E3A8A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. REPORT HEADER (Date & ID)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E3A8A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Report Date", style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text("14 Oct, 2023", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white24)
                    ),
                    child: Text("ID: RPT-8821", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 12)),
                  )
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. SYSTEM GENERATED METRICS (Review Section)
            _buildSectionHeader("System Metrics (Auto-Filled)"),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                children: [
                  _buildMetricRow("Total Collection", "₹ 1,25,000", Icons.download, Colors.green),
                  const Divider(height: 24),
                  _buildMetricRow("Total Disbursed", "₹ 45,000", Icons.upload, Colors.red),
                  const Divider(height: 24),
                  _buildMetricRow("Staff Attendance", "8/9 Present", Icons.groups, Colors.blue),
                  const Divider(height: 24),
                  _buildMetricRow("Vault Closing Bal.", "₹ 5,80,000", Icons.lock, const Color(0xFF1E3A8A)),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 3. QUALITATIVE INPUTS
            _buildSectionHeader("Manager's Notes"),
            _buildTextField(
              controller: _remarksController,
              label: "Key Highlights",
              hint: "e.g. Completed recovery for Sector 4...",
              icon: Icons.assignment_turned_in_outlined,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _issuesController,
              label: "Issues / Blockers",
              hint: "e.g. Server downtime at 2 PM...",
              icon: Icons.warning_amber_rounded,
              isWarning: true,
            ),

            const SizedBox(height: 24),

            // 4. VERIFICATION CHECKLIST (The Digital Signature)
            _buildSectionHeader("Final Verification"),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    value: _isCashVerified,
                    activeColor: const Color(0xFF1E3A8A),
                    title: Text("Physical Cash Verified", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text("I certify vault cash matches system balance.", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                    onChanged: (val) => setState(() => _isCashVerified = val),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    value: _isStaffAttendanceVerified,
                    activeColor: const Color(0xFF1E3A8A),
                    title: Text("Staff Registers Verified", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, fontSize: 14)),
                    onChanged: (val) => setState(() => _isStaffAttendanceVerified = val),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // 5. SUBMIT BUTTON
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: (_isCashVerified && _isStaffAttendanceVerified && !_isLoading) ? _submitReport : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 5,
                  shadowColor: const Color(0xFF1E3A8A).withOpacity(0.4),
                ),
                child: _isLoading
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.send_rounded, color: Colors.white),
                    const SizedBox(width: 12),
                    Text("Submit to District Manager", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF64748B),
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildMetricRow(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 16),
        Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: const Color(0xFF334155))),
        const Spacer(),
        Text(value, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool isWarning = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: TextField(
        controller: controller,
        maxLines: 3,
        minLines: 1,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: isWarning ? Colors.orange : const Color(0xFF64748B)),
          hintText: hint,
          hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400, fontSize: 13),
          prefixIcon: Icon(icon, color: isWarning ? Colors.orange : const Color(0xFF94A3B8)),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
    );
  }

  void _submitReport() async {
    setState(() => _isLoading = true);

    // Simulate Network Call
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    setState(() => _isLoading = false);

    // Success Feedback
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(30),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 30,
              backgroundColor: Color(0xFFDCFCE7),
              child: Icon(Icons.check, color: Color(0xFF166534), size: 30),
            ),
            const SizedBox(height: 20),
            Text("Report Submitted!", style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
            const SizedBox(height: 10),
            Text("Your daily performance report has been sent to the District Manager.", textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context); // Close Sheet
                  Navigator.pop(context); // Back to Dashboard
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E3A8A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text("Done", style: TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }
}