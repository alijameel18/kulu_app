import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: SupportScreen(),
  ));
}

// ==========================================
// 1. DATA MODELS
// ==========================================

class FaqItem {
  final String question;
  final String answer;
  FaqItem({required this.question, required this.answer});
}

class ChatMessage {
  final String text;
  final bool isUser;
  ChatMessage({required this.text, required this.isUser});
}

// ==========================================
// 2. SUPPORT SCREEN (With Dynamic Search)
// ==========================================

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  // 💡 Simulating Dynamic Data from an API
  final List<FaqItem> _allFaqs = [
    FaqItem(question: "How do I pay my EMI?", answer: "You can use UPI (GPay/PhonePe), Net Banking, or visit the branch."),
    FaqItem(question: "When is my next due date?", answer: "Check the 'Active Loan' card on your home screen."),
    FaqItem(question: "Can I close my loan early?", answer: "Yes, you can foreclose after 6 months with a 2% penalty."),
    FaqItem(question: "How to update phone number?", answer: "Please contact your Branch Manager to update sensitive details."),
    FaqItem(question: "Why was my payment rejected?", answer: "Ensure you have sufficient balance or check with your bank."),
  ];

  // List to display (filtered)
  List<FaqItem> _foundFaqs = [];

  @override
  void initState() {
    super.initState();
    _foundFaqs = _allFaqs;
  }

  // 🔍 Search Logic
  void _runFilter(String enteredKeyword) {
    List<FaqItem> results = [];
    if (enteredKeyword.isEmpty) {
      results = _allFaqs;
    } else {
      results = _allFaqs
          .where((item) => item.question.toLowerCase().contains(enteredKeyword.toLowerCase()))
          .toList();
    }
    setState(() {
      _foundFaqs = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Slate 100

      // 🔘 Floating "Live Chat" Button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const WebSocketChatScreen()),
          );
        },
        backgroundColor: const Color(0xFF0F172A),
        icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
        label: Text("Live Chat",
            style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold, color: Colors.white)),
      ),

      body: CustomScrollView(
        slivers: [
          // 1. HEADER
          SliverAppBar(
            expandedHeight: 220.0,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF0F172A),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              // 👇 FIX: Added proper navigation pop logic
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
              },
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("How can we help?",
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text("Search for topics or questions...",
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.white60, fontSize: 14)),
                    const SizedBox(height: 20),
                    // Search Input
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 5))
                          ]),
                      child: TextField(
                        onChanged: (value) => _runFilter(value),
                        decoration: InputDecoration(
                          hintText: "e.g. 'Payment' or 'Penalty'",
                          hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey),
                          prefixIcon: const Icon(Icons.search, color: Colors.grey),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),

          // 2. BODY
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Contact Cards
                  Text("Quick Contact",
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A))),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                          child: _buildContactCard(Icons.headset_mic,
                              "Call Support", "Speak to agent", Colors.blue)),
                      const SizedBox(width: 16),
                      Expanded(
                          child: _buildContactCard(Icons.email_outlined,
                              "Email Us", "Response in 24h", Colors.orange)),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // FAQ Section
                  Text("Frequently Asked Questions",
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A))),
                  const SizedBox(height: 16),

                  // Dynamic FAQ List
                  _foundFaqs.isEmpty
                      ? const Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Center(child: Text("No results found")),
                  )
                      : ListView.builder(
                    padding: EdgeInsets.zero,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _foundFaqs.length,
                    itemBuilder: (context, index) {
                      return _buildFAQTile(_foundFaqs[index]);
                    },
                  ),

                  const SizedBox(height: 80), // Space for FAB
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildContactCard(IconData icon, String title, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.grey.shade100,
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(title,
              style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: const Color(0xFF0F172A))),
          const SizedBox(height: 4),
          Text(subtitle,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildFAQTile(FaqItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Theme(
        data: ThemeData().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          title: Text(item.question,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF0F172A))),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(item.answer,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: const Color(0xFF64748B),
                      height: 1.4)),
            )
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 3. WEBSOCKET CHAT SCREEN
// ==========================================

class WebSocketChatScreen extends StatefulWidget {
  const WebSocketChatScreen({super.key});

  @override
  State<WebSocketChatScreen> createState() => _WebSocketChatScreenState();
}

class _WebSocketChatScreenState extends State<WebSocketChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  WebSocketChannel? channel;

  final List<ChatMessage> _messages = [];
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _connectSocket();
  }

  void _connectSocket() {
    try {
      // 🔌 Connecting to public Echo server
      channel = WebSocketChannel.connect(Uri.parse('wss://echo.websocket.org'));

      setState(() => _isConnected = true);

      channel!.stream.listen(
            (data) {
          setState(() {
            _messages.add(ChatMessage(text: data.toString(), isUser: false));
          });
          _scrollToBottom();
        },
        onError: (error) {
          setState(() => _isConnected = false);
        },
        onDone: () {
          setState(() => _isConnected = false);
        },
      );
    } catch (e) {
      setState(() => _isConnected = false);
    }
  }

  void _sendMessage() {
    if (_controller.text.isNotEmpty) {
      String textToSend = _controller.text;

      if (_isConnected && channel != null) {
        channel!.sink.add(textToSend);
      }

      setState(() {
        _messages.add(ChatMessage(text: textToSend, isUser: true));
      });

      _controller.clear();
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    if (channel != null) {
      channel!.sink.close();
    }
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Live Agent", style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 18)),
            Row(
              children: [
                Icon(Icons.circle, size: 8, color: _isConnected ? Colors.greenAccent : Colors.red),
                const SizedBox(width: 6),
                Text(_isConnected ? "Online" : "Connecting...",
                    style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 12)),
              ],
            )
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          // 👇 FIX: This was already working, but ensured it pops safely
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // 📜 Message List
          Expanded(
            child: _messages.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey.withOpacity(0.5)),
                  const SizedBox(height: 10),
                  Text("Start chatting with us!", style: GoogleFonts.plusJakartaSans(color: Colors.grey)),
                ],
              ),
            )
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(20),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return Align(
                  alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: msg.isUser ? const Color(0xFF0F172A) : Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(12),
                        topRight: const Radius.circular(12),
                        bottomLeft: msg.isUser ? const Radius.circular(12) : Radius.zero,
                        bottomRight: msg.isUser ? Radius.zero : const Radius.circular(12),
                      ),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
                    ),
                    child: Text(
                      msg.text,
                      style: GoogleFonts.plusJakartaSans(
                          color: msg.isUser ? Colors.white : const Color(0xFF0F172A),
                          height: 1.4
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // ⌨️ Input Area
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _controller,
                      decoration: InputDecoration(
                        hintText: "Type your message...",
                        hintStyle: GoogleFonts.plusJakartaSans(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _sendMessage,
                  child: CircleAvatar(
                    backgroundColor: const Color(0xFF0F172A),
                    child: const Icon(Icons.send, color: Colors.white, size: 18),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}