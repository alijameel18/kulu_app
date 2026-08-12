import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

// Your local imports
import 'package:kulu_app/field_officer/report_overdue_screen.dart';
import 'package:kulu_app/field_officer/view_documents_screen.dart';
import '../View/login_page.dart';
import 'ConfigureGroupScreen.dart';
import 'all_members_screen.dart';
import 'register_member_screen.dart';
import 'collect_emi_screen.dart';
import 'disburse_loan_screen.dart';
import 'loan_request_screen.dart';

class FieldOfficerDashboard extends StatefulWidget {
  const FieldOfficerDashboard({super.key});

  @override
  State<FieldOfficerDashboard> createState() => _FieldOfficerDashboardState();
}

class _FieldOfficerDashboardState extends State<FieldOfficerDashboard> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹ ',
    decimalDigits: 2,
  );

  // 🔥 DYNAMIC DATA VARIABLES
  double cashInHand = 0.0;
  double collectedToday = 0.0;
  double targetToday = 50000.0;
  int visitsLeft = 0;
  double progress = 0.0;
  bool isLoadingData = true;

  String currentUserId = "";
  String currentUserName = "";

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  // 🔥 INITIALIZE AND FETCH DATA
  Future<void> _initializeData() async {
    currentUserId = _auth.currentUser?.uid ?? "";
    if (currentUserId.isNotEmpty) {
      await _fetchDynamicData();
    }
  }

  // 🔥 FETCH ALL DYNAMIC DATA
  Future<void> _fetchDynamicData() async {
    setState(() {
      isLoadingData = true;
    });

    try {
      print('🔄 Fetching dynamic data for user: $currentUserId');

      // Fetch user data for target
      QuerySnapshot userQuery = await _db
          .collection('users')
          .where('uid', isEqualTo: currentUserId)
          .limit(1)
          .get();

      if (userQuery.docs.isNotEmpty) {
        var userData = userQuery.docs.first.data() as Map<String, dynamic>;
        currentUserName = userData['name'] ?? 'User';
        targetToday = (userData['target_today'] ?? 50000).toDouble();
        print('👤 User: $currentUserName, Target: ₹$targetToday');
      }

      // Calculate all values in parallel
      await Future.wait([
        _calculateCashInHand(),
        _calculateTodayCollection(),
        _calculatePendingVisits(),
      ]);

      // Calculate progress
      if (targetToday > 0) {
        progress = (collectedToday / targetToday).clamp(0.0, 1.0);
      }

      print('✅ Data loaded successfully');
      print('💰 Cash in Hand: ₹$cashInHand');
      print('📊 Collected Today: ₹$collectedToday');
      print('📍 Visits Left: $visitsLeft');
      print('📈 Progress: ${(progress * 100).toStringAsFixed(1)}%');

      setState(() {
        isLoadingData = false;
      });
    } catch (e) {
      print("❌ Error fetching dynamic data: $e");
      setState(() {
        isLoadingData = false;
      });
    }
  }

  // 🔥 CALCULATE CASH IN HAND - FIXED: No composite index needed
  Future<void> _calculateCashInHand() async {
    try {
      // Get ALL transactions (no compound where clause)
      QuerySnapshot allTransactions = await _db
          .collection('transactions')
          .get();

      print('📊 Total transactions in DB: ${allTransactions.docs.length}');

      double total = 0.0;
      int cashCount = 0;
      int myTransactions = 0;

      for (var doc in allTransactions.docs) {
        var data = doc.data() as Map<String, dynamic>;

        // Filter manually by processedBy
        String processedBy = data['processedBy'] ?? data['collectedBy'] ?? '';
        if (processedBy != currentUserId) continue;

        myTransactions++;

        // Check if it's a cash transaction
        String mode = (data['mode'] ?? '').toString().toLowerCase();
        String type = (data['type'] ?? '').toString().toLowerCase();

        print('My Transaction ${doc.id}:');
        print('  - Mode: $mode');
        print('  - Type: $type');
        print('  - Amount: ${data['amount']}');

        // Add to cash if mode contains "cash"
        if (mode.contains('cash')) {
          if (type == 'disbursement') {
            // Disbursement reduces cash in hand
            total -= (data['amount'] ?? 0).toDouble();
            print('  ➖ Subtracted from cash (disbursement)');
          } else {
            // Collection adds to cash
            total += (data['amount'] ?? 0).toDouble();
            print('  ✅ Added to cash');
          }
          cashCount++;
        }
      }

      cashInHand = total > 0 ? total : 0.0; // Don't show negative cash
      print('💵 Final cash in hand: ₹$cashInHand ($cashCount cash transactions from $myTransactions total)');
    } catch (e) {
      print("❌ Error calculating cash in hand: $e");
      cashInHand = 0.0;
    }
  }

  // 🔥 CALCULATE TODAY'S COLLECTION - FIXED: Simplified query
  Future<void> _calculateTodayCollection() async {
    try {
      DateTime now = DateTime.now();
      DateTime startOfDay = DateTime(now.year, now.month, now.day, 0, 0, 0);
      DateTime endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

      print('📅 Checking transactions from $startOfDay to $endOfDay');

      // SIMPLIFIED: Only use createdAt filter, then filter manually
      QuerySnapshot todayTransactions = await _db
          .collection('transactions')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .get();

      print('📊 Today\'s total transactions: ${todayTransactions.docs.length}');

      double total = 0.0;
      int collectionCount = 0;
      int myTodayTransactions = 0;

      for (var doc in todayTransactions.docs) {
        var data = doc.data() as Map<String, dynamic>;

        // Filter manually by processedBy/collectedBy
        String processedBy = data['processedBy'] ?? data['collectedBy'] ?? '';
        if (processedBy != currentUserId) continue;

        myTodayTransactions++;

        String type = (data['type'] ?? '').toString().toLowerCase();

        print('My Today Transaction ${doc.id}:');
        print('  - Type: $type');
        print('  - Amount: ${data['amount']}');
        print('  - Time: ${data['createdAt']}');

        // Only count collections (EMI payments), not disbursements
        if (type == 'collection' || type == 'payment' || type == 'emi') {
          total += (data['amount'] ?? 0).toDouble();
          collectionCount++;
          print('  ✅ Added to collection');
        }
      }

      collectedToday = total;
      print('📅 Today\'s collection: ₹$collectedToday ($collectionCount collections from $myTodayTransactions my transactions)');
    } catch (e) {
      print("❌ Error calculating today's collection: $e");
      collectedToday = 0.0;
    }
  }

  // 🔥 CALCULATE PENDING VISITS
  Future<void> _calculatePendingVisits() async {
    try {
      QuerySnapshot pendingVisits = await _db
          .collection('visits')
          .where('officerId', isEqualTo: currentUserId)
          .where('status', isEqualTo: 'Pending')
          .get();

      visitsLeft = pendingVisits.docs.length;
      print('🚶 Pending visits: $visitsLeft');
    } catch (e) {
      print("❌ Error calculating pending visits: $e");
      visitsLeft = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: _buildDynamicAppBar(),
        body: RefreshIndicator(
          onRefresh: _fetchDynamicData,
          color: const Color(0xFF0F172A),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCashCard(cashInHand),
                const SizedBox(height: 20),
                _buildTargetCard(progress, collectedToday, targetToday, visitsLeft),
                const SizedBox(height: 24),

                _buildMemberRegistrationSection(currentUserId),
                const SizedBox(height: 24),

                Text("Quick Actions", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                const SizedBox(height: 12),
                _buildActionGrid(),
                const SizedBox(height: 24),

                _buildVisitHeader(),
                const SizedBox(height: 12),
                _buildDynamicVisitsList(currentUserId),

                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
        floatingActionButton: _buildSyncFAB(),
      ),
    );
  }

  PreferredSizeWidget _buildDynamicAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('users').where('email', isEqualTo: _auth.currentUser?.email).limit(1).snapshots(),
        builder: (context, snapshot) {
          String name = "User";
          if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
            var data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
            name = data['name'] ?? "User";
          }

          return Row(
            children: [
              CircleAvatar(
                  backgroundColor: const Color(0xFF0F172A),
                  child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: const TextStyle(color: Colors.white)
                  )
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Namaste,", style: TextStyle(color: Colors.grey, fontSize: 11)),
                  Text(name, style: GoogleFonts.plusJakartaSans(color: const Color(0xFF0F172A), fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ],
          );
        },
      ),
      actions: [
        IconButton(
            onPressed: () => _auth.signOut().then((value) => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen())
            )),
            icon: const Icon(Icons.logout, color: Colors.redAccent)
        )
      ],
    );
  }

  Widget _buildMemberRegistrationSection(String uid) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Recent Registrations",
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            TextButton(
              onPressed: () => _showAllMembers(uid),
              child: const Text("View All"),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildMemberRegistrationList(uid),
      ],
    );
  }

  Widget _buildMemberRegistrationList(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('members')
          .where('registeredBy', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: Padding(padding: EdgeInsets.all(20.0), child: CircularProgressIndicator(color: Color(0xFF0F172A))));
        }

        var docs = snapshot.data!.docs;

        docs.sort((a, b) {
          var dataA = a.data() as Map<String, dynamic>;
          var dataB = b.data() as Map<String, dynamic>;
          Timestamp timeA = dataA['createdAt'] ?? Timestamp.now();
          Timestamp timeB = dataB['createdAt'] ?? Timestamp.now();
          return timeB.compareTo(timeA);
        });

        var recentDocs = docs.take(2).toList();

        if (recentDocs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Center(
              child: Text("No member registrations yet", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 14)),
            ),
          );
        }

        return Column(
          children: recentDocs.map((doc) {
            var data = doc.data() as Map<String, dynamic>;
            return _buildMemberRegistrationCard(
              memberId: doc.id,
              fullName: data['fullName'] ?? data['name'] ?? "Unknown",
              phone: data['phone'] ?? "N/A",
              ifsc: data['ifsc'] ?? "N/A",
              status: data['status'] ?? 'Pending',
              registeredDate: data['createdAt'] != null ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
              verifiedDate: data['verifiedAt'] != null ? (data['verifiedAt'] as Timestamp).toDate() : null,
              rejectionReason: data['rejectionReason'],
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildMemberRegistrationCard({
    required String memberId,
    required String fullName,
    required String phone,
    required String ifsc,
    required String status,
    required DateTime registeredDate,
    DateTime? verifiedDate,
    String? rejectionReason,
  }) {
    Color statusColor;
    Color statusBgColor;
    IconData statusIcon;

    switch (status.toLowerCase()) {
      case 'verified':
      case 'approved':
        statusColor = const Color(0xFF15803D);
        statusBgColor = const Color(0xFFDCFCE7);
        statusIcon = Icons.check_circle;
        break;
      case 'rejected':
        statusColor = const Color(0xFFDC2626);
        statusBgColor = const Color(0xFFFEE2E2);
        statusIcon = Icons.cancel;
        break;
      case 'pending':
      default:
        statusColor = const Color(0xFFEA580C);
        statusBgColor = const Color(0xFFFFEDD5);
        statusIcon = Icons.pending;
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 8, offset: const Offset(0, 2))]),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showMemberDetails(memberId, fullName, phone, ifsc, status, registeredDate, verifiedDate, rejectionReason),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFF0F172A),
                      child: Text(fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text(fullName, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A)))),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: statusBgColor, borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(statusIcon, size: 12, color: statusColor),
                                    const SizedBox(width: 4),
                                    Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 10)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Icons.phone_outlined, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(phone, style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.grey[700])),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text("Registered: ${DateFormat('dd MMM').format(registeredDate)}", style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey[500])),
                        ],
                      ),
                    ),
                  ],
                ),
                if (verifiedDate != null && status.toLowerCase() == 'verified') ...[
                  const SizedBox(height: 12),
                  Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(8)),
                      child: Row(children: [
                        const Icon(Icons.verified_outlined, size: 16, color: Color(0xFF15803D)),
                        const SizedBox(width: 8),
                        Expanded(child: Text("Verified on ${DateFormat('dd MMM, hh:mm a').format(verifiedDate)}", style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF15803D), fontWeight: FontWeight.w500)))
                      ])
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMemberDetails(String id, String name, String phone, String ifsc, String status, DateTime regDate, DateTime? verDate, String? reason) {
    Color statusColor;
    Color statusBgColor;

    switch (status.toLowerCase()) {
      case 'verified':
      case 'approved': statusColor = const Color(0xFF15803D); statusBgColor = const Color(0xFFDCFCE7); break;
      case 'rejected': statusColor = const Color(0xFFDC2626); statusBgColor = const Color(0xFFFEE2E2); break;
      default: statusColor = const Color(0xFFEA580C); statusBgColor = const Color(0xFFFFEDD5);
    }

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(color: Color(0xFF0F172A), borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
                child: Column(
                  children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Member Details", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white70)), IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, color: Colors.white, size: 20))]),
                    const SizedBox(height: 16),
                    CircleAvatar(radius: 36, backgroundColor: Colors.white, child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U', style: GoogleFonts.plusJakartaSans(fontSize: 32, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)))),
                    const SizedBox(height: 12),
                    Text(name, style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6), decoration: BoxDecoration(color: statusBgColor, borderRadius: BorderRadius.circular(20)), child: Text(status.toUpperCase(), style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor))),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _buildInfoCard(icon: Icons.phone_outlined, label: "Phone", value: phone, color: Colors.green),
                    const SizedBox(height: 12),
                    _buildInfoCard(icon: Icons.account_balance_outlined, label: "IFSC", value: ifsc, color: Colors.purple),
                    const SizedBox(height: 12),
                    _buildInfoCard(icon: Icons.calendar_today_outlined, label: "Registered", value: DateFormat('dd MMM yyyy').format(regDate), color: Colors.orange),
                    if (verDate != null) ...[const SizedBox(height: 12), _buildInfoCard(icon: Icons.verified_outlined, label: "Verified Date", value: DateFormat('dd MMM yyyy').format(verDate), color: Colors.teal)],
                    if (reason != null) ...[const SizedBox(height: 16), Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFFECACA))), child: Text("Reason: $reason", style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.red[800])))],
                  ]),
                ),
              ),
              if (status.toLowerCase() == 'verified') Padding(padding: const EdgeInsets.all(20.0), child: SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: () {Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => ViewDocumentsScreen(memberName: name)));}, icon: const Icon(Icons.folder_open, color: Colors.white), label: const Text("View Documents", style: TextStyle(color: Colors.white)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F172A), padding: const EdgeInsets.symmetric(vertical: 16))))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicVisitsList(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('visits')
          .where('officerId', isEqualTo: uid)
          .where('status', isEqualTo: 'Pending')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        var docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return Center(
            child: Text(
              "No visits scheduled",
              style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12),
            ),
          );
        }

        return Column(
          children: docs.map((doc) {
            var data = doc.data() as Map<String, dynamic>;
            return _buildVisitCard(
              data['memberName'] ?? "Unknown",
              data['loanId'] ?? "N/A",
              currencyFormat.format(data['amount'] ?? 0),
              data['time'] ?? "--:--",
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildVisitCard(String n, String id, String amt, String t) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade100, blurRadius: 5)],
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: const Color(0xFFF1F5F9), child: Text(n.isNotEmpty ? n[0] : 'U')),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Text(
                  "$id • Due $t",
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                )
              ],
            ),
          ),
          Text(
            amt,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Color(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({required IconData icon, required String label, required String value, required Color color}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey[200]!)),
      child: Row(children: [Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 20)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)), Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold))]))]),
    );
  }

  void _showAllMembers(String uid) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => AllMembersScreen(officerUid: uid)));
  }

  Widget _buildCashCard(double amount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Cash in Hand",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              isLoadingData
                  ? const SizedBox(
                height: 28,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                ),
              )
                  : Text(
                currencyFormat.format(amount),
                style: GoogleFonts.plusJakartaSans(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToCollectEmi() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade200,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Select Loan to Collect",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _db.collection('loan_requests').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: Color(0xFF0F172A)),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.folder_open, size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text(
                            "No loans found",
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.grey,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final loans = snapshot.data!.docs;

                  return ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: loans.length,
                    itemBuilder: (context, index) {
                      final loanDoc = loans[index];
                      final rawData = loanDoc.data();
                      final loanData = Map<String, dynamic>.from(rawData as Map);

                      if (!loanData.containsKey('loanId')) {
                        loanData['loanId'] = loanDoc.id;
                      }

                      final loanId = loanData['loanId']?.toString() ??
                          loanData['loan_id']?.toString() ??
                          loanDoc.id;

                      final memberId = loanData['memberId']?.toString() ??
                          loanData['member_id']?.toString() ??
                          loanData['memberDocId']?.toString() ?? '';

                      final status = loanData['status']?.toString() ?? 'unknown';

                      double emiAmount = 0.0;
                      if (loanData.containsKey('emiAmount')) {
                        emiAmount = double.tryParse(loanData['emiAmount'].toString()) ?? 0.0;
                      } else if (loanData.containsKey('emi_amount')) {
                        emiAmount = double.tryParse(loanData['emi_amount'].toString()) ?? 0.0;
                      } else if (loanData.containsKey('monthlyEmi')) {
                        emiAmount = double.tryParse(loanData['monthlyEmi'].toString()) ?? 0.0;
                      } else if (loanData.containsKey('monthly_emi')) {
                        emiAmount = double.tryParse(loanData['monthly_emi'].toString()) ?? 0.0;
                      }

                      double loanAmount = 0.0;
                      if (loanData.containsKey('loanAmount')) {
                        loanAmount = double.tryParse(loanData['loanAmount'].toString()) ?? 0.0;
                      } else if (loanData.containsKey('loan_amount')) {
                        loanAmount = double.tryParse(loanData['loan_amount'].toString()) ?? 0.0;
                      } else if (loanData.containsKey('amount')) {
                        loanAmount = double.tryParse(loanData['amount'].toString()) ?? 0.0;
                      }

                      String memberName = loanData['memberName']?.toString() ??
                          loanData['member_name']?.toString() ??
                          loanData['borrowerName']?.toString() ??
                          '';

                      if (memberName.isEmpty && loanId.contains('MEM_')) {
                        final parts = loanId.split('MEM_');
                        if (parts.length > 1) {
                          memberName = parts[1].replaceAll('_', ' ');
                          if (memberName.isNotEmpty) {
                            memberName = memberName[0].toUpperCase() +
                                memberName.substring(1).toLowerCase();
                          }
                        }
                      }

                      Color statusColor;
                      Color statusBgColor;
                      switch (status.toLowerCase()) {
                        case 'approved':
                        case 'active':
                          statusColor = Colors.green;
                          statusBgColor = Colors.green.shade50;
                          break;
                        case 'pending':
                          statusColor = Colors.orange;
                          statusBgColor = Colors.orange.shade50;
                          break;
                        case 'closed':
                        case 'completed':
                          statusColor = Colors.grey;
                          statusBgColor = Colors.grey.shade50;
                          break;
                        default:
                          statusColor = Colors.blue;
                          statusBgColor = Colors.blue.shade50;
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: InkWell(
                          onTap: () async {
                            Map<String, dynamic> memberData = {};

                            if (memberId.isNotEmpty) {
                              try {
                                final memberDoc = await _db.collection('members').doc(memberId).get();
                                if (memberDoc.exists) {
                                  final rawMemberData = memberDoc.data();
                                  memberData = Map<String, dynamic>.from(rawMemberData as Map);
                                }
                              } catch (e) {
                                print('Error fetching member: $e');
                              }
                            }

                            if (memberData.isEmpty) {
                              memberData = {
                                'memberId': memberId.isNotEmpty ? memberId : 'unknown',
                                'name': memberName.isNotEmpty ? memberName : 'Unknown',
                                'fullName': memberName.isNotEmpty ? memberName : 'Unknown',
                              };
                            } else {
                              if (!memberData.containsKey('memberId')) {
                                memberData['memberId'] = memberId;
                              }
                              if (!memberData.containsKey('name') && memberName.isNotEmpty) {
                                memberData['name'] = memberName;
                              }
                            }

                            Navigator.pop(context);
                            _openCollectEmiScreen(loanData, memberData);
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: const Color(0xFF0F172A),
                                  radius: 24,
                                  child: Text(
                                    memberName.isNotEmpty
                                        ? memberName[0].toUpperCase()
                                        : 'M',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              memberName.isNotEmpty ? memberName : 'Unknown',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: const Color(0xFF0F172A),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusBgColor,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              status.toUpperCase(),
                                              style: TextStyle(
                                                color: statusColor,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Loan ID: $loanId',
                                        style: GoogleFonts.plusJakartaSans(
                                          color: Colors.grey,
                                          fontSize: 11,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (loanAmount > 0) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          'Total: ${currencyFormat.format(loanAmount)}',
                                          style: GoogleFonts.plusJakartaSans(
                                            color: Colors.grey.shade600,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'EMI',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      emiAmount > 0
                                          ? currencyFormat.format(emiAmount)
                                          : '₹ 0',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_ios,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCollectEmiScreen(
      Map<String, dynamic> loanData,
      Map<String, dynamic> memberData,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CollectEmiScreen(
          loanData: loanData,
          memberData: memberData,
        ),
      ),
    ).then((result) {
      if (result == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment collected successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _fetchDynamicData(); // 🔥 REFRESH DATA
      }
    });
  }

  Widget _buildTargetCard(double progress, double collected, double target, int visits) {
    num pending = (target - collected) > 0 ? (target - collected) : 0;

    String formatWithK(num value) {
      if (value >= 1000) {
        return '${(value / 1000).toStringAsFixed(0)}k';
      }
      return value.toStringAsFixed(0);
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Target",
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: const Color(0xFF0F172A),
                ),
              ),
              Text(
                "${(progress * 100).toInt()}%",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            color: const Color(0xFF10B981),
            backgroundColor: Colors.grey[100],
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMiniStat(
                "Collected",
                "₹ ${formatWithK(collected)}",
                const Color(0xFF10B981),
              ),
              _buildMiniStat(
                "Pending",
                "₹ ${formatWithK(pending)}",
                const Color(0xFFF97316),
              ),
              _buildMiniStat(
                "Visits Left",
                "${visits.toInt()}",
                const Color(0xFF3B82F6),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildActionGrid() {
    return Column(
      children: [
        Row(children: [
          _buildActionCard(
            Icons.qr_code_scanner,
            "Scan & Collect",
            Colors.white,
            const Color(0xFF0F172A),
                () => _navigateToCollectEmi(),
          ),
          const SizedBox(width: 12),
          _buildActionCard(
            Icons.person_add_alt_1,
            "New Member",
            const Color(0xFF0F172A),
            Colors.white,
                () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterMemberScreen()),
            ),
          )
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _buildActionCard(
            Icons.request_quote_outlined,
            "Apply Loan",
            Colors.white,
            const Color(0xFF0F172A),
                () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoanRequestScreen()),
            ),
          ),
          const SizedBox(width: 12),
          _buildActionCard(
            Icons.money,
            "Disburse",
            Colors.white,
            const Color(0xFF0F172A),
                () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoanDisbursementListScreen()),
            ),
          )
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _buildActionCard(
            Icons.warning_amber_rounded,
            "Report Default",
            Colors.white,
            const Color(0xFF0F172A),
                () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReportOverdueScreen()),
            ),
          ),
          const SizedBox(width: 12),
          _buildActionCard(
            Icons.settings_suggest_outlined,
            "Group Setup",
            Colors.white,
            const Color(0xFF0F172A),
                () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ConfigureGroupScreen()),
            ),
          )
        ]),
      ],
    );
  }

  Widget _buildActionCard(IconData i, String l, Color bg, Color ic, VoidCallback onTap) => Expanded(child: InkWell(onTap: onTap, child: Container(height: 100, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5)]), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(i, color: ic, size: 28), const SizedBox(height: 8), Text(l, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: ic))]))));

  Widget _buildVisitHeader() => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Upcoming Visits", style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))), TextButton(onPressed: () {}, child: const Text("Update Status"))]);

  Widget _buildSyncFAB() => FloatingActionButton.extended(
      onPressed: _fetchDynamicData,
      backgroundColor: const Color(0xFF0F172A),
      label: const Text("Sync Data", style: TextStyle(color: Colors.white)),
      icon: const Icon(Icons.sync, color: Colors.white)
  );
}