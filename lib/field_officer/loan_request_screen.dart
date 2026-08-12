import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'dart:math';

// --- THEME PALETTE ---
const Color kNavy = Color(0xFF0F172A);
const Color kNavyLight = Color(0xFF334155);
const Color kGreen = Color(0xFF10B981);
const Color kBG = Color(0xFFF1F5F9);
const Color kSurface = Colors.white;
const Color kBlueLight = Color(0xFFE0F2FE);
const Color kOrangeAccent = Color(0xFFF59E0B);

class LoanRequestScreen extends StatefulWidget {
  const LoanRequestScreen({super.key});

  @override
  State<LoanRequestScreen> createState() => _LoanRequestScreenState();
}

class _LoanRequestScreenState extends State<LoanRequestScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? _selectedGroupId;
  Set<String> _selectedMembers = {};

  // Controllers
  final TextEditingController _totalAmountController = TextEditingController(text: "100000");
  final TextEditingController _installmentController = TextEditingController();

  // Calculations
  double _perMemberAmount = 0.0;
  double _totalInterestPerMember = 0.0;
  double _totalRepaymentPerMember = 0.0;

  // Defaults
  int _selectedTenure = 18;
  String _repaymentFrequency = "Monthly";
  String? _loanPurpose = "Home Renovation";
  bool _isManualInstallment = false;

  final double _interestRate = 12.5;
  final List<int> _tenureOptions = [12, 18, 24, 36];
  final List<String> _purposes = [
    "Agriculture",
    "Business Expansion",
    "Education",
    "Home Renovation",
    "Emergency"
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _recalculateValues();
    });
  }

  @override
  void dispose() {
    _totalAmountController.dispose();
    _installmentController.dispose();
    super.dispose();
  }

  // --- LOGIC (UNCHANGED) ---
  void _recalculateValues() {
    if (!mounted) return;

    double totalAmount = double.tryParse(_totalAmountController.text) ?? 0;
    int memberCount = _selectedMembers.isEmpty ? 5 : _selectedMembers.length;

    setState(() {
      _perMemberAmount = _selectedMembers.isEmpty ? totalAmount : (totalAmount / memberCount);

      if (!_isManualInstallment) {
        double principal = _perMemberAmount;
        double rate;
        int periods;

        if (_repaymentFrequency == "Weekly") {
          rate = _interestRate / 52 / 100;
          periods = _selectedTenure * 4;
        } else {
          rate = _interestRate / 12 / 100;
          periods = _selectedTenure;
        }

        double installment = 0.0;
        if (principal > 0) {
          installment = (principal * rate * pow(1 + rate, periods)) / (pow(1 + rate, periods) - 1);
        }

        _installmentController.text = installment.toStringAsFixed(2);
        _totalRepaymentPerMember = installment * periods;
        _totalInterestPerMember = _totalRepaymentPerMember - principal;
      } else {
        double installment = double.tryParse(_installmentController.text) ?? 0;
        int periods = _repaymentFrequency == "Weekly" ? _selectedTenure * 4 : _selectedTenure;
        _totalRepaymentPerMember = installment * periods;
        _totalInterestPerMember = _totalRepaymentPerMember - _perMemberAmount;
      }
    });
  }

  // --- UI BUILD ---
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(), // Dismiss keyboard
      child: Scaffold(
        backgroundColor: kBG,
        appBar: AppBar(
          title: Text(
            "New Loan Application",
            style: GoogleFonts.plusJakartaSans(
              color: kNavy,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          backgroundColor: kSurface,
          elevation: 0,
          leading: const BackButton(color: kNavy),
          centerTitle: true,
        ),
        body: _selectedGroupId == null
            ? _buildEmptyState()
            : Column(
          children: [
            _buildGroupSelector(), // Stays at top
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle("Loan Details"),
                    _buildLoanConfigCard(),
                    const SizedBox(height: 24),
                    _buildSectionTitle("Select Members"),
                    _buildMembersList(),
                  ],
                ),
              ),
            ),
            if (_selectedMembers.isNotEmpty) _buildBottomActionPanel(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      children: [
        _buildGroupSelector(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.groups_3_outlined, size: 64, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                Text(
                  "Select a group to begin",
                  style: GoogleFonts.plusJakartaSans(
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.w600
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildGroupSelector() {
    String? uid = _auth.currentUser?.uid;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: kSurface,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('groups').where('status', isEqualTo: 'Active').where('createdBy', isEqualTo: uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const SizedBox(height: 50, child: Center(child: LinearProgressIndicator(color: kNavy)));
          var groups = snapshot.data!.docs;

          if (_selectedGroupId != null && !groups.any((doc) => doc.id == _selectedGroupId)) {
            _selectedGroupId = null;
            _selectedMembers.clear();
          }

          return DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: "JLG Group",
              labelStyle: GoogleFonts.plusJakartaSans(color: Colors.grey),
              prefixIcon: const Icon(Icons.people_alt_outlined, color: kNavy),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kNavy, width: 2)),
              filled: true,
              fillColor: kBG,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            value: _selectedGroupId,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: kNavy),
            items: groups.map((doc) => DropdownMenuItem(value: doc.id, child: Text(doc['groupName'] ?? "Unknown", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: kNavy)))).toList(),
            onChanged: (val) {
              setState(() {
                _selectedGroupId = val;
                _selectedMembers.clear();
                _recalculateValues();
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildLoanConfigCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Total Amount Input - Big & Bold
          Center(
            child: Column(
              children: [
                Text("Total Group Amount", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey.shade500, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                IntrinsicWidth(
                  child: TextField(
                    controller: _totalAmountController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: GoogleFonts.plusJakartaSans(fontSize: 32, fontWeight: FontWeight.bold, color: kNavy),
                    decoration: const InputDecoration(
                      prefixText: "₹ ",
                      prefixStyle: TextStyle(color: kNavy, fontSize: 32, fontWeight: FontWeight.bold),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (value) => _recalculateValues(),
                  ),
                ),
                Container(
                  height: 4, width: 100,
                  decoration: BoxDecoration(color: kNavy.withOpacity(0.1), borderRadius: BorderRadius.circular(2)),
                )
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Tenure & Frequency Row
          Row(
            children: [
              Expanded(
                child: _buildDropdownInput(
                  label: "Tenure",
                  value: _selectedTenure,
                  items: _tenureOptions.map((m) => DropdownMenuItem(value: m, child: Text("$m Months"))).toList(),
                  onChanged: (val) { setState(() => _selectedTenure = val!); _recalculateValues(); },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildDropdownInput(
                  label: "Frequency",
                  value: _repaymentFrequency,
                  items: ["Weekly", "Monthly"].map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                  onChanged: (val) { setState(() => _repaymentFrequency = val!); _recalculateValues(); },
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          _buildDropdownInput(
            label: "Loan Purpose",
            value: _loanPurpose,
            items: _purposes.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (val) => setState(() => _loanPurpose = val),
          ),

          const SizedBox(height: 24),

          // Detailed Breakdown Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kBG,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Per Member", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: kNavy, borderRadius: BorderRadius.circular(4)),
                      child: Text("EMI", style: GoogleFonts.plusJakartaSans(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
                const SizedBox(height: 12),

                // EMI Input
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Principal", style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
                          Text("₹${_perMemberAmount.toStringAsFixed(0)}", style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: kNavy)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text("Installment", style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text("₹", style: GoogleFonts.plusJakartaSans(fontSize: 18, color: kNavy, fontWeight: FontWeight.bold)),
                              SizedBox(
                                width: 80,
                                child: TextField(
                                  controller: _installmentController,
                                  enabled: _isManualInstallment,
                                  textAlign: TextAlign.right,
                                  style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: kNavy),
                                  decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                                  onChanged: (_) => _recalculateValues(),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.0),
                  child: Divider(),
                ),

                // Interest Summary
                Row(
                  children: [
                    const Icon(Icons.pie_chart_outline, size: 16, color: kOrangeAccent),
                    const SizedBox(width: 8),
                    Text("Total Interest", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey.shade700)),
                    const Spacer(),
                    Text("+ ₹${_totalInterestPerMember.toStringAsFixed(0)}", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: kOrangeAccent)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, size: 16, color: kGreen),
                    const SizedBox(width: 8),
                    Text("Total Payable", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey.shade700)),
                    const Spacer(),
                    Text("= ₹${_totalRepaymentPerMember.toStringAsFixed(0)}", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: kGreen)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownInput({required String label, required dynamic value, required List<DropdownMenuItem<dynamic>> items, required Function(dynamic) onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        DropdownButtonFormField(
          value: value,
          items: items,
          onChanged: onChanged,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            filled: true,
            fillColor: kBG,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: kNavy),
          icon: const Icon(Icons.keyboard_arrow_down, size: 20),
          isExpanded: true,
        ),
      ],
    );
  }

  Widget _buildMembersList() {
    return StreamBuilder<DocumentSnapshot>(
      stream: _db.collection('groups').doc(_selectedGroupId).snapshots(),
      builder: (context, groupSnapshot) {
        if (!groupSnapshot.hasData) return const SizedBox.shrink();

        var groupData = groupSnapshot.data!.data() as Map<String, dynamic>;
        int currentBatch = groupData['currentBatchNumber'] ?? 1;

        return StreamBuilder<QuerySnapshot>(
          stream: _db.collection('members').where('groupId', isEqualTo: _selectedGroupId).snapshots(),
          builder: (context, memberSnapshot) {
            if (!memberSnapshot.hasData) return const Center(child: CircularProgressIndicator());

            var members = memberSnapshot.data!.docs;
            members.sort((a, b) => (a['batchNumber'] ?? 999).compareTo(b['batchNumber'] ?? 999));

            var eligibleMembers = members.where((doc) {
              var data = doc.data() as Map<String, dynamic>;
              return (data['batchNumber'] ?? 999) <= currentBatch && data['loanStatus'] != 'Applied';
            }).toList();

            if (eligibleMembers.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text("No eligible members found.")),
              );
            }

            return Column(
              children: [
                // Select All Row
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedMembers.length == eligibleMembers.length
                          ? _selectedMembers.clear()
                          : _selectedMembers = eligibleMembers.map((e) => e.id).toSet();
                      _recalculateValues();
                    });
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _selectedMembers.length == eligibleMembers.length ? "Deselect All" : "Select All",
                        style: GoogleFonts.plusJakartaSans(color: kNavy, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Checkbox(
                        value: _selectedMembers.length == eligibleMembers.length,
                        onChanged: (val) {
                          setState(() {
                            if (val == true) {
                              _selectedMembers = eligibleMembers.map((e) => e.id).toSet();
                            } else {
                              _selectedMembers.clear();
                            }
                            _recalculateValues();
                          });
                        },
                        activeColor: kNavy,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                    ],
                  ),
                ),

                // List Items
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: eligibleMembers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, idx) {
                    var doc = eligibleMembers[idx];
                    var data = doc.data() as Map<String, dynamic>;
                    return _buildMemberCard(doc.id, data, _selectedMembers.contains(doc.id));
                  },
                ),
                const SizedBox(height: 80),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildMemberCard(String id, Map<String, dynamic> data, bool isSelected) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected ? kBlueLight.withOpacity(0.3) : kSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isSelected ? kNavy : Colors.transparent, width: 1.5),
        boxShadow: isSelected
            ? []
            : [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() {
              isSelected ? _selectedMembers.remove(id) : _selectedMembers.add(id);
              _recalculateValues();
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  height: 40, width: 40,
                  decoration: BoxDecoration(
                    color: isSelected ? kNavy : Colors.grey.shade200,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      data['fullName']?[0] ?? "?",
                      style: GoogleFonts.plusJakartaSans(
                          color: isSelected ? Colors.white : Colors.grey.shade600,
                          fontWeight: FontWeight.bold
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['fullName'] ?? "Unknown", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: kNavy)),
                      Text("Batch #${data['batchNumber'] ?? 1}", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
                if (isSelected) const Icon(Icons.check_circle, color: kNavy),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActionPanel() {
    double totalRequested = double.tryParse(_totalAmountController.text) ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: kSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          )
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 30), // Slightly reduced padding to fit 4 items
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Summary Row with INTEREST Added
            Row(
              children: [
                // 1. Members Count
                Expanded(
                  child: _buildBottomStatItem(
                    label: "Members",
                    value: "${_selectedMembers.length}",
                    color: kNavy,
                  ),
                ),
                _buildVerticalDivider(),

                // 2. Total Amount
                Expanded(
                  flex: 2, // More space for large numbers
                  child: _buildBottomStatItem(
                    label: "Total Amt",
                    value: "₹${totalRequested.toInt()}",
                    color: kNavy,
                  ),
                ),
                _buildVerticalDivider(),

                // 3. Per Member (Principal)
                Expanded(
                  flex: 2,
                  child: _buildBottomStatItem(
                    label: "Each (Prn)",
                    value: "₹${_perMemberAmount.toInt()}",
                    color: kGreen,
                  ),
                ),
                _buildVerticalDivider(),

                // 4. Interest (NEW SECTION)
                Expanded(
                  flex: 2,
                  child: _buildBottomStatItem(
                    label: "Interest",
                    value: "₹${_totalInterestPerMember.toInt()}",
                    color: kOrangeAccent, // Orange to indicate cost/interest
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _submitBulkLoanApplications,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kNavy,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Submit Applications",
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.arrow_forward_rounded,
                        color: Colors.white, size: 20),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildBottomStatItem({required String label, required String value, required Color color}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            color: Colors.grey.shade500,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 24,
      width: 1,
      color: Colors.grey.shade300,
      margin: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  // --- SUBMISSION LOGIC (UNCHANGED) ---
  Future<void> _submitBulkLoanApplications() async {
    // 1. Validation
    if (_loanPurpose == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Please select a loan purpose"),
          backgroundColor: Colors.red));
      return;
    }
    if (_perMemberAmount < 1000) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Per member amount is too low"),
          backgroundColor: Colors.red));
      return;
    }

    // 2. MODIFIED DIALOG UI
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(20),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kNavy.withOpacity(0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.assignment_turned_in_rounded, size: 32, color: kNavy),
              ),
              const SizedBox(height: 16),

              // Title
              Text(
                "Confirm Submission",
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: kNavy,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "You are creating ${_selectedMembers.length} loan applications.",
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 24),

              // Receipt / Summary Container
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC), // Very light grey
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    _buildDialogRow("Principal", "₹${_perMemberAmount.toInt()}"),
                    const SizedBox(height: 8),
                    _buildDialogRow("Interest", "+ ₹${_totalInterestPerMember.toInt()}", valueColor: Colors.orange.shade800),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      child: Divider(color: Colors.grey.shade300, height: 1),
                    ),
                    _buildDialogRow("Total Repayment", "₹${_totalRepaymentPerMember.toInt()}", isBold: true, valueColor: kNavy),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        "Cancel",
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: kNavy,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        "Confirm",
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );

    if (confirm != true) return;

    // 3. Loading State
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: kNavy),
      ),
    );

    // 4. Firestore Logic (UNCHANGED)
    try {
      String? officerId = FirebaseAuth.instance.currentUser?.uid;
      int totalInstallments = _repaymentFrequency == "Weekly" ? _selectedTenure * 4 : _selectedTenure;
      double installmentAmount = double.tryParse(_installmentController.text) ?? 0;
      String dateSlug = DateFormat('yyyyMMdd').format(DateTime.now());

      WriteBatch batch = _db.batch();

      for (String memberId in _selectedMembers) {
        DocumentSnapshot memberDoc = await _db.collection('members').doc(memberId).get();
        var memberData = memberDoc.data() as Map<String, dynamic>;

        String memberSuffix = memberId.length > 5 ? memberId.substring(0, 5).toUpperCase() : memberId.toUpperCase();
        String customDocId = "LN-$dateSlug-$memberSuffix";

        DocumentReference loanRef = _db.collection('loan_requests').doc(customDocId);

        batch.set(loanRef, {
          'id': customDocId,
          'memberId': memberId,
          'memberName': memberData['fullName'] ?? 'Unknown',
          'groupId': _selectedGroupId,
          'loanAmount': _perMemberAmount,
          'totalGroupRequested': double.tryParse(_totalAmountController.text) ?? 0,
          'tenureMonths': _selectedTenure,
          'installmentAmount': installmentAmount,
          'totalInterest': _totalInterestPerMember,
          'totalRepayment': _totalRepaymentPerMember,
          'totalInstallments': totalInstallments,
          'interestRate': _interestRate,
          'purpose': _loanPurpose,
          'repaymentFrequency': _repaymentFrequency,
          'isManualInstallment': _isManualInstallment,
          'status': 'Pending Approval',
          'appliedDate': FieldValue.serverTimestamp(),
          'officerId': officerId,
          'slug': customDocId,
        });

        batch.update(_db.collection('members').doc(memberId), {'loanStatus': 'Applied'});
      }

      await batch.commit();

      if (mounted) {
        Navigator.pop(context); // Close loader
        Navigator.pop(context); // Close screen
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Applications submitted successfully!"),
            backgroundColor: kGreen,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

// --- Helper Widget for the Dialog Row ---
  Widget _buildDialogRow(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: valueColor ?? kNavy,
          ),
        ),
      ],
    );
  }
}