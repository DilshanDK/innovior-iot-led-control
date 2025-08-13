// ignore_for_file: deprecated_member_use, library_private_types_in_public_api

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LED Control App',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: const LedControlScreen(),
    );
  }
}

class LedControlScreen extends StatefulWidget {
  const LedControlScreen({super.key});

  @override
  State<LedControlScreen> createState() => _LedControlScreenState();
}

class _LedControlScreenState extends State<LedControlScreen> with TickerProviderStateMixin {
  final TextEditingController _ipController = TextEditingController();
  String _baseUrl = '';
  bool _isConnected = false;
  bool _isLedOn = false;
  bool _isLoading = false;
  late AnimationController _bulbAnimationController;
  late Animation<Color?> _bulbColorAnimation;
  late Animation<double> _bulbScaleAnimation;
  late Animation<double> _glowAnimation;
  late AnimationController _buttonAnimationController;

  @override
  void initState() {
    super.initState();
    _loadSavedIp();

    // Bulb animation controller
    _bulbAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _bulbColorAnimation = ColorTween(
      begin: Colors.grey[300],
      end: Colors.yellow[400],
    ).animate(CurvedAnimation(
      parent: _bulbAnimationController,
      curve: Curves.easeInOut,
    ));
    _bulbScaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(CurvedAnimation(
      parent: _bulbAnimationController,
      curve: Curves.elasticOut,
    ));
    _glowAnimation = Tween<double>(begin: 0.0, end: 20.0).animate(CurvedAnimation(
      parent: _bulbAnimationController,
      curve: Curves.easeInOut,
    ));

    // Button animation controller
    _buttonAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  Future<void> _loadSavedIp() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIp = prefs.getString('saved_ip');
    if (savedIp != null && savedIp.isNotEmpty) {
      setState(() {
        _ipController.text = savedIp;
      });
    }
  }

  Future<void> _saveIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_ip', ip);
  }

  @override
  void dispose() {
    _ipController.dispose();
    _bulbAnimationController.dispose();
    _buttonAnimationController.dispose();
    super.dispose();
  }

  bool _validateIp(String ip) {
    final ipRegex = RegExp(r'^(?:[0-9]{1,3}\.){3}[0-9]{1,3}$');
    return ipRegex.hasMatch(ip);
  }

  Future<void> _connect() async {
    final ip = _ipController.text.trim();
    if (ip.isEmpty || !_validateIp(ip)) {
      _showSnackBar('Please enter a valid IP address (e.g., 192.168.1.100)');
      return;
    }
    setState(() {
      _isLoading = true;
    });
    await _saveIp(ip);
    await Future.delayed(const Duration(milliseconds: 800)); // Simulate connection
    try {
      final response = await http.get(Uri.parse('http://$ip')).timeout(const Duration(seconds: 3));
      if (response.statusCode == 200 || response.statusCode == 404) {
        setState(() {
          _baseUrl = 'http://$ip';
          _isConnected = true;
          _isLoading = false;
        });
        _showSnackBar('Connected to $ip');
      } else {
        setState(() {
          _isLoading = false;
        });
        _showSnackBar('Failed to connect: Server responded with ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Connection error: $e');
    }
  }

  void _disconnect() {
    setState(() {
      _baseUrl = '';
      _isConnected = false;
      _isLedOn = false;
      _bulbAnimationController.reverse();
    });
    _showSnackBar('Disconnected');
  }

  Future<void> _toggleLed(bool turnOn) async {
    if (!_isConnected || _isLoading) return;

    setState(() {
      _isLoading = true;
    });
    final endpoint = turnOn ? '/LEDON' : '/LEDOFF';
    try {
      final response = await http.get(Uri.parse('$_baseUrl$endpoint')).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        setState(() {
          _isLedOn = turnOn;
          _isLoading = false;
        });
        if (turnOn) {
          _bulbAnimationController.forward();
        } else {
          _bulbAnimationController.reverse();
        }
        _showSnackBar(turnOn ? 'LED Turned ON' : 'LED Turned OFF');
      } else {
        setState(() {
          _isLoading = false;
        });
        _showSnackBar('Failed to toggle LED: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showSnackBar('Error: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontWeight: FontWeight.w500)),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: Colors.blueGrey[800],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.blue[100]!, Colors.blue[300]!],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text(
            'LED Control',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          backgroundColor: Colors.blue[800],
          elevation: 0,
          centerTitle: true,
        ),
        body: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: _isConnected
                    ? _buildControlPanel()
                    : _buildConnectionPanel(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConnectionPanel() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Connect to ESP8266',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _ipController,
              decoration: InputDecoration(
                labelText: 'IP Address',
                hintText: 'e.g., 192.168.1.100',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.network_wifi, color: Colors.blue),
                filled: true,
                fillColor: Colors.white,
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            _isLoading
                ? const CircularProgressIndicator(color: Colors.blue)
                : NeumorphicButton(
                    onPressed: _connect,
                    label: 'Connect',
                    icon: Icons.link,
                    color: Colors.blue,
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlPanel() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Connected: ${_baseUrl.replaceFirst('http://', '')}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.blueGrey),
            ),
            const SizedBox(height: 32),
            AnimatedBuilder(
              animation: _bulbAnimationController,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _isLedOn ? Colors.yellow.withOpacity(0.5) : Colors.transparent,
                        blurRadius: _glowAnimation.value,
                        spreadRadius: _glowAnimation.value / 2,
                      ),
                    ],
                  ),
                  child: Transform.scale(
                    scale: _bulbScaleAnimation.value,
                    child: Icon(
                      Icons.lightbulb,
                      size: 150,
                      color: _bulbColorAnimation.value,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Text(
              'LED is ${_isLedOn ? 'ON' : 'OFF'}',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _isLedOn ? Colors.green[700] : Colors.red[700],
              ),
            ),
            const SizedBox(height: 32),
            _isLoading
                ? const CircularProgressIndicator(color: Colors.blue)
                : Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          NeumorphicButton(
                            onPressed: () => _toggleLed(true),
                            label: 'Turn ON',
                            icon: Icons.power_settings_new,
                            color: Colors.green[600]!,
                          ),
                          NeumorphicButton(
                            onPressed: () => _toggleLed(false),
                            label: 'Turn OFF',
                            icon: Icons.power_settings_new,
                            color: Colors.red[600]!,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      NeumorphicButton(
                        onPressed: _disconnect,
                        label: 'Disconnect',
                        icon: Icons.link_off,
                        color: Colors.blueGrey[600]!,
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}

class NeumorphicButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String label;
  final IconData icon;
  final Color color;

  const NeumorphicButton({
    super.key,
    required this.onPressed,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  _NeumorphicButtonState createState() => _NeumorphicButtonState();
}

class _NeumorphicButtonState extends State<NeumorphicButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
    widget.onPressed();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey[400]!,
                    offset: const Offset(4, 4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                  BoxShadow(
                    color: Colors.white,
                    offset: const Offset(-4, -4),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Material(
                color: widget.color,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: null, // Handled by GestureDetector
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, color: Colors.white, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          widget.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}