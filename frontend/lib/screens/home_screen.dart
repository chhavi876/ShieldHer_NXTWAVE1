import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../services/api_service.dart';
import '../services/motion_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late stt.SpeechToText _speech;
  final MotionService _motionService = MotionService();
  bool _isListening = false;
  String _transcript = '';
  String _status = 'SAFE';
  double _threatScore = 0;

  // Context signals (real-time)
  bool motion = false;
  String time = 'day';
  String locationType = 'public';

  // Motion detection callback
  void _onMotionChanged(bool detected) {
    if (mounted) {
      setState(() {
        motion = detected;
      });
    }
  }

  // Determine time of day from device clock
  String _getTimeOfDay() {
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour < 18) return 'day';
    if (hour >= 18 && hour < 22) return 'evening';
    return 'night';
  }

  // Determine location type from GPS (optional placeholder)
  String _getLocationType(double lat, double lng) {
    // Simple heuristic: if near known public places, mark as public
    // For demo, keep as 'public' or toggle via UI
    return locationType;
  }

  // Simple UI to toggle location type for testing
  void _toggleLocationType() {
    setState(() {
      if (locationType == 'public') {
        locationType = 'isolated';
      } else if (locationType == 'isolated') {
        locationType = 'home';
      } else {
        locationType = 'public';
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _requestPermissions();
  }

  @override
  void dispose() {
    _motionService.stopMotionDetection();
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    await Permission.microphone.request();
    await Permission.location.request();
  }

  Future<void> _startShieldMode() async {
    setState(() {
      _isListening = true;
      _status = 'INITIALIZING';
      _transcript = '';
      _threatScore = 0;
      motion = false;
      time = _getTimeOfDay(); // set real time
    });

    // Start real motion detection
    _motionService.startMotionDetection(onMotionChanged: _onMotionChanged);

    bool available = await _speech.initialize(
      onError: (val) => print('Speech init error: $val'),
      onStatus: (val) => print('Speech status: $val'),
    );

    if (available) {
      setState(() => _status = 'LISTENING');
      _speech.listen(
        onResult: (result) {
          // Only update transcript internally, don't show on UI yet
          _transcript = result.recognizedWords;
        },
        listenFor: const Duration(seconds: 15),
        cancelOnError: false,
        partialResults: true,
      );

      // stop after 15 seconds
      Future.delayed(const Duration(seconds: 15), _stopAndAnalyze);
    } else {
      setState(() {
        _isListening = false;
        _status = 'MIC UNAVAILABLE';
      });
    }
  }

  Future<void> _stopAndAnalyze() async {
    _speech.stop();
    _motionService.stopMotionDetection();
    setState(() {
      _isListening = false;
      _status = 'ANALYZING';
      _threatScore = 0; // reset before analysis
    });

    if (_transcript.trim().isEmpty) {
      setState(() {
        _status = 'NO SPEECH DETECTED';
        _threatScore = 0;
      });
      return;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      final result = await ApiService.analyze(
          transcript: _transcript,
          motion: motion,
          time: _getTimeOfDay(), // use live time
          locationType: locationType,
          lat: position.latitude,
          lng: position.longitude,
          phone: '+918619718956'); // replace with user contact

      setState(() {
        _threatScore = result['threat_score']?.toDouble() ?? 0;
        _status = _threatScore >= 70 ? 'DANGER' : 'SAFE';
        print('UI updated - Score: $_threatScore, Status: $_status');
      });
    } catch (e) {
      print('Analysis error: $e');
      print('Error type: ${e.runtimeType}');
      setState(() {
        _status = 'ERROR';
        _threatScore = 0;
      });
    }
  }

  void _toggleShield() {
    if (_isListening) {
      _speech.stop();
      _motionService.stopMotionDetection();
      setState(() {
        _isListening = false;
        _status = 'STOPPED';
      });
    } else {
      _startShieldMode();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ShieldHer')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Status: $_status', style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 20),
            Text('Threat Score: $_threatScore', style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _toggleShield,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isListening ? Colors.red : Colors.green,
                minimumSize: const Size(200, 60),
              ),
              child: Text(_isListening ? 'Stop Shield Mode' : 'Start Shield Mode',
                  style: const TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 40),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  _status == 'ANALYZING' || _status == 'LISTENING' || _status == 'INITIALIZING'
                      ? ''
                      : _transcript,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text('Motion: ${motion ? "DETECTED" : "none"}', style: const TextStyle(fontSize: 14)),
            Text('Time: ${_getTimeOfDay()}', style: const TextStyle(fontSize: 14)),
            Text('Location: ${locationType}', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _toggleLocationType,
              child: const Text('Toggle Location Type'),
            ),
          ],
        ),
      ),
    );
  }
}
