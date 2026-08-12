import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math' as math;

class LoanClosedScreen extends StatelessWidget {
  const LoanClosedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text("Loan Closure",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 1. CELEBRATION HEADER
            const Icon(Icons.verified, size: 80, color: Colors.green),
            const SizedBox(height: 16),
            Text("Congratulations, Suresh!", style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
            const SizedBox(height: 8),
            Text("You have successfully repaid your loan.", textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(fontSize: 14, color: Colors.grey)),

            const SizedBox(height: 32),

            // 2. LOAN SUMMARY CARD WITH STAMP
            Stack(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 15, offset: const Offset(0, 5))],
                    border: Border.all(color: Colors.grey.shade100),
                  ),
                  child: Column(
                    children: [
                      Text("Loan Account #LN-8821", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey, letterSpacing: 1)),
                      const SizedBox(height: 8),
                      Text("₹ 54,000", style: GoogleFonts.plusJakartaSans(fontSize: 36, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                      const SizedBox(height: 24),
                      const Divider(height: 1),
                      const SizedBox(height: 24),
                      _buildDetailRow("Start Date", "Jan 15, 2023"),
                      const SizedBox(height: 12),
                      _buildDetailRow("Closed Date", "Oct 24, 2023"),
                      const SizedBox(height: 12),
                      _buildDetailRow("Interest Paid", "₹ 4,000"),
                    ],
                  ),
                ),

                // The "PAID" Watermark Stamp
                Positioned.fill(
                  child: CustomPaint(
                    painter: PaidStampPainter(),
                  ),
                )
              ],
            ),

            const SizedBox(height: 30),

            // 3. DOWNLOAD NOC SECTION
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.description_outlined, color: Color(0xFF0F172A)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("No Objection Certificate", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text("Proof of loan closure", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Downloading NOC PDF..."), backgroundColor: Colors.green));
                      },
                      icon: const Icon(Icons.download_rounded, color: Colors.blue)
                  )
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 4. RETENTION OFFER (Unlock Higher Limit)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF7ED), Color(0xFFFFEDD5)], // Gold/Orange Tint
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_open_rounded, color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Text("Limit Unlocked!", style: GoogleFonts.plusJakartaSans(color: Colors.orange[800], fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text("You are eligible for ₹ 1,00,000", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                  const SizedBox(height: 8),
                  Text("Apply now for a new loan with lower interest rates.", textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.brown)),
                  const SizedBox(height: 24),

                  // 👇 FIXED: Increased Height to 50
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context); // Or navigate to LoanRequest
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Text("Apply Now", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 5),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Back to Home", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontWeight: FontWeight.w600)),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 14, color: Colors.grey)),
        Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF0F172A))),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 🎨 CUSTOM PAINTER: "PAID" STAMP
// ---------------------------------------------------------------------------
class PaidStampPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: "CLOSED",
        style: GoogleFonts.stardosStencil( // Or GoogleFonts.montserrat if Stencil fails
          color: Colors.green.withOpacity(0.1),
          fontSize: 60,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-math.pi / 9);
    canvas.translate(-textPainter.width / 2, -textPainter.height / 2);
    textPainter.paint(canvas, Offset.zero);

    // Draw a border around the text
    final borderPaint = Paint()
      ..color = Colors.green.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(-20, -10, textPainter.width + 40, textPainter.height + 20),
            const Radius.circular(12)
        ),
        borderPaint
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}