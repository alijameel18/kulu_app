import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class GroupReceiptScreen extends StatelessWidget {
  final String receiptId;
  final String transactionId;

  const GroupReceiptScreen({
    super.key,
    required this.receiptId,
    required this.transactionId,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'HI', symbol: '₹ ');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Group Payment Receipt",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('group_receipts')
            .doc(receiptId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.data!.exists) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.receipt_long, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    "Receipt not found",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          }

          var receiptData = snapshot.data!.data() as Map<String, dynamic>;
          var memberPayments = receiptData['memberPayments'] as Map<String, dynamic>;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Success Badge
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Color(0xFF15803D), size: 40),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Group Payment Complete",
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF15803D),
                            ),
                          ),
                          Text(
                            "All members have successfully paid",
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: const Color(0xFF166534),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Receipt Details Card
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Receipt Information",
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        icon: Icons.receipt,
                        label: "Receipt ID",
                        value: receiptData['receiptId'],
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(
                        icon: Icons.calendar_today,
                        label: "Month",
                        value: receiptData['month'],
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(
                        icon: Icons.people,
                        label: "Total Members",
                        value: memberPayments.length.toString(),
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(
                        icon: Icons.attach_money,
                        label: "Total Collection",
                        value: currencyFormat.format(receiptData['totalAmount']),
                        valueColor: const Color(0xFF15803D),
                        isHighlighted: true,
                      ),
                      const Divider(height: 20),
                      _buildDetailRow(
                        icon: Icons.email,
                        label: "Email Status",
                        value: receiptData['emailsSent'] == true ? "Sent ✓" : "Pending",
                        valueColor: receiptData['emailsSent'] == true
                            ? const Color(0xFF15803D)
                            : Colors.orange,
                      ),
                      if (receiptData['emailsSentAt'] != null) ...[
                        const Divider(height: 20),
                        _buildDetailRow(
                          icon: Icons.access_time,
                          label: "Sent At",
                          value: DateFormat('dd MMM yyyy, hh:mm a').format(
                            (receiptData['emailsSentAt'] as Timestamp).toDate(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Members Payment Section
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.group, color: Color(0xFF3B82F6)),
                          const SizedBox(width: 8),
                          Text(
                            "All Members Payment Details",
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ...memberPayments.entries.map((entry) {
                        var memberData = entry.value['memberData'] as Map<String, dynamic>;
                        var paymentData = entry.value['paymentData'] as Map<String, dynamic>;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            childrenPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFF3B82F6),
                              child: Text(
                                (memberData['fullName']?.toString() ?? 'U')[0].toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(
                              memberData['fullName']?.toString() ?? 'Unknown',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              memberData['email'] ?? 'N/A',
                              style: GoogleFonts.plusJakartaSans(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                currencyFormat.format(paymentData['amount']),
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF15803D),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    _buildPaymentDetailRow(
                                      "Payment Date",
                                      paymentData['date'],
                                      Icons.calendar_today,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildPaymentDetailRow(
                                      "Payment Method",
                                      paymentData['method'],
                                      Icons.payment,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildPaymentDetailRow(
                                      "Transaction ID",
                                      paymentData['transactionId'],
                                      Icons.receipt_long,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildPaymentDetailRow(
                                      "Payment ID",
                                      paymentData['paymentId'],
                                      Icons.confirmation_number,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildPaymentDetailRow(
                                      "Status",
                                      paymentData['status'] ?? 'Success',
                                      Icons.check_circle,
                                      valueColor: const Color(0xFF15803D),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // PDF Notice Card
              if (receiptData['emailsSent'] == true)
                Card(
                  elevation: 0,
                  color: const Color(0xFFFEF3C7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFFDE047)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Icon(Icons.picture_as_pdf, color: Color(0xFF92400E), size: 32),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "PDF Receipt Sent",
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF92400E),
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "A watermarked PDF receipt has been sent to all members' email addresses. Please check your inbox.",
                                style: GoogleFonts.plusJakartaSans(
                                  color: const Color(0xFF92400E),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Footer
              Center(
                child: Text(
                  "Thank you for your timely payment!",
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.grey,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    bool isHighlighted = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF64748B)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF64748B),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
                  fontSize: isHighlighted ? 16 : 14,
                  color: valueColor ?? const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentDetailRow(
      String label,
      String value,
      IconData icon, {
        Color? valueColor,
      }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF64748B),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                  color: valueColor ?? const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}