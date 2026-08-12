import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'verify_loan_eligibility_screen.dart';

class LoanRequestsListScreen extends StatefulWidget {
  const LoanRequestsListScreen({Key? key}) : super(key: key);

  @override
  State<LoanRequestsListScreen> createState() => _LoanRequestsListScreenState();
}

class _LoanRequestsListScreenState extends State<LoanRequestsListScreen> {
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Pending Approval'];

  // Cache for group names to avoid repeated Firestore calls
  final Map<String, String> _groupNameCache = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Loan Requests',
          style: GoogleFonts.plusJakartaSans(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.white),
            onPressed: () => _showFilterDialog(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilterChip(
                      label: Text(filter),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() => _selectedFilter = filter);
                      },
                      backgroundColor: Colors.white,
                      selectedColor: const Color(0xFF0D9488),
                      labelStyle: GoogleFonts.plusJakartaSans(
                        color: isSelected ? Colors.white : const Color(0xFF0F172A),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Loan requests list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getLoanRequestsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading loan requests',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            snapshot.error.toString(),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF0D9488),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          'No loan requests found',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Loan applications will appear here',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final loanDocs = snapshot.data!.docs;

                // Apply filters in memory to avoid index requirements
                List<QueryDocumentSnapshot> filteredDocs = loanDocs.where((doc) {
                  if (_selectedFilter == 'All') return true;

                  try {
                    final data = doc.data() as Map<String, dynamic>;

                    if (_selectedFilter == 'Pending Approval') {
                      return data['status'] == 'Pending Approval';
                    }
                  } catch (e) {
                    print('Error filtering document: $e');
                  }

                  return false;
                }).toList();

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.filter_alt_off, size: 64, color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          'No matching requests',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try changing your filter',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    try {
                      final loanApp = LoanApplication.fromFirestore(filteredDocs[index]);
                      return _buildLoanCard(loanApp);
                    } catch (e) {
                      print('Error parsing loan: $e');
                      return Container();
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Stream<QuerySnapshot> _getLoanRequestsStream() {
    // Simple query without compound filters to avoid index requirement
    // Filtering is done in memory in the StreamBuilder
    return FirebaseFirestore.instance
        .collection('loan_requests')
        .orderBy('appliedDate', descending: true)
        .snapshots();
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Filter Options',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _filters.map((filter) {
            return RadioListTile<String>(
              title: Text(filter, style: GoogleFonts.plusJakartaSans()),
              value: filter,
              groupValue: _selectedFilter,
              onChanged: (value) {
                setState(() => _selectedFilter = value!);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildLoanCard(LoanApplication loan) {
    final riskColor = _getRiskColor(loan.riskLevel);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _navigateToVerification(loan),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Avatar
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: const Color(0xFF0D9488),
                      backgroundImage: loan.memberPhoto != null && loan.memberPhoto!.isNotEmpty
                          ? NetworkImage(loan.memberPhoto!)
                          : null,
                      child: loan.memberPhoto == null || loan.memberPhoto!.isEmpty
                          ? Text(
                        loan.memberName.isNotEmpty ? loan.memberName[0].toUpperCase() : 'M',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      )
                          : null,
                    ),
                    const SizedBox(width: 12),

                    // Name and ID
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loan.memberName,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'ID: ${loan.id}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                          // Group Name
                          FutureBuilder<String>(
                            future: _getGroupName(loan.groupId),
                            builder: (context, snapshot) {
                              if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.group,
                                        size: 12,
                                        color: const Color(0xFF0D9488),
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          snapshot.data!,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            color: const Color(0xFF0D9488),
                                            fontWeight: FontWeight.w600,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ],
                      ),
                    ),

                    // Amount and risk badge
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '₹${_formatAmount(loan.loanAmount)}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: riskColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: riskColor),
                          ),
                          child: Text(
                            loan.riskLevel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: riskColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),

                // Loan details
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoChip(
                        Icons.category_outlined,
                        loan.purpose,
                      ),
                    ),
                    Expanded(
                      child: _buildInfoChip(
                        Icons.calendar_today,
                        '${loan.tenureMonths} months',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: _buildInfoChip(
                        Icons.percent,
                        '${loan.interestRate.toStringAsFixed(1)}% interest',
                      ),
                    ),
                    Expanded(
                      child: _buildInfoChip(
                        Icons.receipt_long,
                        '₹${_formatAmount(loan.installmentAmount)}/month',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Status badge
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: _getStatusColor(loan.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _getStatusColor(loan.status)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getStatusIcon(loan.status),
                            size: 14,
                            color: _getStatusColor(loan.status),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            loan.status,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _getStatusColor(loan.status),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _formatDate(loan.appliedDate),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),

                if (loan.isAutoApprovable) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified, size: 16, color: Colors.green.shade700),
                        const SizedBox(width: 6),
                        Text(
                          'Auto-approval eligible',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Action button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _navigateToVerification(loan),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Review Application',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Fetch group name from Firestore
  Future<String> _getGroupName(String groupId) async {
    if (groupId.isEmpty) return '';

    // Check cache first
    if (_groupNameCache.containsKey(groupId)) {
      return _groupNameCache[groupId]!;
    }

    try {
      final groupDoc = await FirebaseFirestore.instance
          .collection('groups')
          .doc(groupId)
          .get();

      if (groupDoc.exists) {
        final groupData = groupDoc.data();
        final groupName = groupData?['groupName'] ?? groupData?['name'] ?? 'Group';

        // Cache the result
        _groupNameCache[groupId] = groupName;
        return groupName;
      }
    } catch (e) {
      print('Error fetching group name: $e');
    }

    return '';
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: Colors.grey.shade700,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  void _navigateToVerification(LoanApplication loan) async {
    // Fetch member details if needed
    LoanApplication enrichedLoan = loan;

    try {
      // Try to get member data to enrich the loan application
      final memberDoc = await FirebaseFirestore.instance
          .collection('members')
          .doc(loan.memberId)
          .get();

      if (memberDoc.exists) {
        final memberData = memberDoc.data()!;
        enrichedLoan = loan.copyWith(
          memberPhoto: memberData['photoUrl'] ?? memberData['photo'],
          monthlyIncome: memberData['monthlyIncome']?.toDouble() ?? 25000,
          currentEmi: memberData['currentEmi']?.toDouble() ?? 0,
          cibilScore: memberData['cibilScore'] ?? 700,
          age: memberData['age'] ?? 30,
          kycVerified: memberData['kycVerified'] ?? true,
          existingLoans: memberData['existingLoans'] ?? 0,
          guarantorVerified: memberData['guarantorVerified'] ?? false,
        );
      }
    } catch (e) {
      print('Could not fetch member details: $e');
      // Continue with existing data
    }

    if (!mounted) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VerifyLoanEligibilityScreen(
          application: enrichedLoan,
        ),
      ),
    );

    // Handle the result
    if (result != null && result is Map<String, dynamic>) {
      final status = result['status'];
      final applicationId = result['applicationId'];

      // Update Firestore
      try {
        await FirebaseFirestore.instance
            .collection('loan_requests')
            .doc(applicationId)
            .update({
          'status': status,
          'reviewedDate': FieldValue.serverTimestamp(),
          if (status == 'APPROVED') 'approvedAmount': result['amount'],
          if (status == 'REJECTED') 'rejectionReason': result['reason'],
        });

        if (!mounted) return;

        if (status == 'APPROVED') {
          final amount = result['amount'];
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Loan approved for ₹${amount.toInt()}'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (status == 'REJECTED') {
          final reason = result['reason'];
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Loan rejected: $reason'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        print('Error updating loan status: $e');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getRiskColor(String risk) {
    switch (risk) {
      case 'LOW':
        return Colors.green;
      case 'MEDIUM':
        return Colors.orange;
      case 'HIGH':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getStatusColor(String status) {
    if (status.toLowerCase().contains('pending')) return Colors.orange;
    if (status.toLowerCase().contains('approved')) return Colors.green;
    if (status.toLowerCase().contains('rejected')) return Colors.red;
    return Colors.grey;
  }

  IconData _getStatusIcon(String status) {
    if (status.toLowerCase().contains('pending')) return Icons.pending;
    if (status.toLowerCase().contains('approved')) return Icons.check_circle;
    if (status.toLowerCase().contains('rejected')) return Icons.cancel;
    return Icons.info;
  }

  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return "${(amount / 100000).toStringAsFixed(1)}L";
    } else if (amount >= 1000) {
      return "${(amount / 1000).toStringAsFixed(0)}k";
    }
    return amount.toStringAsFixed(0);
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return '${difference.inMinutes} mins ago';
      }
      return '${difference.inHours} hours ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    }

    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return "${date.day} ${months[date.month - 1]} ${date.year}";
  }
}


class LoanApplication {
  final String id;
  final String memberId;
  final String memberName;
  final String officerId;
  final String purpose;
  final double loanAmount;
  final double installmentAmount;
  final double interestRate;
  final String repaymentFrequency;
  final int tenureMonths;
  final int totalInstallments;
  final double totalInterest;
  final double totalRepayment;
  final String status;
  final String groupId;
  final bool isManualInstallment;
  final DateTime appliedDate;
  final String slug;
  final double totalGroupRequested;

  // Additional fields for eligibility checking
  final String? memberPhoto;
  final double? monthlyIncome;
  final double? currentEmi;
  final int? cibilScore;
  final int? age;
  final bool? kycVerified;
  final int? existingLoans;
  final bool? guarantorVerified;
  final String? fieldOfficerRemarks;

  LoanApplication({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.officerId,
    required this.purpose,
    required this.loanAmount,
    required this.installmentAmount,
    required this.interestRate,
    required this.repaymentFrequency,
    required this.tenureMonths,
    required this.totalInstallments,
    required this.totalInterest,
    required this.totalRepayment,
    required this.status,
    required this.groupId,
    required this.isManualInstallment,
    required this.appliedDate,
    required this.slug,
    required this.totalGroupRequested,
    this.memberPhoto,
    this.monthlyIncome,
    this.currentEmi,
    this.cibilScore,
    this.age,
    this.kycVerified,
    this.existingLoans,
    this.guarantorVerified,
    this.fieldOfficerRemarks,
  });

  factory LoanApplication.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return LoanApplication(
      id: doc.id,
      memberId: data['memberId'] ?? '',
      memberName: data['memberName'] ?? 'Unknown',
      officerId: data['officerId'] ?? data['officerID'] ?? '',
      purpose: data['purpose'] ?? 'Not Specified',
      loanAmount: (data['loanAmount'] ?? 0).toDouble(),
      installmentAmount: (data['installmentAmount'] ?? 0).toDouble(),
      interestRate: (data['interestRate'] ?? 0).toDouble(),
      repaymentFrequency: data['repaymentFrequency'] ?? 'Monthly',
      tenureMonths: data['tenureMonths'] ?? 0,
      totalInstallments: data['totalInstallments'] ?? 0,
      totalInterest: (data['totalInterest'] ?? 0).toDouble(),
      totalRepayment: (data['totalRepayment'] ?? 0).toDouble(),
      status: data['status'] ?? 'Pending Approval',
      groupId: data['groupId'] ?? '',
      isManualInstallment: data['isManualInstallment'] ?? false,
      appliedDate: _parseDate(data['appliedDate']),
      slug: data['slug'] ?? '',
      totalGroupRequested: (data['totalGroupRequested'] ?? 0).toDouble(),
      memberPhoto: data['memberPhoto'],
      monthlyIncome: data['monthlyIncome']?.toDouble(),
      currentEmi: data['currentEmi']?.toDouble(),
      cibilScore: data['cibilScore'],
      age: data['age'],
      kycVerified: data['kycVerified'],
      existingLoans: data['existingLoans'],
      guarantorVerified: data['guarantorVerified'],
      fieldOfficerRemarks: data['fieldOfficerRemarks'],
    );
  }

  static DateTime _parseDate(dynamic dateData) {
    if (dateData == null) return DateTime.now();
    if (dateData is Timestamp) return dateData.toDate();
    if (dateData is String) return DateTime.tryParse(dateData) ?? DateTime.now();
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'memberId': memberId,
      'memberName': memberName,
      'officerId': officerId,
      'purpose': purpose,
      'loanAmount': loanAmount,
      'installmentAmount': installmentAmount,
      'interestRate': interestRate,
      'repaymentFrequency': repaymentFrequency,
      'tenureMonths': tenureMonths,
      'totalInstallments': totalInstallments,
      'totalInterest': totalInterest,
      'totalRepayment': totalRepayment,
      'status': status,
      'groupId': groupId,
      'isManualInstallment': isManualInstallment,
      'appliedDate': Timestamp.fromDate(appliedDate),
      'slug': slug,
      'totalGroupRequested': totalGroupRequested,
      if (memberPhoto != null) 'memberPhoto': memberPhoto,
      if (monthlyIncome != null) 'monthlyIncome': monthlyIncome,
      if (currentEmi != null) 'currentEmi': currentEmi,
      if (cibilScore != null) 'cibilScore': cibilScore,
      if (age != null) 'age': age,
      if (kycVerified != null) 'kycVerified': kycVerified,
      if (existingLoans != null) 'existingLoans': existingLoans,
      if (guarantorVerified != null) 'guarantorVerified': guarantorVerified,
      if (fieldOfficerRemarks != null) 'fieldOfficerRemarks': fieldOfficerRemarks,
    };
  }

  double get maxEligibleAmount {
    final income = monthlyIncome ?? 25000;
    final emi = currentEmi ?? 0;

    final maxMonthlyEmi = income * 0.5;
    final availableEmi = maxMonthlyEmi - emi;

    final interestRateMonthly = interestRate / 100 / 12;
    final tenure = tenureMonths > 0 ? tenureMonths : 24;

    final maxPrincipal = availableEmi * tenure / (1 + (tenure * interestRateMonthly / 2));

    return maxPrincipal.clamp(10000, 200000);
  }

  double get recommendedAmount {
    final score = cibilScore ?? 700;
    final existing = existingLoans ?? 0;
    final guarantor = guarantorVerified ?? false;
    final kyc = kycVerified ?? true;

    double scoreValue = 0;

    if (score >= 750) scoreValue += 40;
    else if (score >= 650) scoreValue += 30;
    else if (score >= 550) scoreValue += 20;
    else scoreValue += 10;

    if (existing == 0) scoreValue += 30;
    else if (existing == 1) scoreValue += 20;
    else if (existing == 2) scoreValue += 10;

    if (guarantor) scoreValue += 20;
    else scoreValue += 5;

    if (kyc) scoreValue += 10;

    final percentage = scoreValue / 100;
    final maxEligible = maxEligibleAmount;
    final recommended = maxEligible * percentage;

    return recommended.clamp(10000, loanAmount.clamp(10000, maxEligible));
  }

  bool get isAutoApprovable {
    final score = cibilScore ?? 700;
    final kyc = kycVerified ?? true;
    final existing = existingLoans ?? 0;
    final ageValue = age ?? 30;
    final guarantor = guarantorVerified ?? false;

    return score >= 700 &&
        kyc &&
        existing <= 1 &&
        ageValue >= 21 &&
        ageValue <= 55 &&
        guarantor;
  }

  String get riskLevel {
    final score = cibilScore ?? 700;
    final existing = existingLoans ?? 0;
    final guarantor = guarantorVerified ?? false;

    if (score >= 750 && existing <= 1 && guarantor) return 'LOW';
    if (score >= 650 && existing <= 2) return 'MEDIUM';
    return 'HIGH';
  }

  String get loanType {
    final p = purpose.toLowerCase();
    if (p.contains('business')) return 'Business Loan';
    if (p.contains('education')) return 'Education Loan';
    if (p.contains('medical') || p.contains('health')) return 'Medical Loan';
    if (p.contains('home') || p.contains('renovation')) return 'Home Loan';
    if (p.contains('agriculture') || p.contains('farming')) return 'Agriculture Loan';
    return 'Personal Loan';
  }

  LoanApplication copyWith({
    String? id,
    String? memberId,
    String? memberName,
    String? officerId,
    String? purpose,
    double? loanAmount,
    double? installmentAmount,
    double? interestRate,
    String? repaymentFrequency,
    int? tenureMonths,
    int? totalInstallments,
    double? totalInterest,
    double? totalRepayment,
    String? status,
    String? groupId,
    bool? isManualInstallment,
    DateTime? appliedDate,
    String? slug,
    double? totalGroupRequested,
    String? memberPhoto,
    double? monthlyIncome,
    double? currentEmi,
    int? cibilScore,
    int? age,
    bool? kycVerified,
    int? existingLoans,
    bool? guarantorVerified,
    String? fieldOfficerRemarks,
  }) {
    return LoanApplication(
      id: id ?? this.id,
      memberId: memberId ?? this.memberId,
      memberName: memberName ?? this.memberName,
      officerId: officerId ?? this.officerId,
      purpose: purpose ?? this.purpose,
      loanAmount: loanAmount ?? this.loanAmount,
      installmentAmount: installmentAmount ?? this.installmentAmount,
      interestRate: interestRate ?? this.interestRate,
      repaymentFrequency: repaymentFrequency ?? this.repaymentFrequency,
      tenureMonths: tenureMonths ?? this.tenureMonths,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      totalInterest: totalInterest ?? this.totalInterest,
      totalRepayment: totalRepayment ?? this.totalRepayment,
      status: status ?? this.status,
      groupId: groupId ?? this.groupId,
      isManualInstallment: isManualInstallment ?? this.isManualInstallment,
      appliedDate: appliedDate ?? this.appliedDate,
      slug: slug ?? this.slug,
      totalGroupRequested: totalGroupRequested ?? this.totalGroupRequested,
      memberPhoto: memberPhoto ?? this.memberPhoto,
      monthlyIncome: monthlyIncome ?? this.monthlyIncome,
      currentEmi: currentEmi ?? this.currentEmi,
      cibilScore: cibilScore ?? this.cibilScore,
      age: age ?? this.age,
      kycVerified: kycVerified ?? this.kycVerified,
      existingLoans: existingLoans ?? this.existingLoans,
      guarantorVerified: guarantorVerified ?? this.guarantorVerified,
      fieldOfficerRemarks: fieldOfficerRemarks ?? this.fieldOfficerRemarks,
    );
  }
}