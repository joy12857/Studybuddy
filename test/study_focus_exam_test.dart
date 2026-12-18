import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_buddy/main.dart';
import 'package:study_buddy/screens/focus_flashcards_screen.dart';
import 'package:study_buddy/screens/study_planner_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StudyPlannerScreen - Skip to Draft & Studied Time', () {
    testWidgets(
      'removes Skip to Finish, moves skipped task to Draft, and records only spent seconds',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({
          'study_tasks': json.encode([
            {
              'id': 't1',
              'title': 'Linear Algebra',
              'subject': 'Mathematics',
              'durationMinutes': 25,
              'studiedSeconds': 0,
              'isDraft': false,
              'isCompleted': false,
              'date': DateTime.now().toIso8601String(),
            },
          ]),
        });

        await tester.pumpWidget(
          const MaterialApp(home: StudyPlannerScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Linear Algebra'), findsOneWidget);
        expect(find.text('Studied: 0h 0m'), findsOneWidget);

        // Open timer modal
        await tester.tap(find.byTooltip('Start Timer'));
        await tester.pumpAndSettle();

        // "Skip to Finish" must NOT exist; "Skip to Draft" must exist
        expect(find.text('Skip to Finish'), findsNothing);
        expect(find.text('Skip to Draft'), findsOneWidget);
        expect(find.text('25:00'), findsOneWidget);

        // Start timer and study for 3 seconds
        await tester.tap(find.byIcon(Icons.play_arrow_rounded));
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('24:57'), findsOneWidget);

        // Skip to Draft
        await tester.tap(find.text('Skip to Draft'));
        await tester.pumpAndSettle();

        // Task should be in Draft Tasks (not Completed Tasks)
        expect(find.text('Draft Tasks (1)'), findsOneWidget);
        expect(find.text('Completed Tasks (0)'), findsOneWidget);
        expect(find.text('DRAFT'), findsOneWidget);

        // Only 3s spent time added (NOT 25m)
        expect(find.text('Studied: 3s'), findsOneWidget);
        expect(find.text('Studied 3s / 25m'), findsOneWidget);

        // Re-opening from Draft resumes from 24:57
        await tester.tap(find.byTooltip('Resume Sprint'));
        await tester.pumpAndSettle();
        expect(find.text('24:57'), findsOneWidget);

        // Cancel cleanly (0 additional seconds spent)
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      },
    );
  });

  group('FocusFlashcardsScreen - Exam Countdown', () {
    testWidgets(
      'removes Preparation Readiness slider and shows push reminder info',
      (WidgetTester tester) async {
        final futureExamDate =
            DateTime.now().add(const Duration(days: 5, hours: 3));

        SharedPreferences.setMockInitialValues({
          'saved_exam_courses': json.encode([
            {
              'syncId': 'exam1',
              'courseId': 'CSE-220',
              'course': 'Algorithms',
              'targetGpa': 3.75,
              'date': futureExamDate.toIso8601String(),
              'prepPercent': 0.5,
            },
          ]),
        });

        await tester.pumpWidget(
          const MaterialApp(home: FocusFlashcardsScreen()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Switch to Exams tab (note: Tab 1 has an infinite PulsingGlow animation)
        await tester.tap(find.text('Exams'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('CSE-220 · Algorithms'), findsOneWidget);
        expect(
          find.text('Push reminders active (7d, 1d, 1h before & start)'),
          findsOneWidget,
        );

        // Readiness label and slider must be completely gone
        expect(find.text('Preparation Readiness:'), findsNothing);
        expect(find.byType(Slider), findsNothing);
      },
    );

    testWidgets(
      'allows customizing Pomodoro duration via preset chips and custom dialog',
      (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          const MaterialApp(home: FocusFlashcardsScreen()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Default is 25:00
        expect(find.text('25:00'), findsOneWidget);

        // Select 45m preset chip
        await tester.tap(find.text('45m'));
        await tester.pump();
        expect(find.text('45:00'), findsOneWidget);

        // Open custom Pomodoro dialog
        await tester.tap(find.text('Custom'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Customize Pomodoro'), findsOneWidget);

        // Enter 12 minutes
        await tester.enterText(find.byType(TextField).last, '12');
        await tester.pump();
        await tester.tap(find.text('Apply (12 min)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('12:00'), findsOneWidget);
        expect(find.text('12m (Custom)'), findsOneWidget);
      },
    );
  });

  group('AndroidPhoneViewportWrapper - 16:9 Website vs Phone Layout', () {
    testWidgets(
      'constrains 1920x1080 16:9 desktop/website viewport to 412px Android phone width',
      (WidgetTester tester) async {
        Size? reportedSize;

        tester.view.physicalSize = const Size(1920, 1080);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) =>
                AndroidPhoneViewportWrapper(child: child!),
            home: Builder(
              builder: (innerContext) {
                reportedSize = MediaQuery.of(innerContext).size;
                return const Scaffold(
                  body: Center(child: Text('StudyBuddy Hub')),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('StudyBuddy Hub'), findsOneWidget);
        expect(reportedSize, isNotNull);
        expect(reportedSize!.width, equals(412.0));
        expect(reportedSize!.height, lessThanOrEqualTo(892.0));
      },
    );

    testWidgets(
      'renders natively without frame when screen width is Android phone size',
      (WidgetTester tester) async {
        Size? reportedSize;

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) =>
                AndroidPhoneViewportWrapper(child: child!),
            home: Builder(
              builder: (innerContext) {
                reportedSize = MediaQuery.of(innerContext).size;
                return const Scaffold(
                  body: Center(child: Text('Mobile Native')),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mobile Native'), findsOneWidget);
        expect(reportedSize, equals(const Size(390, 844)));
      },
    );
  });
}
