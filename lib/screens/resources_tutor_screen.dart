import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/academic_models.dart';
import '../widgets/interactive_animations.dart';

class ResourcesTutorScreen extends StatefulWidget {
  const ResourcesTutorScreen({super.key});

  @override
  State<ResourcesTutorScreen> createState() => _ResourcesTutorScreenState();
}

class _ResourcesTutorScreenState extends State<ResourcesTutorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const String _bookingsPrefKey = 'booked_tutor_sessions';

  final List<ResourceItem> _resources = const [
    ResourceItem(
      title: "MIT OpenCourseWare: Algorithms & Data Structures",
      category: "Computer Science",
      courseCode: "CS",
      type: "Course",
      url:
          "https://ocw.mit.edu/courses/6-006-introduction-to-algorithms-spring-2020/",
      description:
          "Comprehensive lecture notes, problem sets, and exams from MIT's algorithms course.",
    ),
    ResourceItem(
      title: "Khan Academy Official YouTube Channel",
      category: "Free Resources",
      courseCode: "ALL",
      type: "Channel",
      url: "https://www.youtube.com/@khanacademy",
      description:
          "Official Khan Academy YouTube channel with free video lessons across math, science, and computing.",
    ),
    ResourceItem(
      title: "Khan Academy: Statistics & Probability (YouTube)",
      category: "Mathematics",
      courseCode: "MATH",
      type: "Video",
      url: "https://www.youtube.com/playlist?list=PL1328115D3D8A2566",
      description:
          "Interactive video lessons, practice exercises, and step-by-step solutions on YouTube.",
    ),
    ResourceItem(
      title: "CS50: Introduction to Computer Science — Harvard",
      category: "Computer Science",
      courseCode: "CS",
      type: "Course",
      url: "https://cs50.harvard.edu/x/",
      description:
          "Harvard's famous intro CS course, free on edX. Covers C, Python, SQL & more.",
    ),
    ResourceItem(
      title: "Khan Academy: Multivariable Calculus (YouTube)",
      category: "Mathematics",
      courseCode: "MATH",
      type: "Video",
      url: "https://www.youtube.com/@khanacademy",
      description:
          "Interactive YouTube video series on partial derivatives, gradients and integrals.",
    ),
    ResourceItem(
      title: "Coursera: OOP with Java — Duke University",
      category: "Computer Science",
      courseCode: "CS",
      type: "Course",
      url: "https://www.coursera.org/learn/object-oriented-java",
      description:
          "Master object-oriented programming principles with real-world projects.",
    ),
    ResourceItem(
      title: "Feynman Technique Study Guide & Active Recall Sheet",
      category: "Study Methods",
      courseCode: "ALL",
      type: "eBook",
      url: "https://fs.blog/feynman-technique/",
      description:
          "Learn how to simplify complex ideas and master exam material with the Feynman method.",
    ),
    ResourceItem(
      title: "Physics Classroom: Electromagnetism Simulations",
      category: "Physics",
      courseCode: "PHY",
      type: "Tutorial",
      url: "https://www.physicsclassroom.com/class/estatics",
      description:
          "Visual simulations and diagnostic quiz questions on electrostatics.",
    ),
    ResourceItem(
      title: "freeCodeCamp: Full Stack Web Development",
      category: "Computer Science",
      courseCode: "CS",
      type: "Course",
      url: "https://www.freecodecamp.org/learn",
      description:
          "Learn HTML, CSS, JavaScript, React and more — completely free with certifications.",
    ),
    ResourceItem(
      title: "Brilliant: Data Science & Statistics",
      category: "Mathematics",
      courseCode: "MATH",
      type: "Tutorial",
      url: "https://brilliant.org/courses/statistics/",
      description:
          "Interactive, hands-on problem solving for data science, statistics and probability.",
    ),
    ResourceItem(
      title: "Anki Flashcard Mastery Guide",
      category: "Study Methods",
      courseCode: "ALL",
      type: "eBook",
      url: "https://ankiweb.net/shared/info/",
      description:
          "Use spaced-repetition to memorize any subject faster. Free for desktop & Android.",
    ),
    ResourceItem(
      title: "C programming basics by Anisul Islam",
      category: "C programming",
      courseCode: "Structured Programming",
      type: "Playlist",
      url:
          "https://youtube.com/playlist?list=PLgH5QX0i9K3oyeTjSeouVTyLPgS28OoGm&si=4SZ4ISlNZ8quYNck",
      description:
          "Free video playlist covering C programming fundamentals, loops, arrays, functions, and pointers.",
    ),
  ];

  final List<Map<String, dynamic>> _peerTutors = const [
    {
      "name": "Dr. Sarah Jenkins",
      "specialization": "Calculus & Linear Algebra Specialist",
      "rating": "4.9",
      "reviews": "120 sessions",
      "avatar": "SJ",
      "color": Colors.teal,
      "slots": [
        "09:00 AM",
        "10:30 AM",
        "12:00 PM",
        "02:00 PM",
        "03:30 PM",
        "05:00 PM",
      ],
      "defaultBooked": ["10:30 AM", "03:30 PM"],
    },
    {
      "name": "Prof. Alan Vance",
      "specialization": "Data Structures & Algorithm Coach",
      "rating": "4.8",
      "reviews": "95 sessions",
      "avatar": "AV",
      "color": Colors.blue,
      "slots": [
        "09:30 AM",
        "11:00 AM",
        "01:30 PM",
        "03:00 PM",
        "04:30 PM",
        "06:00 PM",
      ],
      "defaultBooked": ["11:00 AM", "04:30 PM"],
    },
    {
      "name": "Elena Rostova",
      "specialization": "Physics & Electromagnetism Peer Tutor",
      "rating": "5.0",
      "reviews": "64 sessions",
      "avatar": "ER",
      "color": Colors.purple,
      "slots": [
        "10:00 AM",
        "11:30 AM",
        "02:00 PM",
        "04:00 PM",
        "05:30 PM",
      ],
      "defaultBooked": ["10:00 AM", "02:00 PM"],
    },
  ];

  final List<int> _durationOptions = const [30, 45, 60, 90];

  String _selectedCategoryFilter = "All";
  DateTime _selectedPreviewDate = DateTime.now().add(const Duration(days: 1));
  List<Map<String, dynamic>> _bookedSessions = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadBookings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_bookingsPrefKey);
      if (raw != null && mounted) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        setState(() {
          _bookedSessions =
              decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _saveBookings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_bookingsPrefKey, jsonEncode(_bookedSessions));
    } catch (_) {}
  }

  String _dateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  List<String> _bookedSlotsForTutor(
    Map<String, dynamic> tutor,
    DateTime date,
  ) {
    final defaultBooked = List<String>.from(tutor["defaultBooked"] as List);
    final key = _dateKey(date);
    final userBooked = _bookedSessions
        .where((b) => b["tutor"] == tutor["name"] && b["dateKey"] == key)
        .map((b) => b["time"].toString())
        .toList();
    return {...defaultBooked, ...userBooked}.toList();
  }

  String _formatTimeRange(String startTimeStr, int durationMinutes) {
    try {
      final parsed = DateFormat('hh:mm a').parse(startTimeStr);
      final end = parsed.add(Duration(minutes: durationMinutes));
      return "$startTimeStr – ${DateFormat('hh:mm a').format(end)}";
    } catch (_) {
      return "$startTimeStr ($durationMinutes min)";
    }
  }

  String _timeOfDayToString(TimeOfDay tod) {
    final dt = DateTime(2026, 1, 1, tod.hour, tod.minute);
    return DateFormat('hh:mm a').format(dt);
  }

  void _cancelBooking(int index) {
    final removed = _bookedSessions[index];
    setState(() {
      _bookedSessions.removeAt(index);
    });
    _saveBookings();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          "Cancelled ${removed["time"]} session with ${removed["tutor"]}. Slot is now free.",
          style: GoogleFonts.outfit(),
        ),
      ),
    );
  }

  void _openBookTutorModal(
    Map<String, dynamic> tutor, {
    String? preselectedSlot,
  }) {
    final allSlots = List<String>.from(tutor["slots"] as List);
    DateTime sessionDate = _selectedPreviewDate;
    List<String> booked = _bookedSlotsForTutor(tutor, sessionDate);
    String selectedTime = preselectedSlot != null && !booked.contains(preselectedSlot)
        ? preselectedSlot
        : allSlots.firstWhere(
            (s) => !booked.contains(s),
            orElse: () => "",
          );
    int selectedDuration = 60;
    final topicController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) {
        final isDark = Theme.of(modalCtx).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            booked = _bookedSlotsForTutor(tutor, sessionDate);
            final freeCount =
                allSlots.where((s) => !booked.contains(s)).length;

            return Container(
              padding: EdgeInsets.only(
                top: 22,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
              ),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Book Tutor Session",
                                style: GoogleFonts.outfit(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F766E),
                                ),
                              ),
                              Text(
                                tutor["name"],
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(height: 20),

                    // Date Picker
                    Text(
                      "Select Date",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: sessionDate,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 60)),
                        );
                        if (picked != null) {
                          setModalState(() {
                            sessionDate = picked;
                            final newBooked =
                                _bookedSlotsForTutor(tutor, sessionDate);
                            if (newBooked.contains(selectedTime)) {
                              selectedTime = allSlots.firstWhere(
                                (s) => !newBooked.contains(s),
                                orElse: () => "",
                              );
                            }
                          });
                        }
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 18,
                              color: Color(0xFF0F766E),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('EEE, dd MMM yyyy')
                                  .format(sessionDate),
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              "$freeCount Free",
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F766E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Time Slot Selector (Free & Booked)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Select Time Slot",
                          style: GoogleFonts.outfit(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final tod = await showTimePicker(
                              context: ctx,
                              initialTime: const TimeOfDay(hour: 10, minute: 0),
                            );
                            if (tod != null) {
                              final formatted = _timeOfDayToString(tod);
                              if (booked.contains(formatted)) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      backgroundColor: Colors.red.shade700,
                                      content: Text(
                                        "$formatted is already booked for ${tutor["name"]}.",
                                        style: GoogleFonts.outfit(),
                                      ),
                                    ),
                                  );
                                }
                                return;
                              }
                              setModalState(() => selectedTime = formatted);
                            }
                          },
                          icon: const Icon(
                            Icons.schedule_rounded,
                            size: 16,
                            color: Color(0xFF0F766E),
                          ),
                          label: Text(
                            "Custom Time",
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F766E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: allSlots.map((slot) {
                        final isBooked = booked.contains(slot);
                        final isSelected = selectedTime == slot && !isBooked;
                        return ChoiceChip(
                          label: Text(
                            isBooked ? "$slot (Booked)" : slot,
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              decoration:
                                  isBooked ? TextDecoration.lineThrough : null,
                              color: isBooked
                                  ? Colors.red.shade400
                                  : isSelected
                                      ? Colors.white
                                      : const Color(0xFF0F766E),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: const Color(0xFF0F766E),
                          backgroundColor: isBooked
                              ? (isDark
                                  ? Colors.red.shade900.withValues(alpha: 0.25)
                                  : Colors.red.shade50)
                              : (isDark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFF0FDFA)),
                          side: BorderSide(
                            color: isBooked
                                ? Colors.red.shade200
                                : const Color(0xFF0F766E)
                                    .withValues(alpha: 0.35),
                          ),
                          onSelected: isBooked
                              ? null
                              : (_) => setModalState(() => selectedTime = slot),
                        );
                      }).toList(),
                    ),
                    if (selectedTime.isNotEmpty &&
                        !allSlots.contains(selectedTime)) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Custom start time selected: $selectedTime",
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0F766E),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Duration Selector
                    Text(
                      "Session Duration",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _durationOptions.map((mins) {
                        final isSelected = selectedDuration == mins;
                        return ChoiceChip(
                          label: Text(
                            "$mins min",
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                      ? Colors.white70
                                      : const Color(0xFF0F766E)),
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: const Color(0xFF0F766E),
                          onSelected: (_) =>
                              setModalState(() => selectedDuration = mins),
                        );
                      }).toList(),
                    ),
                    if (selectedTime.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Scheduled: ${_formatTimeRange(selectedTime, selectedDuration)} ($selectedDuration min)",
                        style: GoogleFonts.outfit(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0F766E),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),

                    // Optional Topic / Notes
                    TextField(
                      controller: topicController,
                      style: GoogleFonts.outfit(fontSize: 14),
                      decoration: const InputDecoration(
                        labelText: "Topic / Question (Optional)",
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: Colors.white,
                        ),
                        label: Text(
                          "Confirm Booking",
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        onPressed: selectedTime.isEmpty
                            ? null
                            : () {
                                final booking = {
                                  "id": DateTime.now()
                                      .millisecondsSinceEpoch
                                      .toString(),
                                  "tutor": tutor["name"],
                                  "specialization": tutor["specialization"],
                                  "dateKey": _dateKey(sessionDate),
                                  "dateLabel": DateFormat('EEE, dd MMM yyyy')
                                      .format(sessionDate),
                                  "time": selectedTime,
                                  "duration": selectedDuration,
                                  "range": _formatTimeRange(
                                    selectedTime,
                                    selectedDuration,
                                  ),
                                  "topic": topicController.text.trim(),
                                };
                                setState(() {
                                  _selectedPreviewDate = sessionDate;
                                  _bookedSessions.insert(0, booking);
                                });
                                _saveBookings();
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    backgroundColor: const Color(0xFF0F766E),
                                    content: Text(
                                      "Booked ${tutor["name"]} on ${booking["dateLabel"]} (${booking["range"]}).",
                                      style: GoogleFonts.outfit(),
                                    ),
                                  ),
                                );
                              },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final filteredResources = _selectedCategoryFilter == "All"
        ? _resources
        : _resources
            .where((r) => r.category == _selectedCategoryFilter)
            .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Resources & Peer Tutors",
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF0F766E),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFF0F766E),
          labelStyle: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
          tabs: const [
            Tab(icon: Icon(Icons.menu_book_rounded), text: "Free Resources"),
            Tab(icon: Icon(Icons.group_rounded), text: "Book Tutor Session"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Free Learning Resources Hub
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Curated Free Learning Resources (v1)",
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Handpicked open-source courses, ebooks, and tutorials for your subjects.",
                  style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 14),

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      "All",
                      "Computer Science",
                      "C programming",
                      "Mathematics",
                      "Physics",
                      "Study Methods",
                    ].map((cat) {
                      final isSel = _selectedCategoryFilter == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            cat,
                            style: GoogleFonts.outfit(
                              fontWeight:
                                  isSel ? FontWeight.bold : FontWeight.normal,
                              color: isSel ? Colors.white : null,
                            ),
                          ),
                          selected: isSel,
                          selectedColor: const Color(0xFF0F766E),
                          onSelected: (val) {
                            if (val) {
                              setState(() => _selectedCategoryFilter = cat);
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredResources.length,
                  itemBuilder: (context, index) {
                    final res = filteredResources[index];
                    return FadeInSlide(
                      child: InkWell(
                        onTap: () async {
                          final uri = Uri.tryParse(res.url);
                          if (uri != null && await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Could not open link',
                                    style: GoogleFonts.outfit(),
                                  ),
                                  backgroundColor: Colors.red.shade700,
                                ),
                              );
                            }
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.2 : 0.03,
                                ),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Chip(
                                    label: Text(
                                      res.type,
                                      style: GoogleFonts.outfit(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    backgroundColor: const Color(0xFF0F766E),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Text(
                                    res.courseCode,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                res.title,
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                res.description,
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF0F766E,
                                      ).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.open_in_new_rounded,
                                          size: 14,
                                          color: Color(0xFF0F766E),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "Open Course",
                                          style: GoogleFonts.outfit(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0F766E),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // 2. Peer Study Group & Tutor Session Booking
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Peer Tutors & Study Group Leaders",
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "View free & booked times, then pick a date, time, and duration.",
                  style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 12),

                // Preview Date Bar
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedPreviewDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 60)),
                    );
                    if (picked != null) {
                      setState(() => _selectedPreviewDate = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF0F766E).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_available_rounded,
                          size: 18,
                          color: Color(0xFF0F766E),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "Showing availability for: ${DateFormat('EEE, dd MMM yyyy').format(_selectedPreviewDate)}",
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0F766E),
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          Icons.edit_calendar_rounded,
                          size: 16,
                          color: Color(0xFF0F766E),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _peerTutors.length,
                  itemBuilder: (context, index) {
                    final tutor = _peerTutors[index];
                    final Color col = tutor["color"];
                    final allSlots = List<String>.from(tutor["slots"] as List);
                    final bookedSlots =
                        _bookedSlotsForTutor(tutor, _selectedPreviewDate);
                    final freeSlots = allSlots
                        .where((s) => !bookedSlots.contains(s))
                        .toList();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: col.withValues(alpha: 0.2),
                                child: Text(
                                  tutor["avatar"],
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    color: col,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tutor["name"],
                                      style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tutor["specialization"],
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          color: Colors.amber,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "${tutor["rating"]} (${tutor["reviews"]})",
                                          style: GoogleFonts.outfit(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F766E),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => _openBookTutorModal(tutor),
                                child: Text(
                                  "Book",
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 22),

                          // Free Times Row
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: Color(0xFF10B981),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Free Times (${freeSlots.length}):",
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F766E),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (freeSlots.isEmpty)
                            Text(
                              "No free slots on this date.",
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: freeSlots.map((slot) {
                                return ActionChip(
                                  label: Text(
                                    slot,
                                    style: GoogleFonts.outfit(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF065F46),
                                    ),
                                  ),
                                  backgroundColor: isDark
                                      ? const Color(0xFF064E3B)
                                          .withValues(alpha: 0.45)
                                      : const Color(0xFFD1FAE5),
                                  side: BorderSide.none,
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => _openBookTutorModal(
                                    tutor,
                                    preselectedSlot: slot,
                                  ),
                                );
                              }).toList(),
                            ),

                          const SizedBox(height: 10),

                          // Booked Times Row
                          Row(
                            children: [
                              Icon(
                                Icons.lock_clock_rounded,
                                size: 14,
                                color: Colors.red.shade400,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "Booked Times (${bookedSlots.length}):",
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade400,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          if (bookedSlots.isEmpty)
                            Text(
                              "No booked slots yet.",
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: bookedSlots.map((slot) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.red.shade900
                                            .withValues(alpha: 0.25)
                                        : Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Colors.red.shade200
                                          .withValues(alpha: 0.6),
                                    ),
                                  ),
                                  child: Text(
                                    slot,
                                    style: GoogleFonts.outfit(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      decoration: TextDecoration.lineThrough,
                                      color: Colors.red.shade400,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    );
                  },
                ),

                if (_bookedSessions.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    "My Booked Sessions (${_bookedSessions.length})",
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _bookedSessions.length,
                    itemBuilder: (context, index) {
                      final booking = _bookedSessions[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0F2728)
                              : const Color(0xFFF0FDFA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                const Color(0xFF0F766E).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.event_note_rounded,
                              color: Color(0xFF0F766E),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    booking["tutor"].toString(),
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    "${booking["dateLabel"]} • ${booking["range"]} (${booking["duration"]} min)",
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  if ((booking["topic"] ?? "")
                                      .toString()
                                      .isNotEmpty)
                                    Text(
                                      "Topic: ${booking["topic"]}",
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: const Color(0xFF0F766E),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () => _cancelBooking(index),
                              child: Text(
                                "Cancel",
                                style: GoogleFonts.outfit(
                                  color: Colors.red.shade400,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
