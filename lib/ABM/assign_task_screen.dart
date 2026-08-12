import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AssignTaskScreen extends StatefulWidget {
  const AssignTaskScreen({super.key});

  @override
  State<AssignTaskScreen> createState() => _AssignTaskScreenState();
}

class _AssignTaskScreenState extends State<AssignTaskScreen> {
  // Input Controllers
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  // State Variables
  int _selectedOfficerIndex = -1;
  int _selectedCategoryIndex = -1;
  String _priority = 'Medium';
  DateTime _selectedDate = DateTime.now();

  // Mock Data
  final List<Map<String, dynamic>> _officers = [
    {'name': 'Ravi', 'img': 'https://i.pravatar.cc/150?img=11'},
    {'name': 'Sunita', 'img': 'https://i.pravatar.cc/150?img=5'},
    {'name': 'Amit', 'img': 'https://i.pravatar.cc/150?img=3'},
    {'name': 'Vikram', 'img': 'https://i.pravatar.cc/150?img=12'},
    {'name': 'Priya', 'img': 'https://i.pravatar.cc/150?img=9'},
  ];

  final List<Map<String, dynamic>> _categories = [
    {'label': 'KYC Check', 'icon': Icons.badge_outlined, 'color': Colors.blue},
    {'label': 'Recovery', 'icon': Icons.attach_money, 'color': Colors.green},
    {'label': 'Visit', 'icon': Icons.home_outlined, 'color': Colors.orange},
    {'label': 'Audit', 'icon': Icons.assignment_outlined, 'color': Colors.purple},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("New Assignment",
            style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 18)
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. SELECT OFFICER (Horizontal Scroll Fixed)
            Text("Assign To", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
            const SizedBox(height: 12),

            // 👇 FIXED: Wrapped in SingleChildScrollView to prevent overflow
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_officers.length, (index) {
                  bool isSelected = _selectedOfficerIndex == index;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedOfficerIndex = index),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 20),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: isSelected ? const Color(0xFF0F172A) : Colors.transparent,
                                  width: 2
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 28,
                              backgroundImage: NetworkImage(_officers[index]['img']),
                              child: isSelected
                                  ? Container(
                                decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.4),
                                    shape: BoxShape.circle
                                ),
                                child: const Center(child: Icon(Icons.check, color: Colors.white)),
                              )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                              _officers[index]['name'],
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected ? const Color(0xFF0F172A) : Colors.grey
                              )
                          )
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 24),

            // 2. TASK CATEGORY
            Text("Task Category", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.5,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _categories.length,
              itemBuilder: (ctx, index) {
                bool isSelected = _selectedCategoryIndex == index;
                final cat = _categories[index];
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategoryIndex = index),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? cat['color'].withOpacity(0.1) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: isSelected ? cat['color'] : Colors.grey.shade200,
                          width: 1.5
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(cat['icon'], size: 20, color: isSelected ? cat['color'] : Colors.grey),
                        const SizedBox(width: 8),
                        Text(cat['label'], style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w600,
                            color: isSelected ? cat['color'] : Colors.grey.shade600
                        )),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 30),

            // 3. TASK DETAILS FORM
            Text("Task Details", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
            const SizedBox(height: 12),
            _buildInputField("Task Title", "e.g. Visit Mr. Sharma", Icons.title, _titleController),
            const SizedBox(height: 16),
            _buildInputField("Instructions", "Add specific notes...", Icons.notes, _descriptionController, maxLines: 3),

            const SizedBox(height: 24),

            // 4. PRIORITY (FIXED: Now takes full width to avoid overflow)
            Text("Priority Level", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: ["High", "Medium", "Low"].map((p) {
                  bool isSelected = _priority == p;
                  Color color = p == "High" ? Colors.red : (p == "Medium" ? Colors.orange : Colors.green);
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _priority = p),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? color.withOpacity(0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: isSelected ? Border.all(color: color) : null,
                        ),
                        child: Center(
                          child: Text(
                              p,
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? color : Colors.grey
                              )
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // 5. DUE DATE (Moved to own section)
            Text("Due Date", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () async {
                DateTime? picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime.now(), lastDate: DateTime(2025));
                if(picked != null) setState(() => _selectedDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        "${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}",
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15, color: const Color(0xFF0F172A))
                    ),
                    const Icon(Icons.calendar_today_rounded, size: 20, color: Color(0xFF64748B)),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 100), // Space for FAB
          ],
        ),
      ),

      // 6. BOTTOM BUTTON
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () {
              if(_selectedOfficerIndex == -1 || _titleController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select an officer and enter title"), backgroundColor: Colors.red));
                return;
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Task Assigned Successfully!"), backgroundColor: Colors.green));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              shadowColor: const Color(0xFF0F172A).withOpacity(0.4),
            ),
            child: Text("Confirm Assignment", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField(String label, String hint, IconData icon, TextEditingController controller, {int maxLines = 1}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }
}