import 'package:flutter/material.dart';

import '../View/permission_guard.dart';

class FinancialAccessScreen extends StatelessWidget {
  const FinancialAccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Access'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 1. Approve Loans (Protected with PermissionGuard)
            PermissionGuard(
              permissionKey: 'approve_loans',
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: const Text('Approve Loans'),
                  subtitle: const Text('Review and approve loan applications'),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => _navigateToApproveLoans(context),
                ),
              ),
              fallbackChild: _buildDisabledCard(
                'Approve Loans',
                'Review and approve loan applications',
                Icons.check_circle,
              ),
            ),

            const SizedBox(height: 16),

            // 2. Disburse Funds (Protected with PermissionGuard)
            PermissionGuard(
              permissionKey: 'disburse_funds',
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.money, color: Colors.blue),
                  title: const Text('Disburse Funds'),
                  subtitle: const Text('Release funds for approved loans'),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => _navigateToDisburseFunds(context),
                ),
              ),
              fallbackChild: _buildDisabledCard(
                'Disburse Funds',
                'Release funds for approved loans',
                Icons.money,
              ),
            ),

            const SizedBox(height: 16),

            // 3. View Ledger (Protected with PermissionGuard)
            PermissionGuard(
              permissionKey: 'view_ledger',
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.book, color: Colors.purple),
                  title: const Text('View Ledger'),
                  subtitle: const Text('Access transaction records'),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () => _navigateToViewLedger(context),
                ),
              ),
              fallbackChild: _buildDisabledCard(
                'View Ledger',
                'Access transaction records',
                Icons.book,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method for disabled cards
  Widget _buildDisabledCard(String title, String subtitle, IconData icon) {
    return Opacity(
      opacity: 0.5,
      child: Card(
        color: Colors.grey[100],
        child: ListTile(
          leading: Icon(icon, color: Colors.grey[400]),
          title: Text(title, style: TextStyle(color: Colors.grey[600])),
          subtitle: Text(subtitle, style: TextStyle(color: Colors.grey[500])),
          trailing: const Icon(Icons.lock_outline, color: Colors.grey),
          enabled: false,
        ),
      ),
    );
  }

  // Navigation methods
  void _navigateToApproveLoans(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ApproveLoansScreen(),
      ),
    );
  }

  void _navigateToDisburseFunds(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const DisburseFundsScreen(),
      ),
    );
  }

  void _navigateToViewLedger(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ViewLedgerScreen(),
      ),
    );
  }
}

// Individual financial screens
class ApproveLoansScreen extends StatelessWidget {
  const ApproveLoansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Approve Loans')),
      body: const Center(child: Text('Loan Approval Interface')),
    );
  }
}

class DisburseFundsScreen extends StatelessWidget {
  const DisburseFundsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Disburse Funds')),
      body: const Center(child: Text('Fund Disbursement Interface')),
    );
  }
}

class ViewLedgerScreen extends StatelessWidget {
  const ViewLedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('View Ledger')),
      body: const Center(child: Text('Financial Ledger Interface')),
    );
  }
}