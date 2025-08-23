import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zerue_app/models/schedule.dart';
import 'package:zerue_app/services/db.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedDay = DateTime.now();
  final db = DatabaseService();
  final uid = FirebaseAuth.instance.currentUser!.uid;
  String? activeProjectId;
  final Map<DateTime, List<Schedule>> _events = {};

  @override
  void initState() {
    super.initState();
    _getActiveProjectId();
  }

  Future<void> _getActiveProjectId() async {
    var user = await db.getUser(uid);
    setState(() {
      activeProjectId = user?.activeProjectId;
    });
    _fetchSchedules();
  }

  void _fetchSchedules() {
    // In a real app, you would fetch a month's worth of schedules
    // For this example, we'll just fetch one
    String date = DateFormat('yyyy-MM-dd').format(_focusedDay);
    db.streamSchedule(activeProjectId!, date).listen((schedule) {
      if (schedule != null) {
        setState(() {
          _events[DateTime.parse(date)] = [schedule];
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
      ),
      body: Column(
        children: [
          // Basic month navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () {
                  setState(() {
                    _focusedDay = DateTime(_focusedDay.year, _focusedDay.month - 1);
                  });
                },
              ),
              Text(DateFormat('MMMM yyyy').format(_focusedDay)),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () {
                  setState(() {
                    _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + 1);
                  });
                },
              ),
            ],
          ),
          // Simple grid view for the calendar
          GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
            ),
            itemCount: 31, // Simplified for example
            itemBuilder: (context, index) {
              DateTime day = DateTime(_focusedDay.year, _focusedDay.month, index + 1);
              List<Schedule>? dayEvents = _events[day];
              return Container(
                margin: const EdgeInsets.all(2),
                color: dayEvents != null ? _getColorForType(dayEvents.first.type) : Colors.grey[800],
                child: Center(
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'plato':
        return Colors.blue;
      case 'exterior':
        return Colors.green;
      case 'turno':
        return Colors.purple;
      case 'libranza':
        return Colors.grey;
      default:
        return Colors.black;
    }
  }
}
