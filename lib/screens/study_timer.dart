import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../models/study_session.dart';
import '../models/qr_template.dart';

class StudyTimerScreen extends StatefulWidget {
  final QRStudyTemplate? template;
  const StudyTimerScreen({super.key, this.template});

  @override
  State<StudyTimerScreen> createState() => _StudyTimerScreenState();
}

class _StudyTimerScreenState extends State<StudyTimerScreen> {
  Timer? _timer;
  bool _isRunning = false;
  int _remainingSeconds = 25 * 60;
  int _selectedMinutes = 25;
  int _restMinutes = 5;
  bool _isRestMode = false;
  String _selectedSubject = 'Mathematics';
  bool _isSaving = false;
  bool _isTimerComplete = false;
  double _progress = 1.0;

  final List<int> _focusOptions = [25, 30, 45, 60];
  final List<int> _restOptions = [5, 10, 15];
  final List<String> _subjects = [
    'Programming',
    'Mathematics',
    'Science',
    'English',
    'History',
    'Melayu',
  ];

  Color get _focusColor => const Color(0xFF5B3C6A);
  Color get _focusLightColor => const Color(0xFFEDDEF3);
  Color get _restColor => const Color(0xFF8B6FAF);
  Color get _restLightColor => const Color(0xFFF3E8FF);

  @override
  void initState() {
    super.initState();
    _updateProgress();

    if (widget.template != null) {
      _selectedSubject = widget.template!.subject;
      _selectedMinutes = widget.template!.durationMinutes;
      _remainingSeconds = _selectedMinutes * 60;
      _isRestMode = widget.template!.type == 'rest';
      _updateProgress();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _startTimer();
        }
      });
    }
  }

  void _updateProgress() {
    final totalSeconds = _isRestMode ? _restMinutes * 60 : _selectedMinutes * 60;
    setState(() {
      _progress = totalSeconds > 0 ? _remainingSeconds / totalSeconds : 0;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    if (_remainingSeconds <= 0) {
      _resetTimer();
      return;
    }

    setState(() {
      _isRunning = true;
      _isTimerComplete = false;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
          _updateProgress();
        } else {
          _timerComplete();
        }
      });
    });
  }

  void _pauseTimer() {
    setState(() => _isRunning = false);
    _timer?.cancel();
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isTimerComplete = false;
      if (_isRestMode) {
        _remainingSeconds = _restMinutes * 60;
      } else {
        _remainingSeconds = _selectedMinutes * 60;
      }
      _updateProgress();
    });
  }

  void _timerComplete() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isTimerComplete = true;
      _progress = 0;
    });

    if (!_isRestMode) {
      _saveStudySession('Completed');
      _showNotification('✅ Study Complete!', 'Time for a break!');
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _isRestMode = true;
            _remainingSeconds = _restMinutes * 60;
            _isTimerComplete = false;
            _updateProgress();
          });
          _showNotification('☕ Rest Time', 'Take a ${_restMinutes}min break!');
        }
      });
    } else {
      _showNotification('☕ Rest Complete!', 'Ready to focus again!');
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          setState(() {
            _isRestMode = false;
            _remainingSeconds = _selectedMinutes * 60;
            _isTimerComplete = false;
            _updateProgress();
          });
          _showNotification('📚 Study Time', 'Time to focus!');
        }
      });
    }
  }

  Future<void> _saveStudySession(String status) async {
    if (_isSaving) return;

    int secondsElapsed = (_selectedMinutes * 60) - _remainingSeconds;
    if (secondsElapsed < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Study too short! Minimum 10 seconds.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final session = StudySession(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: Provider.of<FirestoreService>(context, listen: false).currentUserId,
        subject: _selectedSubject,
        duration: Duration(seconds: secondsElapsed),
        startTime: DateTime.now().subtract(Duration(seconds: secondsElapsed)),
        endTime: DateTime.now(),
      );

      await Provider.of<FirestoreService>(context, listen: false)
          .saveStudySession(session);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Study session saved! (${Duration(seconds: secondsElapsed).inMinutes} minutes)'),
            backgroundColor: Colors.purpleAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showNotification(String title, String body) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(body, style: const TextStyle(fontSize: 14)),
          ],
        ),
        backgroundColor: _isRestMode ? _restColor : _focusColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _switchMode(bool isRest) {
    if (_isRunning) {
      _pauseTimer();
    }
    setState(() {
      _isRestMode = isRest;
      _isTimerComplete = false;
      if (isRest) {
        _remainingSeconds = _restMinutes * 60;
      } else {
        _remainingSeconds = _selectedMinutes * 60;
      }
      _updateProgress();
    });
  }

  void _changeTime(int minutes) {
    if (_isRunning) {
      _pauseTimer();
    }
    setState(() {
      if (_isRestMode) {
        _restMinutes = minutes;
        _remainingSeconds = minutes * 60;
      } else {
        _selectedMinutes = minutes;
        _remainingSeconds = minutes * 60;
      }
      _updateProgress();
    });
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  int _getElapsedSeconds() {
    return (_selectedMinutes * 60) - _remainingSeconds;
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _isRestMode ? _restColor : _focusColor;
    final lightColor = _isRestMode ? _restLightColor : _focusLightColor;

    return Scaffold(
      backgroundColor: const Color(0xFFEDDEF3),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // ============MODE TOGGLE - FOCUS / REST================
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _switchMode(false),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: !_isRestMode
                                ? LinearGradient(
                              colors: [
                                _focusColor,
                                _focusColor.withOpacity(0.8),
                              ],
                            )
                                : null,
                            color: !_isRestMode ? null : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.play_circle_filled,
                                color: !_isRestMode ? Colors.white : Colors.grey.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Focus',
                                style: TextStyle(
                                  color: !_isRestMode ? Colors.white : Colors.grey.shade600,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _switchMode(true),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: _isRestMode
                                ? LinearGradient(
                              colors: [
                                _restColor,
                                _restColor.withOpacity(0.8),
                              ],
                            )
                                : null,
                            color: _isRestMode ? null : Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.hotel,
                                color: _isRestMode ? Colors.white : Colors.grey.shade600,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Rest',
                                style: TextStyle(
                                  color: _isRestMode ? Colors.white : Colors.grey.shade600,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ============SUBJECT & TIME SELECTION ROW===============
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedSubject,
                          isExpanded: true,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: activeColor,
                          ),
                          icon: Icon(
                            Icons.arrow_drop_down,
                            color: activeColor,
                            size: 28,
                          ),
                          items: _subjects.map((subject) {
                            return DropdownMenuItem(
                              value: subject,
                              child: Text(
                                subject,
                                style: const TextStyle(fontSize: 15),
                              ),
                            );
                          }).toList(),
                          onChanged: _isRunning ? null : (value) {
                            setState(() => _selectedSubject = value!);
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _isRestMode ? _restMinutes : _selectedMinutes,
                          isExpanded: true,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: activeColor,
                          ),
                          icon: Icon(
                            Icons.arrow_drop_down,
                            color: activeColor,
                            size: 28,
                          ),
                          items: (_isRestMode ? _restOptions : _focusOptions).map((minutes) {
                            return DropdownMenuItem(
                              value: minutes,
                              child: Text(
                                '$minutes min',
                                style: const TextStyle(fontSize: 15),
                              ),
                            );
                          }).toList(),
                          onChanged: _isRunning ? null : (value) {
                            if (value != null) _changeTime(value);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ==============TIMER DISPLAY - PREMIUM DESIGN==================
              Expanded(
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 300,
                        height: 300,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              activeColor.withOpacity(0.15),
                              activeColor.withOpacity(0.0),
                            ],
                            stops: const [0.3, 1.0],
                          ),
                        ),
                      ),

                      Container(
                        width: 280,
                        height: 280,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              lightColor,
                              Colors.white,
                              lightColor,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: activeColor.withOpacity(0.2),
                              blurRadius: 30,
                              spreadRadius: 5,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 260,
                              height: 260,
                              child: CircularProgressIndicator(
                                value: _progress,
                                strokeWidth: 8,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  activeColor,
                                ),
                              ),
                            ),

                            Container(
                              width: 220,
                              height: 220,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.white,
                                    lightColor,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: activeColor.withOpacity(0.1),
                                    blurRadius: 20,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 300),
                                      child: Text(
                                        _formatTime(_remainingSeconds),
                                        key: ValueKey(_remainingSeconds),
                                        style: TextStyle(
                                          fontSize: 52,
                                          fontWeight: FontWeight.bold,
                                          color: activeColor,
                                          letterSpacing: 3,
                                          shadows: [
                                            Shadow(
                                              color: activeColor.withOpacity(0.2),
                                              blurRadius: 10,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _isRestMode ? 'Rest Time' : 'Focus Time',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: activeColor.withOpacity(0.7),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: activeColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        _selectedSubject,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: activeColor,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (!_isRestMode && _remainingSeconds > 0 && _isRunning)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          '⏱ ${_getElapsedSeconds() ~/ 60}m elapsed',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                      ),
                                    if (_isTimerComplete)
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 500),
                                        margin: const EdgeInsets.only(top: 6),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              activeColor,
                                              activeColor.withOpacity(0.7),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(20),
                                          boxShadow: [
                                            BoxShadow(
                                              color: activeColor.withOpacity(0.3),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_circle,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              _isRestMode ? 'Rest Complete!' : 'Study Complete!',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Text(
                                              '🎉',
                                              style: TextStyle(fontSize: 16),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // ===========CONTROL BUTTONS - PREMIUM==============
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!_isRunning && _remainingSeconds > 0 && !_isTimerComplete)
                    _buildPremiumButton(
                      icon: Icons.play_arrow,
                      color: activeColor,
                      label: 'Start',
                      onTap: _startTimer,
                    ),

                  if (_isRunning)
                    _buildPremiumButton(
                      icon: Icons.pause,
                      color: Colors.orange,
                      label: 'Pause',
                      onTap: _pauseTimer,
                    ),

                  if (!_isRunning && _remainingSeconds > 0 && !_isTimerComplete)
                    _buildPremiumButton(
                      icon: Icons.stop,
                      color: Colors.red.shade400,
                      label: 'Stop',
                      onTap: _resetTimer,
                      isSmall: true,
                    ),

                  if (_isTimerComplete)
                    _buildPremiumButton(
                      icon: Icons.refresh,
                      color: activeColor,
                      label: 'Restart',
                      onTap: _resetTimer,
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // ===========SAVE BUTTON & CYCLE INFO==============
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!_isRestMode && !_isRunning && !_isTimerComplete)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : () => _saveStudySession('Manual'),
                        icon: _isSaving
                            ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Icon(Icons.save, size: 18),
                        label: Text(
                          _isSaving ? 'Saving...' : 'Save Session',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: activeColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 4,
                          shadowColor: activeColor.withOpacity(0.3),
                        ),
                      ),
                    ),

                  if (!_isRestMode && !_isRunning && !_isTimerComplete)
                    const SizedBox(width: 12),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.sync,
                          color: activeColor,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_selectedMinutes}m • ${_restMinutes}m',
                          style: TextStyle(
                            fontSize: 14,
                            color: activeColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPremiumButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
    bool isSmall = false,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 6),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: isSmall ? 20 : 24),
        label: Text(
          label,
          style: TextStyle(
            fontSize: isSmall ? 13 : 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(
            horizontal: isSmall ? 16 : 24,
            vertical: isSmall ? 10 : 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 6,
          shadowColor: color.withOpacity(0.4),
        ),
      ),
    );
  }
}