import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zerue_app/models/schedule.dart';
import 'package:zerue_app/models/user.dart';
import 'package:zerue_app/services/db.dart';
import 'package:zerue_app/providers/date_provider.dart';

class CalendarScreen extends StatefulWidget {
  final TabController tabController;

  const CalendarScreen({super.key, required this.tabController});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final db = DatabaseService();
  final uid = FirebaseAuth.instance.currentUser!.uid;
  late Future<AppUser?> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = db.getUser(uid);
  }

  @override
  Widget build(BuildContext context) {
    final dateProvider = Provider.of<DateProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendario Mensual'),
      ),
      body: FutureBuilder<AppUser?>(
        future: _userFuture,
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData || userSnapshot.data?.activeProjectId == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final projectId = userSnapshot.data!.activeProjectId!;
          
          return Column(
            children: [
              TableCalendar(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: dateProvider.selectedDate,
                selectedDayPredicate: (day) => isSameDay(dateProvider.selectedDate, day),
                onDaySelected: (selectedDay, focusedDay) {
                  dateProvider.setSelectedDate(selectedDay);
                  widget.tabController.animateTo(0); // Go to "Today" tab
                },
                calendarStyle: const CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: Colors.deepPurpleAccent,
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: Colors.deepPurple,
                    shape: BoxShape.circle,
                  ),
                ),
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
