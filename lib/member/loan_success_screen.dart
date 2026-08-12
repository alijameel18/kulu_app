import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Ensure this file exists
// import 'emi_schedule_screen.dart';

class LoanSuccessScreen extends StatelessWidget {
  const LoanSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // 1. BACKGROUND DECORATION
          Positioned(
            top: -50, right: -50,
            child: CircleAvatar(radius: 100, backgroundColor: Colors.green.shade50),
          ),
          Positioned(
            top: 100, left: -20,
            child: CircleAvatar(radius: 40, backgroundColor: Colors.green.shade50),
          ),

          // 2. MAIN CONTENT
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 40), // Space for top button

                  // Success Icon
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7), // Light Green
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Colors.green.withOpacity(0.2), blurRadius: 20, spreadRadius: 5)
                        ]
                    ),
                    child: const Icon(Icons.check_rounded, size: 60, color: Color(0xFF16A34A)),
                  ),

                  const SizedBox(height: 30),

                  Text("Loan Disbursed!", style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                  const SizedBox(height: 8),
                  Text("The amount has been credited to your account.", textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 16)),

                  const SizedBox(height: 40),

                  // 3. AMOUNT CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0F172A), Color(0xFF334155)], // Dark Navy
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 10))],
                    ),
                    child: Column(
                      children: [
                        Text("Total Amount Received", style: GoogleFonts.plusJakartaSans(color: Colors.white60, fontSize: 12, letterSpacing: 1)),
                        const SizedBox(height: 10),
                        Text("₹ 48,500", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(20)),
                          child: Text("Transaction Successful", style: GoogleFonts.plusJakartaSans(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.w600)),
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // 4. TRANSACTION DETAILS
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200)
                    ),
                    child: Column(
                      children: [
                        _buildDetailRow("Bank Account", "HDFC - **** 8821"),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
                        _buildDetailRow("Transaction ID", "TXN-99821002"),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
                        _buildDetailRow("Date & Time", "Oct 24, 2023 • 10:45 AM"),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // 5. BUTTONS
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        // Navigate to EMI Schedule
                        // Navigator.push(context, MaterialPageRoute(builder: (_) => const EmiScheduleScreen()));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF0F172A),
                        side: const BorderSide(color: Color(0xFF0F172A), width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: Text("View EMI Schedule", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text("Back to Home", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontWeight: FontWeight.w600)),
                  )
                ],
              ),
            ),
          ),

          // 3. BACK BUTTON (Top Right)
          Positioned(
            top: 50,
            right: 20,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]
                ),
                child: const Icon(Icons.close, color: Colors.black, size: 24),
              ),
            ),
          )
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 HELPER WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 13)),
        Text(value, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}