import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:video_player/video_player.dart';

class FullscreenVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final VideoPlayerController? initialController;

  const FullscreenVideoPlayer({
    super.key,
    required this.videoUrl,
    this.initialController,
  });

  @override
  State<FullscreenVideoPlayer> createState() => _FullscreenVideoPlayerState();
}

class _FullscreenVideoPlayerState extends State<FullscreenVideoPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _hasError = false;
  bool _showControls = true;
  Timer? _hideControlsTimer;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  double _playbackSpeed = 1.0;
  final List<double> _speedOptions = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  @override
  void initState() {
    super.initState();
    _initializeVideo();
    _startHideControlsTimer();
  }

  Future<void> _initializeVideo() async {
    try {
      // Sử dụng controller có sẵn hoặc tạo mới
      if (widget.initialController != null) {
        _controller = widget.initialController;
        _isInitialized = _controller!.value.isInitialized;
      } else {
        _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
        await _controller!.initialize();
        _isInitialized = true;
      }

      if (_controller != null && _isInitialized) {
        _controller!.addListener(_videoListener);
        _totalDuration = _controller!.value.duration;
        _currentPosition = _controller!.value.position;
        _isPlaying = _controller!.value.isPlaying;
        
        // Tự động phát khi mở fullscreen
        await _controller!.play();
        _isPlaying = true;
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  void _videoListener() {
    if (_controller != null && mounted) {
      setState(() {
        _currentPosition = _controller!.value.position;
        _totalDuration = _controller!.value.duration;
        _isPlaying = _controller!.value.isPlaying;
      });
    }
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _isPlaying) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideControlsTimer();
    } else {
      _hideControlsTimer?.cancel();
    }
  }

  void _togglePlayPause() {
    if (_controller == null || !_isInitialized) return;

    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
        _isPlaying = false;
      } else {
        _controller!.play();
        _isPlaying = true;
      }
    });
    _startHideControlsTimer();
  }

  void _seek(Duration position) {
    if (_controller == null || !_isInitialized) return;
    _controller!.seekTo(position);
  }

  void _rewind() {
    if (_controller == null || !_isInitialized) return;
    final newPosition = _currentPosition - const Duration(seconds: 10);
    _seek(newPosition < Duration.zero ? Duration.zero : newPosition);
  }

  void _fastForward() {
    if (_controller == null || !_isInitialized) return;
    final newPosition = _currentPosition + const Duration(seconds: 10);
    _seek(newPosition > _totalDuration ? _totalDuration : newPosition);
  }

  void _changePlaybackSpeed(double speed) {
    if (_controller == null || !_isInitialized) return;
    _controller!.setPlaybackSpeed(speed);
    setState(() {
      _playbackSpeed = speed;
    });
    _startHideControlsTimer();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    
    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
    return '${twoDigits(minutes)}:${twoDigits(seconds)}';
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    // Không dispose controller ở đây vì có thể được dùng lại
    _controller?.removeListener(_videoListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Ẩn thanh trạng thái và điều hướng
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTap: _toggleControls,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video player
              if (_hasError)
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64.sp, color: Colors.white),
                      SizedBox(height: 16.h),
                      Text(
                        'Không thể tải video',
                        style: TextStyle(color: Colors.white, fontSize: 16.sp),
                      ),
                    ],
                  ),
                )
              else if (!_isInitialized)
                Center(
                  child: CircularProgressIndicator(color: Colors.white),
                )
              else if (_controller != null)
                Center(
                  child: AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio,
                    child: VideoPlayer(_controller!),
                  ),
                ),

              // Controls overlay
              if (_showControls && _isInitialized && !_hasError)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.7),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.7),
                      ],
                    ),
                  ),
                  child: Column(
                    children: [
                      // Top bar: Back button và speed selector
                      Padding(
                        padding: EdgeInsets.all(16.w),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(Icons.arrow_back, color: Colors.white, size: 28.sp),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                            const Spacer(),
                            // Speed selector
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: DropdownButton<double>(
                                value: _playbackSpeed,
                                dropdownColor: Colors.black87,
                                underline: const SizedBox(),
                                icon: Icon(Icons.speed, color: Colors.white, size: 20.sp),
                                style: TextStyle(color: Colors.white, fontSize: 14.sp),
                                items: _speedOptions.map((speed) {
                                  return DropdownMenuItem(
                                    value: speed,
                                    child: Text('${speed}x'),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    _changePlaybackSpeed(value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Center controls: Rewind, Play/Pause, Fast Forward
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Rewind button
                            IconButton(
                              icon: Icon(Icons.replay_10, color: Colors.white, size: 40.sp),
                              onPressed: _rewind,
                              padding: EdgeInsets.all(16.w),
                            ),
                            SizedBox(width: 32.w),
                            
                            // Play/Pause button
                            IconButton(
                              icon: Icon(
                                _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                                color: Colors.white,
                                size: 64.sp,
                              ),
                              onPressed: _togglePlayPause,
                              padding: EdgeInsets.all(16.w),
                            ),
                            SizedBox(width: 32.w),
                            
                            // Fast Forward button
                            IconButton(
                              icon: Icon(Icons.forward_10, color: Colors.white, size: 40.sp),
                              onPressed: _fastForward,
                              padding: EdgeInsets.all(16.w),
                            ),
                          ],
                        ),
                      ),

                      // Bottom controls: Seek bar và time
                      Padding(
                        padding: EdgeInsets.all(16.w),
                        child: Column(
                          children: [
                            // Seek bar
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: Colors.white,
                                inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
                                thumbColor: Colors.white,
                                thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8.r),
                                overlayShape: RoundSliderOverlayShape(overlayRadius: 16.r),
                                trackHeight: 3.h,
                              ),
                              child: Slider(
                                value: _currentPosition.inMilliseconds.toDouble(),
                                min: 0.0,
                                max: _totalDuration.inMilliseconds.toDouble(),
                                onChanged: (value) {
                                  _seek(Duration(milliseconds: value.toInt()));
                                },
                              ),
                            ),
                            SizedBox(height: 8.h),
                            
                            // Time display
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(_currentPosition),
                                  style: TextStyle(color: Colors.white, fontSize: 12.sp),
                                ),
                                Text(
                                  _formatDuration(_totalDuration),
                                  style: TextStyle(color: Colors.white, fontSize: 12.sp),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

