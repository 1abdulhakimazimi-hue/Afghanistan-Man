import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CallPage extends StatefulWidget {
  final String conversationId;
  final String remoteUserId;
  final String title;
  final bool video;
  final Map<String, dynamic>? incomingOffer;

  const CallPage({
    super.key,
    required this.conversationId,
    required this.remoteUserId,
    required this.title,
    required this.video,
    this.incomingOffer,
  });

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  final _db = Supabase.instance.client;
  final _localRenderer = RTCVideoRenderer();
  final _remoteRenderer = RTCVideoRenderer();
  RTCPeerConnection? _peer;
  MediaStream? _localStream;
  StreamSubscription<List<Map<String, dynamic>>>? _signals;
  final List<RTCIceCandidate> _pendingIce = [];
  final Set<String> _handled = {};
  bool _ready = false;
  late final String _callId = widget.incomingOffer?['call_id']?.toString() ?? _makeUuid();
  bool _muted = false;
  bool _cameraOff = false;
  bool _finished = false;
  String _status = 'در حال وصل شدن...';

  @override
  void initState() {
    super.initState();
    _start();
  }

  String _makeUuid() {
    final random = Random.secure();
    final b = List<int>.generate(16, (_) => random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0,8)}-${h.substring(8,12)}-${h.substring(12,16)}-${h.substring(16,20)}-${h.substring(20)}';
  }

  List<Map<String, dynamic>> _iceServers() {
    final servers = <Map<String, dynamic>>[
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ];
    const turnUrl = String.fromEnvironment('TURN_URL');
    const turnUser = String.fromEnvironment('TURN_USERNAME');
    const turnPassword = String.fromEnvironment('TURN_PASSWORD');
    if (turnUrl.isNotEmpty && turnUser.isNotEmpty && turnPassword.isNotEmpty) {
      servers.add({'urls': turnUrl, 'username': turnUser, 'credential': turnPassword});
    }
    return servers;
  }

  Future<void> _start() async {
    try {
      await _localRenderer.initialize();
      await _remoteRenderer.initialize();
      _peer = await createPeerConnection({
        'sdpSemantics': 'unified-plan',
        'iceServers': _iceServers(),
      });

      _peer!.onIceCandidate = (candidate) {
        if (candidate.candidate != null) {
          unawaited(_sendSignal('ice', candidate.toMap()));
        }
      };
      _peer!.onTrack = (event) {
        if (event.streams.isNotEmpty) {
          _remoteRenderer.srcObject = event.streams.first;
          if (mounted) setState(() => _status = 'تماس وصل شد');
        }
      };
      _peer!.onConnectionState = (state) {
        if (!mounted) return;
        setState(() {
          if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
            _status = 'تماس وصل شد';
          } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
            _status = 'اتصال ناموفق شد؛ شبکه را بررسی کن.';
          } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
            _status = 'اتصال قطع شد...';
          }
        });
      };

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': widget.video
            ? {
                'facingMode': 'user',
                'width': {'ideal': 1280},
                'height': {'ideal': 720},
                'frameRate': {'ideal': 30},
              }
            : false,
      });
      _localRenderer.srcObject = _localStream;
      for (final track in _localStream!.getTracks()) {
        await _peer!.addTrack(track, _localStream!);
      }

      _listenForSignals();

      if (widget.incomingOffer != null) {
        final payload = Map<String, dynamic>.from(widget.incomingOffer!['payload'] as Map);
        await _peer!.setRemoteDescription(
          RTCSessionDescription(payload['sdp'] as String, payload['type'] as String),
        );
        await _flushIce();
        final answer = await _peer!.createAnswer();
        await _peer!.setLocalDescription(answer);
        await _sendSignal('answer', {'sdp': answer.sdp, 'type': answer.type});
        if (mounted) setState(() => _status = 'در انتظار پاسخ شبکه...');
      } else {
        final offer = await _peer!.createOffer();
        await _peer!.setLocalDescription(offer);
        await _sendSignal('offer', {
          'sdp': offer.sdp,
          'type': offer.type,
          'video': widget.video,
        });
      }
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _status = 'آغاز تماس ناموفق بود: $e');
    }
  }

  void _listenForSignals() {
    final me = _db.auth.currentUser?.id;
    if (me == null) return;
    _signals = _db
        .from('call_signals')
        .stream(primaryKey: ['id'])
        .eq('call_id', _callId)
        .listen((rows) async {
      for (final row in rows) {
        final id = row['id'].toString();
        if (!_handled.add(id) || row['sender_id'] == me || row['recipient_id'] != me) continue;
        await _handleSignal(row);
      }
    });
  }

  Future<void> _handleSignal(Map<String, dynamic> row) async {
    final peer = _peer;
    if (peer == null || _finished) return;
    final type = row['event_type'];
    final payload = Map<String, dynamic>.from(row['payload'] as Map? ?? {});
    try {
      if (type == 'answer') {
        await peer.setRemoteDescription(
          RTCSessionDescription(payload['sdp'] as String, payload['type'] as String),
        );
        await _flushIce();
        if (mounted) setState(() => _status = 'پاسخ دریافت شد؛ در حال وصل شدن...');
      } else if (type == 'ice') {
        final candidate = RTCIceCandidate(
          payload['candidate'] as String?,
          payload['sdpMid'] as String?,
          payload['sdpMLineIndex'] as int?,
        );
        if (await peer.getRemoteDescription() != null) {
          await peer.addCandidate(candidate);
        } else {
          _pendingIce.add(candidate);
        }
      } else if (type == 'hangup' || type == 'reject') {
        if (mounted) {
          setState(() => _status = type == 'reject' ? 'تماس رد شد.' : 'تماس پایان یافت.');
          await Future<void>.delayed(const Duration(milliseconds: 600));
          if (mounted) Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _status = 'خطا در اتصال تماس: $e');
    }
  }

  Future<void> _flushIce() async {
    final peer = _peer;
    if (peer == null) return;
    for (final candidate in _pendingIce) {
      await peer.addCandidate(candidate);
    }
    _pendingIce.clear();
  }

  Future<void> _sendSignal(String type, Map<String, dynamic> payload) async {
    final me = _db.auth.currentUser?.id;
    if (me == null) return;
    await _db.from('call_signals').insert({
      'conversation_id': widget.conversationId,
      'call_id': _callId,
      'sender_id': me,
      'recipient_id': widget.remoteUserId,
      'event_type': type,
      'payload': payload,
    });
  }

  void _toggleMute() {
    final tracks = _localStream?.getAudioTracks() ?? [];
    for (final track in tracks) {
      track.enabled = _muted;
    }
    setState(() => _muted = !_muted);
  }

  void _toggleCamera() {
    final tracks = _localStream?.getVideoTracks() ?? [];
    for (final track in tracks) {
      track.enabled = _cameraOff;
    }
    setState(() => _cameraOff = !_cameraOff);
  }

  Future<void> _hangup() async {
    if (_finished) return;
    _finished = true;
    try {
      await _sendSignal('hangup', {});
    } catch (_) {}
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _signals?.cancel();
    _localStream?.getTracks().forEach((track) => track.stop());
    _localStream?.dispose();
    _peer?.close();
    _localRenderer.srcObject = null;
    _remoteRenderer.srcObject = null;
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF081827),
      appBar: AppBar(
        backgroundColor: const Color(0xFF081827),
        foregroundColor: Colors.white,
        title: Text(widget.title),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: widget.video
                  ? Stack(
                      children: [
                        Positioned.fill(
                          child: _remoteRenderer.srcObject == null
                              ? Center(child: Text(_status, style: const TextStyle(color: Colors.white70)))
                              : RTCVideoView(_remoteRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                        ),
                        Positioned(
                          right: 16,
                          top: 16,
                          width: 112,
                          height: 160,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _ready ? RTCVideoView(_localRenderer, mirror: true) : const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    )
                  : Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircleAvatar(radius: 48, child: Icon(Icons.person, size: 48)),
                          const SizedBox(height: 18),
                          Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(_status, style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _control(Icons.mic_off, _muted ? 'روشن‌کردن صدا' : 'خاموش‌کردن صدا', _toggleMute),
                  if (widget.video) _control(Icons.videocam_off, _cameraOff ? 'روشن‌کردن کمره' : 'خاموش‌کردن کمره', _toggleCamera),
                  _control(Icons.call_end, 'پایان تماس', _hangup, danger: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _control(IconData icon, String label, VoidCallback action, {bool danger = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          onPressed: action,
          style: IconButton.styleFrom(
            backgroundColor: danger ? Colors.red : const Color(0xFF23415C),
            foregroundColor: Colors.white,
            fixedSize: const Size(58, 58),
          ),
          icon: Icon(icon),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
      ],
    );
  }
}
