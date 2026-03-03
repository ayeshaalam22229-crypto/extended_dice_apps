import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProfessionalDiceApp());
}

class ProfessionalDiceApp extends StatelessWidget {
  const ProfessionalDiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "Ayesha's Dice Rolling App",
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.pinkAccent,
        brightness: Brightness.dark,
      ),
      home: const DiceDashboard(),
    );
  }
}

class DiceDashboard extends StatefulWidget {
  const DiceDashboard({super.key});

  @override
  State<DiceDashboard> createState() => _DiceDashboardState();
}

class _DiceDashboardState extends State<DiceDashboard> with TickerProviderStateMixin {
  int leftDice = 1;
  int rightDice = 1;
  bool isDoubleMode = false;
  List<int> rollHistory = [];
  int totalRolls = 0;
  int sumOfRolls = 0;
  String statusMessage = "Tap 'ROLL NOW' to start!";
  bool hasRolledOnce = false;

  late AnimationController _rollController;
  late AnimationController _pulseController;
  late AnimationController _messageController;

  late Animation<double> _rotationAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _messageFadeAnimation;

  @override
  void initState() {
    super.initState();

    // Roll Animation (Spin & Scale)
    _rollController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _rotationAnimation = Tween<double>(begin: 0, end: 4 * pi).animate(
      CurvedAnimation(parent: _rollController, curve: Curves.easeInOutBack),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _rollController, curve: Curves.easeInOut));

    // Button Pulse
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _messageController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _messageFadeAnimation = CurvedAnimation(parent: _messageController, curve: Curves.easeIn);
    _messageController.forward();
  }

  @override
  void dispose() {
    _rollController.dispose();
    _pulseController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void performRoll() {
    if (_rollController.isAnimating) return;

    HapticFeedback.heavyImpact();
    _messageController.reverse();

    _rollController.forward(from: 0.0).then((_) {
      setState(() {
        leftDice = Random().nextInt(6) + 1;
        rightDice = Random().nextInt(6) + 1;
        hasRolledOnce = true;

        int currentTotal = isDoubleMode ? (leftDice + rightDice) : leftDice;
        rollHistory.insert(0, currentTotal);
        if (rollHistory.length > 20) rollHistory.removeLast();

        totalRolls++;
        sumOfRolls += currentTotal;

        // Update Message
        if (isDoubleMode) {
          statusMessage = leftDice == rightDice ? "DOUBLE ${leftDice}s! 💖" : "Total: ${leftDice + rightDice}";
        } else {
          statusMessage = leftDice == 6 ? "Perfect 6! ✨" : "You got a $leftDice";
        }
        _messageController.forward();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF301934),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4A148C), Color(0xFF880E4F)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildStatsBar(),
              const SizedBox(height: 30),

              FadeTransition(
                opacity: _messageFadeAnimation,
                child: Text(
                  statusMessage,
                  style: const TextStyle(color: Color(0xFFFFB7D5), fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),

              const Spacer(),
              _buildDiceArea(),
              const Spacer(),

              _buildControls(),
              _buildHistoryPreview(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("AYESHA'S DICE", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          IconButton(
            onPressed: () => setState(() { rollHistory.clear(); totalRolls = 0; sumOfRolls = 0; }),
            icon: const Icon(Icons.refresh, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar() {
    double average = totalRolls == 0 ? 0 : sumOfRolls / totalRolls;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _statItem('ROLLS', totalRolls.toString()),
        _statItem('AVERAGE', average.toStringAsFixed(1)),
      ],
    );
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildDiceArea() {
    return AnimatedBuilder(
      animation: _rollController,
      builder: (context, child) {
        return Transform.rotate(
          angle: _rotationAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _diceCard(leftDice),
                if (isDoubleMode) ...[const SizedBox(width: 25), _diceCard(rightDice)],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _diceCard(int value) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Image.asset('assets/images/$value.png', height: 140, width: 140),
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Single', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w500)),
              Switch(
                value: isDoubleMode, 
                onChanged: (v) => setState(() => isDoubleMode = v),
                activeColor: Colors.pinkAccent,
              ),
              const Text('Double', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 10),
          ScaleTransition(
            scale: _pulseAnimation,
            child: ElevatedButton(
              onPressed: performRoll,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.pinkAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 65),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                elevation: 8,
              ),
              child: const Text('ROLL NOW', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryPreview() {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: rollHistory.length,
        itemBuilder: (context, index) => Container(
          width: 55,
          margin: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15), 
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white24),
          ),
          child: Center(
            child: Text(
              '${rollHistory[index]}', 
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)
            )
          ),
        ),
      ),
    );
  }
}
