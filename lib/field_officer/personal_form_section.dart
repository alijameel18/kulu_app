import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PersonalFormSection extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController dobController;
  final TextEditingController spouseController;
  final TextEditingController addressController;
  final TextEditingController incomeController;
  final TextEditingController emiController;
  final TextEditingController cibilController;

  final String selectedGender;
  final bool obscurePassword;
  final VoidCallback onPasswordVisibilityToggle;
  final ValueChanged<String?> onGenderChanged;

  const PersonalFormSection({
    Key? key,
    required this.nameController,
    required this.phoneController,
    required this.emailController,
    required this.passwordController,
    required this.dobController,
    required this.spouseController,
    required this.addressController,
    required this.incomeController,
    required this.emiController,
    required this.cibilController,
    required this.selectedGender,
    required this.obscurePassword,
    required this.onPasswordVisibilityToggle,
    required this.onGenderChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Personal Information",
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Please fill in the member's basic details",
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 24),

        // Full Name
        _buildTextField(
          controller: nameController,
          label: "Full Name *",
          hint: "Enter full name",
          icon: Icons.person_outline,
        ),

        const SizedBox(height: 16),

        // Phone Number
        _buildTextField(
          controller: phoneController,
          label: "Phone Number *",
          hint: "Enter 10-digit mobile number",
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),

        const SizedBox(height: 16),

        // Email Address
        _buildTextField(
          controller: emailController,
          label: "Email Address *",
          hint: "Enter email address",
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),

        const SizedBox(height: 16),

        // Password
        _buildPasswordField(
          controller: passwordController,
          label: "Password *",
          hint: "Create a password (min 6 characters)",
          obscureText: obscurePassword,
          onToggleVisibility: onPasswordVisibilityToggle,
        ),

        const SizedBox(height: 16),

        // Date of Birth
        _buildTextField(
          controller: dobController,
          label: "Date of Birth *",
          hint: "DD/MM/YYYY",
          icon: Icons.calendar_today_outlined,
          readOnly: true,
          onTap: () {
            _showCustomDatePicker(context, dobController);
          },
        ),

        const SizedBox(height: 16),

        // Gender Selection
        Text(
          "Gender *",
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildGenderOption("Male", selectedGender, onGenderChanged),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGenderOption("Female", selectedGender, onGenderChanged),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildGenderOption("Other", selectedGender, onGenderChanged),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Spouse Name
        _buildTextField(
          controller: spouseController,
          label: "Spouse Name (Optional)",
          hint: "Enter spouse name",
          icon: Icons.people_outline,
        ),

        const SizedBox(height: 24),

        // Financial Details
        Text(
          "Financial Details",
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: incomeController,
                label: "Monthly Income *",
                hint: "Ex: 25000",
                icon: Icons.attach_money,
                keyboardType: TextInputType.number,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTextField(
                controller: emiController,
                label: "Current EMIs",
                hint: "Ex: 5000",
                icon: Icons.money_off,
                keyboardType: TextInputType.number,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        _buildTextField(
          controller: cibilController,
          label: "Manual CIBIL (Optional)",
          hint: "Ex: 750 (Leave empty to fetch later)",
          icon: Icons.analytics_outlined,
          keyboardType: TextInputType.number,
        ),

        const SizedBox(height: 16),

        // Address
        _buildTextField(
          controller: addressController,
          label: "Address *",
          hint: "Enter complete address",
          icon: Icons.location_on_outlined,
          maxLines: 3,
        ),
      ],
    );
  }

  void _showCustomDatePicker(BuildContext context, TextEditingController controller) {
    DateTime initialDate = DateTime(2000, 1, 1);
    if (controller.text.isNotEmpty && controller.text.contains('/')) {
      try {
        List<String> parts = controller.text.split('/');
        initialDate = DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      } catch (e) {
        // Keep default
      }
    }

    final List<int> days = List.generate(31, (index) => index + 1);
    final List<String> months = [
      "Jan", "Feb", "Mar", "Apr", "May", "Jun",
      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ];
    final List<int> years = List.generate(100, (index) => DateTime.now().year - index);

    int selectedDay = initialDate.day;
    int selectedMonth = initialDate.month;
    int selectedYear = initialDate.year;

    FixedExtentScrollController dayController = FixedExtentScrollController(initialItem: selectedDay - 1);
    FixedExtentScrollController monthController = FixedExtentScrollController(initialItem: selectedMonth - 1);
    FixedExtentScrollController yearController = FixedExtentScrollController(initialItem: years.indexOf(selectedYear));

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: 350,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Select Date of Birth",
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          final daysInMonth = DateUtils.getDaysInMonth(selectedYear, selectedMonth);
                          if (selectedDay > daysInMonth) {
                            selectedDay = daysInMonth;
                          }

                          String d = selectedDay.toString().padLeft(2, '0');
                          String m = selectedMonth.toString().padLeft(2, '0');
                          String y = selectedYear.toString();
                          controller.text = "$d/$m/$y";

                          Navigator.pop(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "Confirm",
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D9488).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.symmetric(
                              horizontal: BorderSide(color: const Color(0xFF0D9488).withOpacity(0.5)),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _buildWheel(
                                controller: dayController,
                                items: days,
                                onChanged: (index) {
                                  selectedDay = days[index];
                                },
                              ),
                            ),
                            Expanded(
                              child: _buildWheel(
                                controller: monthController,
                                items: months,
                                onChanged: (index) {
                                  selectedMonth = index + 1;
                                },
                              ),
                            ),
                            Expanded(
                              child: _buildWheel(
                                controller: yearController,
                                items: years,
                                onChanged: (index) {
                                  selectedYear = years[index];
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildWheel({
    required FixedExtentScrollController controller,
    required List<dynamic> items,
    required ValueChanged<int> onChanged,
  }) {
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: 50,
      perspective: 0.005,
      diameterRatio: 1.5,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: items.length,
        builder: (context, index) {
          return Center(
            child: Text(
              items[index].toString(),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF0F172A),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          readOnly: readOnly,
          onTap: onTap,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(
              color: Colors.grey.shade400,
              fontSize: 14,
            ),
            prefixIcon: Icon(icon, color: const Color(0xFF0D9488), size: 20),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF0D9488), width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          style: GoogleFonts.plusJakartaSans(fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(
              color: Colors.grey.shade400,
              fontSize: 14,
            ),
            prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF0D9488), size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: Colors.grey.shade600,
                size: 20,
              ),
              onPressed: onToggleVisibility,
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF0D9488), width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          style: GoogleFonts.plusJakartaSans(fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildGenderOption(String gender, String selectedGender, ValueChanged<String?> onChanged) {
    bool isSelected = selectedGender == gender;
    return GestureDetector(
      onTap: () => onChanged(gender),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF0D9488).withOpacity(0.1) : Colors.white,
          border: Border.all(
            color: isSelected ? const Color(0xFF0D9488) : Colors.grey.shade300,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            gender,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected ? const Color(0xFF0D9488) : Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}