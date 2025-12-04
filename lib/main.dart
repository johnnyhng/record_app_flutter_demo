import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Record App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const MyHomePage(title: 'Record App Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  StreamSubscription<RecordState>? _recordSub;
  RecordState _recordState = RecordState.stop;
  StreamSubscription<Amplitude>? _amplitudeSub;
  Amplitude? _amplitude;
  String? _filePath;
  List<double> _waveform = [];

  @override
  void initState() {
    _recordSub = _audioRecorder.onStateChanged().listen((recordState) {
      setState(() => _recordState = recordState);
    });

    _amplitudeSub = _audioRecorder
        .onAmplitudeChanged(const Duration(milliseconds: 100))
        .listen((amp) => setState(() => _amplitude = amp));
    super.initState();
  }

  @override
  void dispose() {
    _recordSub?.cancel();
    _amplitudeSub?.cancel();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        _filePath = '${dir.path}/recording.wav';
        await _audioRecorder.start(const RecordConfig(encoder: AudioEncoder.wav), path: _filePath!);
        setState(() {
          _waveform.clear();
        });
      }
    } catch (e) {
      print(e);
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _audioRecorder.stop();
    } catch (e) {
      print(e);
    }
  }

  Future<void> _playRecording() async {
    try {
      if (_filePath != null) {
        await _audioPlayer.play(DeviceFileSource(_filePath!));
      }
    } catch (e) {
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_amplitude != null && _recordState == RecordState.record) {
      _waveform.add(_amplitude!.current);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (_recordState == RecordState.record)
              CustomPaint(
                size: Size(MediaQuery.of(context).size.width, 200.0),
                painter: WaveformPainter(_waveform),
              ),
            const SizedBox(height: 20),
            Text(
              _recordState == RecordState.record ? 'Recording in progress...' : 'Press the button to start recording',
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: _recordState == RecordState.record ? _stopRecording : _startRecording,
                  child: Text(_recordState == RecordState.record ? 'Stop' : 'Record'),
                ),
                const SizedBox(width: 20),
                ElevatedButton(
                  onPressed: _playRecording,
                  child: const Text('Play'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class WaveformPainter extends CustomPainter {
  final List<double> waveform;

  WaveformPainter(this.waveform);

  @override
  void paint(Canvas canvas, Size size) {
    if (waveform.isEmpty) return;

    final paint = Paint()
      ..color = Colors.blue
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(0, size.height / 2);

    for (int i = 0; i < waveform.length; i++) {
      final x = (i / (waveform.length - 1)) * size.width;
      final y = size.height / 2 - (waveform[i] / 30) * size.height / 2; // Normalize and scale
      path.lineTo(x, y);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true;
  }
}