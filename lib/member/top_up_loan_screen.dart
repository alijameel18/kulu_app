import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TopUpLoanScreen extends StatefulWidget {
  const TopUpLoanScreen({super.key});

  @override
  State<TopUpLoanScreen> createState() => _TopUpLoanScreenState();
}

class _TopUpLoanScreenState extends State<TopUpLoanScreen> {
  double _amount = 50000;
  int _selectedTenure = 12; // Default tenure in months

  // Configuration
  final List<int> _tenureOptions = [6, 12, 18, 24];
  final double _interestRate = 1.2; // Monthly interest percentage
  final double _processingFeePercent = 2.5;

  @override
  Widget build(BuildContext context) {
    // 🧮 Dynamic Calculations
    double interestAmount = (_amount * _interestRate / 100) * _selectedTenure;
    double totalPayable = _amount + interestAmount;
    double monthlyEmi = totalPayable / _selectedTenure;
    double processingFee = (_amount * _processingFeePercent) / 100;
    double disbursalAmount = _amount - processingFee;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Ultra Light Slate
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: Container(
          margin: const EdgeInsets.only(left: 16),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200)),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Text("Top-up Loan", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [

                  // 1. ELIGIBILITY BADGE
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7).withOpacity(0.5),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified, color: Color(0xFF16A34A), size: 16),
                        const SizedBox(width: 8),
                        Text("Pre-Approved Limit: ₹ 1,00,000", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF14532D), fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // 2. HERO AMOUNT SECTION
                  Text("How much do you need?", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),
                  Text(
                    "₹ ${_amount.toInt()}",
                    style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontSize: 48, fontWeight: FontWeight.w800, letterSpacing: -1),
                  ),

                  const SizedBox(height: 30),

                  // 3. CUSTOM SLIDER
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: const Color(0xFF0F172A),
                      inactiveTrackColor: Colors.grey.shade200,
                      trackHeight: 6.0,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14.0, elevation: 4),
                      thumbColor: Colors.white,
                      overlayColor: const Color(0xFF0F172A).withOpacity(0.1),
                      activeTickMarkColor: Colors.transparent,
                      inactiveTickMarkColor: Colors.transparent,
                    ),
                    child: Slider(
                      value: _amount,
                      min: 10000,
                      max: 100000,
                      divisions: 9,
                      onChanged: (val) => setState(() => _amount = val),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("₹ 10k", style: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400, fontSize: 12, fontWeight: FontWeight.w600)),
                        Text("₹ 1L", style: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400, fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 40),

                  // 4. TENURE SELECTION
                  Align(alignment: Alignment.centerLeft, child: Text("Select Tenure", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)))),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _tenureOptions.map((months) {
                      bool isSelected = _selectedTenure == months;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedTenure = months),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: (MediaQuery.of(context).size.width - 48 - 30) / 4, // Calculate responsive width
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF0F172A) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSelected ? const Color(0xFF0F172A) : Colors.grey.shade200),
                            boxShadow: isSelected
                                ? [BoxShadow(color: const Color(0xFF0F172A).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]
                                : [],
                          ),
                          child: Column(
                            children: [
                              Text("$months", style: GoogleFonts.plusJakartaSans(color: isSelected ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)),
                              Text("Mo", style: GoogleFonts.plusJakartaSans(color: isSelected ? Colors.white70 : Colors.grey, fontSize: 10)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 30),

                  // 5. BREAKDOWN CARD (THE RECEIPT LOOK)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey.shade100),
                      boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 10, offset: const Offset(0, 5))],
                    ),
                    child: Column(
                      children: [
                        _buildSummaryRow("Interest Rate", "${_interestRate.toString()}% / month"),
                        const SizedBox(height: 12),
                        _buildSummaryRow("Processing Fee", "₹ ${processingFee.toInt()}"),
                        const SizedBox(height: 12),
                        const Divider(height: 24, thickness: 1),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Disbursal Amount", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 14)),
                            Text("₹ ${disbursalAmount.toInt()}", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF16A34A), fontWeight: FontWeight.bold, fontSize: 16)),
                          ],
                        )
                      ],
                    ),
                  ),

                  const SizedBox(height: 20), // Spacing for scroll
                ],
              ),
            ),
          ),

          // 6. BOTTOM ACTION BAR (Sticky)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade100)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, -5))],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("Monthly EMI", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text("₹ ${monthlyEmi.toInt()}", style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontSize: 22, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                SizedBox(
                  width: 160,
                  height: 58,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A), // Dark Navy
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Apply Now", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18)
                      ],
                    ),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 14)),
        Text(value, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    );
  }
}