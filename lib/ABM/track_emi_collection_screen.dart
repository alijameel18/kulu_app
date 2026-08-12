import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TrackEMICollectionScreen extends StatefulWidget {
  const TrackEMICollectionScreen({Key? key}) : super(key: key);

  @override
  _TrackEMICollectionScreenState createState() => _TrackEMICollectionScreenState();
}

class _TrackEMICollectionScreenState extends State<TrackEMICollectionScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Mock Data: Officer Performance
  final List<Map<String, dynamic>> _officerProgress = [
    {'name': 'Ravi Kumar', 'route': 'Sector 4', 'collected': 25000, 'target': 30000, 'image': 'https://i.pravatar.cc/150?img=11'},
    {'name': 'Sunita Meena', 'route': 'Village Rampur', 'collected': 12000, 'target': 28000, 'image': 'https://i.pravatar.cc/150?img=5'},
    {'name': 'Amit Sharma', 'route': 'Industrial Area', 'collected': 38000, 'target': 40000, 'image': 'https://i.pravatar.cc/150?img=3'},
  ];

  // Mock Data: Individual Member Status
  final List<Map<String, dynamic>> _memberStatus = [
    {'name': 'Kavita Verma', 'amount': '₹ 2,500', 'status': 'Paid', 'time': '10:45 AM', 'fo': 'Ravi K.'},
    {'name': 'Rajesh Kumar', 'amount': '₹ 1,800', 'status': 'Pending', 'time': '-', 'fo': 'Sunita M.'},
    {'name': 'Priya Singh', 'amount': '₹ 3,200', 'status': 'Paid', 'time': '11:15 AM', 'fo': 'Amit S.'},
    {'name': 'Anil Das', 'amount': '₹ 2,000', 'status': 'Pending', 'time': '-', 'fo': 'Ravi K.'},
    {'name': 'Meera Devi', 'amount': '₹ 1,500', 'status': 'Overdue', 'time': 'Yesterday', 'fo': 'Sunita M.'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Slate 50
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "EMI Collection Live",
          style: GoogleFonts.plusJakartaSans(
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF0D9488), // Teal
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF0D9488),
          indicatorWeight: 3,
          labelStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: "By Officer"),
            Tab(text: "Member List"),
          ],
        ),
      ),
      body: Column(
        children: [
          // 1. HERO METRIC (Sticky Top)
          _buildHeroMetric(),

          // 2. TAB CONTENT
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOfficerTab(),
                _buildMemberTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- TOP HERO SECTION ---
  Widget _buildHeroMetric() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Row(
        children: [
          SizedBox(
            height: 70, width: 70,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CircularProgressIndicator(
                  value: 0.76, // 75k / 98k
                  backgroundColor: Color(0xFFF1F5F9),
                  valueColor: AlwaysStoppedAnimation(Color(0xFF0D9488)),
                  strokeWidth: 8,
                ),
                Center(child: Text("76%", style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 16, color: const Color(0xFF0F172A))))
              ],
            ),
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Total Collected Today", style: GoogleFonts.plusJakartaSans(color: Colors.grey, fontSize: 12)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("₹ 75,000", style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                  const SizedBox(width: 8),
                  Text("/ ₹ 98,000", style: GoogleFonts.plusJakartaSans(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          )
        ],
      ),
    );
  }

  // --- TAB 1: OFFICER PERFORMANCE ---
  Widget _buildOfficerTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _officerProgress.length,
      itemBuilder: (context, index) {
        final data = _officerProgress[index];
        double progress = data['collected'] / data['target'];
        bool isLow = progress < 0.5;

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(backgroundImage: NetworkImage(data['image'])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(data['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                        Text(data['route'], style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: isLow ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDFA),
                        borderRadius: BorderRadius.circular(8)
                    ),
                    child: Text(
                      "${(progress * 100).toInt()}% Done",
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: isLow ? Colors.red : Colors.teal),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 12),
              // Progress Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("₹ ${data['collected']}", style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))),
                  Text("Target: ₹ ${data['target']}", style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.grey)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFF1F5F9),
                  valueColor: AlwaysStoppedAnimation(isLow ? Colors.orange : const Color(0xFF0D9488)),
                ),
              ),
              if(isLow) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_active_outlined, size: 16),
                    label: const Text("Nudge Officer"),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        side: const BorderSide(color: Colors.orange),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                    ),
                  ),
                )
              ]
            ],
          ),
        );
      },
    );
  }

  // --- TAB 2: MEMBER LIST ---
  Widget _buildMemberTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: _memberStatus.length,
      itemBuilder: (context, index) {
        final member = _memberStatus[index];
        String status = member['status'];
        Color statusColor;
        IconData statusIcon;

        if (status == 'Paid') {
          statusColor = Colors.green;
          statusIcon = Icons.check_circle;
        } else if (status == 'Pending') {
          statusColor = Colors.orange;
          statusIcon = Icons.access_time_filled;
        } else {
          statusColor = Colors.red;
          statusIcon = Icons.warning_rounded;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border(left: BorderSide(color: statusColor, width: 4)),
            boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: Text(member['name'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0F172A))),
            subtitle: Text("FO: ${member['fo']}", style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.grey)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(member['amount'], style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: const Color(0xFF0F172A))),
                    Text(status == 'Paid' ? member['time'] : status, style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                  ],
                ),
                const SizedBox(width: 12),
                if (status != 'Paid')
                  InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Calling Member...")));
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: statusColor.withOpacity(0.1), shape: BoxShape.circle),
                      child: Icon(Icons.call, color: statusColor, size: 18),
                    ),
                  )
                else
                  Icon(Icons.check_circle_outline, color: Colors.green.shade200)
              ],
            ),
          ),
        );
      },
    );
  }
}