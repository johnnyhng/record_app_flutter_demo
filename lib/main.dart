import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record_app/widgets/waveform_display.dart';
import 'package:wav/wav.dart';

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
  StreamSubscription<List<int>>? _audioStreamSubscription;
  String? _filePath;
  List<double> _waveformSamples = [];
  List<int> _audioBuffer = [];

  @override
  void initState() {
    _recordSub = _audioRecorder.onStateChanged().listen((recordState) {
      setState(() => _recordState = recordState);
    });
    super.initState();
  }

  @override
  void dispose() {
    _recordSub?.cancel();
    _audioStreamSubscription?.cancel();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final dir = await getApplicationDocumentsDirectory();
        _filePath = '${dir.path}/recording.wav';
        _audioBuffer = [];

        final stream = await _audioRecorder.startStream(const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ));

        _audioStreamSubscription = stream.listen((data) {
          _audioBuffer.addAll(data);
          
          final samples = <double>[];
          for (var i = 0; i < data.length; i += 2) {
            var sample = (data[i + 1] << 8) | data[i];
            if (sample > 32767) sample -= 65536;
            samples.add(sample / 32768.0);
          }
          setState(() {
            _waveformSamples = samples;
          });
        });
      }
    } catch (e) {
      print(e);
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _audioRecorder.stop();
      await _audioStreamSubscription?.cancel();

      if (_filePath != null && _audioBuffer.isNotEmpty) {
        final samples = <double>[];
        for (var i = 0; i < _audioBuffer.length; i += 2) {
          var sample = (_audioBuffer[i + 1] << 8) | _audioBuffer[i];
          if (sample > 32767) sample -= 65536;
          samples.add(sample / 32768.0);
        }
        
        final wavData = [Float64List.fromList(samples)];
        final wav = Wav(wavData, 16000, WavFormat.pcm16bit);
        await wav.writeFile(_filePath!);
      }

      setState(() {
        _waveformSamples = [];
      });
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              height: 200.0,
              width: double.infinity,
              child: WaveformDisplay(samples: _waveformSamples),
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