import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UpdateRepaymentScreen extends StatefulWidget {
  const UpdateRepaymentScreen({super.key});

  @override
  State<UpdateRepaymentScreen> createState() => _UpdateRepaymentScreenState();
}

class _UpdateRepaymentScreenState extends State<UpdateRepaymentScreen> {
  // --- MOCK DATA ---
  final List<Map<String, dynamic>> _repayments = [
    {'name': 'Suresh Raina', 'id': 'LN-8821', 'amount': '₹ 4,500', 'status': 'Pending', 'due_date': 'Today'},
    {'name': 'Anita Desai', 'id': 'LN-9921', 'amount': '₹ 2,200', 'status': 'Paid', 'due_date': 'Today'},
    {'name': 'Mohan Lal', 'id': 'LN-1102', 'amount': '₹ 5,000', 'status': 'Overdue', 'due_date': 'Yesterday'},
    {'name': 'Priya K', 'id': 'LN-3341', 'amount': '₹ 3,500', 'status': 'Partial', 'due_date': 'Today'},
    {'name': 'Vikram Singh', 'id': 'LN-7722', 'amount': '₹ 6,000', 'status': 'Pending', 'due_date': 'Tomorrow'},
  ];

  String _selectedFilter = 'All'; // All, Pending, Paid, Overdue

  @override
  Widget build(BuildContext context) {
    // Filter Logic
    List<Map<String, dynamic>> filteredList = _selectedFilter == 'All'
        ? _repayments
        : _repayments.where((item) => item['status'] == _selectedFilter).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("Repayment Status",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)
        ),
        actions: [
          IconButton(onPressed: (){}, icon: const Icon(Icons.search, color: Colors.black54)),
        ],
      ),
      body: Column(
        children: [
          // 1. FILTER TABS
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _buildFilterChip("All"),
                const SizedBox(width: 10),
                _buildFilterChip("Pending"),
                const SizedBox(width: 10),
                _buildFilterChip("Paid"),
                const SizedBox(width: 10),
                _buildFilterChip("Overdue"),
              ],
            ),
          ),

          // 2. LIST VIEW
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: filteredList.length,
              itemBuilder: (context, index) {
                return _buildRepaymentCard(filteredList[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 🧩 WIDGETS
  // ---------------------------------------------------------------------------

  Widget _buildFilterChip(String label) {
    bool isSelected = _selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.transparent : Colors.grey.shade300),
          boxShadow: isSelected ? [BoxShadow(color: const Color(0xFF0F172A).withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))] : [],
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
                color: isSelected ? Colors.white : const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
                fontSize: 12
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRepaymentCard(Map<String, dynamic> data) {
    Color statusColor;
    IconData statusIcon;

    switch (data['status']) {
      case 'Paid':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'Overdue':
        statusColor = Colors.red;
        statusIcon = Icons.warning_rounded;
        break;
      case 'Partial':
        statusColor = Colors.blue;
        statusIcon = Icons.pie_chart;
        break;
      default: // Pending
        statusColor = Colors.orange;
        statusIcon = Icons.access_time_filled;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Left Color Strip
              Container(width: 6, color: statusColor),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(data['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                            child: Row(
                              children: [
                                Icon(statusIcon, size: 12, color: statusColor),
                                const SizedBox(width: 4),
                                Text(data['status'], style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)),
                              ],
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text("ID: ${data['id']} • Due: ${data['due_date']}", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),

                      const SizedBox(height: 12),
                      const Divider(height: 1, color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 12),

                      // Bottom Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Amount Due", style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.grey)),
                              Text(data['amount'], style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: const Color(0xFF0F172A))),
                            ],
                          ),

                          // Update Button
                          ElevatedButton(
                            onPressed: () {
                              _showUpdateSheet(context, data);
                            },
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF0F172A),
                                elevation: 0,
                                side: const BorderSide(color: Color(0xFFE2E8F0)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0)
                            ),
                            child: const Text("Update"),
                          )
                        ],
                      )
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 📝 BOTTOM SHEET: UPDATE STATUS
  // ---------------------------------------------------------------------------
  void _showUpdateSheet(BuildContext context, Map<String, dynamic> data) {
    String currentStatus = data['status'];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Update Status for ${data['name']}", style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                  const SizedBox(height: 20),

                  // Status Options
                  Wrap(
                    spacing: 10,
                    children: [
                      _buildStatusChoice("Paid", Colors.green, currentStatus, (val) => setSheetState(() => currentStatus = val)),
                      _buildStatusChoice("Partial", Colors.blue, currentStatus, (val) => setSheetState(() => currentStatus = val)),
                      _buildStatusChoice("Pending", Colors.orange, currentStatus, (val) => setSheetState(() => currentStatus = val)),
                      _buildStatusChoice("Overdue", Colors.red, currentStatus, (val) => setSheetState(() => currentStatus = val)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Remarks
                  TextField(
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: "Add remarks (optional)",
                      hintStyle: GoogleFonts.plusJakartaSans(fontSize: 14, color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          data['status'] = currentStatus;
                        });
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Status updated to $currentStatus"), backgroundColor: Colors.green));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text("Save Changes", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  )
                ],
              ),
            );
          }
      ),
    );
  }

  Widget _buildStatusChoice(String label, Color color, String currentSelection, Function(String) onSelect) {
    bool isSelected = label == currentSelection;
    return GestureDetector(
      onTap: () => onSelect(label),
      child: Chip(
        label: Text(label),
        labelStyle: GoogleFonts.plusJakartaSans(
            color: isSelected ? Colors.white : color,
            fontWeight: FontWeight.bold,
            fontSize: 12
        ),
        backgroundColor: isSelected ? color : color.withOpacity(0.1),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
    );
  }
}