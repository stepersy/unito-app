/// Exams Screen - Unified view for Results (Bacheca Esiti) and Sessions (Appelli)

import 'package:flutter/material.dart';
import '../exams_board/exams_board_screen.dart';
import '../exam_sessions/exam_sessions_screen.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Esami'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Bacheca Esiti', icon: Icon(Icons.assignment_turned_in)),
            Tab(text: 'Appelli', icon: Icon(Icons.calendar_month)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          ExamsBoardScreen(),
          ExamSessionsScreen(),
        ],
      ),
    );
  }
}