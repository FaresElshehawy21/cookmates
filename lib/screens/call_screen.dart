import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../config/secrets.dart';

/// BONUS: real-time 1-to-1 video/audio calling inside the app (Agora RTC SDK).
/// For the demo, all users join one shared channel, so pressing the camera
/// icon on either side puts them in the same call room.
class CallScreen extends StatefulWidget {
  final String channel;
  const CallScreen({super.key, required this.channel});
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  // A temporary token is tied to one channel name, so all calls use this room.
  static const String _room = 'cookmates';

  RtcEngine? _engine;
  int? _remoteUid;
  bool _joined = false;
  bool _muted = false;
  bool _cameraOff = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Camera + microphone runtime permissions are required before starting.
    final status = await [Permission.camera, Permission.microphone].request();
    if (status.values.any((s) => !s.isGranted)) {
      setState(() => _error = 'Camera and microphone permissions are required for calls.');
      return;
    }
    try {
      final engine = createAgoraRtcEngine();
      await engine.initialize(const RtcEngineContext(
        appId: Secrets.agoraAppId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));
      engine.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (conn, elapsed) => setState(() => _joined = true),
        onUserJoined: (conn, uid, elapsed) => setState(() => _remoteUid = uid),
        onUserOffline: (conn, uid, reason) => setState(() => _remoteUid = null),
        onError: (err, msg) => setState(() => _error = 'Call error: ${err.name} $msg'),
      ));
      await engine.enableVideo();
      await engine.startPreview();
      // Temporary token from Agora Console; it only works for the channel in _room.
      await engine.joinChannel(
        token: kReleaseMode ? Secrets.agoraToken2 : Secrets.agoraToken1,
        channelId: _room,
        uid: kReleaseMode ? 2 : 1, // debug (emulator) = 1, release APK (phone) = 2
        options: const ChannelMediaOptions(clientRoleType: ClientRoleType.clientRoleBroadcaster),
      );
      _engine = engine;
    } catch (e) {
      setState(() => _error = 'Could not start the call: $e');
    }
  }

  @override
  void dispose() {
    // Always release the camera/mic when leaving.
    _engine?.leaveChannel();
    _engine?.release();
    super.dispose();
  }

  Widget _remoteView() {
    if (_remoteUid == null || _engine == null) {
      return Center(child: Text(_joined ? 'Waiting for the other chef to join…' : 'Connecting…', style: const TextStyle(color: Colors.white)));
    }
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: _engine!,
        canvas: VideoCanvas(uid: _remoteUid),
        connection: const RtcConnection(channelId: _room),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center))));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(child: _remoteView()),
        // Small self-preview in the corner.
        if (_engine != null && !_cameraOff)
          Positioned(
            top: 48, right: 16, width: 110, height: 160,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AgoraVideoView(controller: VideoViewController(rtcEngine: _engine!, canvas: const VideoCanvas(uid: 0))),
            ),
          ),
        Positioned(
          bottom: 40, left: 0, right: 0,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            IconButton.filledTonal(
              icon: Icon(_muted ? Icons.mic_off : Icons.mic),
              onPressed: () {
                setState(() => _muted = !_muted);
                _engine?.muteLocalAudioStream(_muted);
              },
            ),
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.red),
              icon: const Icon(Icons.call_end),
              onPressed: () => Navigator.pop(context),
            ),
            IconButton.filledTonal(
              icon: Icon(_cameraOff ? Icons.videocam_off : Icons.videocam),
              onPressed: () {
                setState(() => _cameraOff = !_cameraOff);
                _engine?.muteLocalVideoStream(_cameraOff);
              },
            ),
          ]),
        ),
      ]),
    );
  }
}
