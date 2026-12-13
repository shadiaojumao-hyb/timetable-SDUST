import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/storage/exam_credentials.dart';
import 'package:my_app/core/storage/local_cache.dart';
import 'package:my_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('follows system brightness and remembers a manual override', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'campus_dark_mode': false});
    final platform = tester.binding.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.dark;
    addTearDown(platform.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('课程助手'), findsOneWidget);
    ColorScheme appColors() =>
        Theme.of(tester.element(find.text('课程助手'))).colorScheme;
    _expectGrayColors(appColors());
    final action = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '输入课表链接'),
    );
    expect(action.style?.backgroundColor?.resolve({}), const Color(0xff245dab));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect(appColors().brightness, Brightness.dark);
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(appColors().brightness, Brightness.light);

    await tester.tap(find.byTooltip('切换深色模式'));
    await tester.pumpAndSettle();
    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    platform.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    _expectGrayColors(appColors());

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byTooltip('切换浅色模式'), findsOneWidget);
    await tester.longPress(find.byTooltip('切换浅色模式'));
    await tester.pumpAndSettle();
    expect(appColors().brightness, Brightness.light);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    await tester.tap(find.byTooltip('切换深色模式'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('跟随系统'));
    await tester.pumpAndSettle();
    expect(appColors().brightness, Brightness.light);
  });

  testWidgets(
    'academic header stays flat on scroll and logout clears only academic data',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2412);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      FlutterSecureStorage.setMockInitialValues({});
      const store = ExamCredentialStore();
      await store.save(const SavedLogin('student', 'test-password'));
      SharedPreferences.setMockInitialValues({
        academicCacheAccountKey: 'student',
        examCacheKey: '{"data":[]}',
        gradeCacheKey: '{"data":[]}',
        trainingPlanCacheKey: jsonEncode({
          '学分汇总': List.generate(20, (i) => {'通选课类别': '通选课$i', '应修学分': '1'}),
          '课程明细': [],
        }),
        'timetable_v1:sample': 'saved',
      });
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      for (final tab in ['考试信息', '教室情况', '完成计划']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(find.text('退出登录'), findsNothing);
        expect(find.byIcon(Icons.logout), findsOneWidget);
      }
      Material header() => tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AppBar),
              matching: find.byType(Material),
            )
            .first,
      );
      final before = header().color;
      await tester.drag(find.text('通选总学分'), const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(header().color, before);
      expect(header().elevation, 0);
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect((await store.read())?.account, 'student');
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认退出'));
      await tester.pumpAndSettle();
      expect(await store.read(), isNull);
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        academicCacheAccountKey,
        examCacheKey,
        gradeCacheKey,
        trainingPlanCacheKey,
      ]) {
        expect(prefs.containsKey(key), isFalse);
      }
      expect(prefs.getString('timetable_v1:sample'), 'saved');
      await tester.tap(find.text('考试信息'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('登录教务系统'), findsOneWidget);
      expect(find.byIcon(Icons.logout), findsNothing);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
    },
  );
  test(
    'formats section range and splits the classroom location on the grid',
    () {
      const lesson = CourseLesson(
        name: '数字图像处理',
        teacherName: '韩轶龙',
        location: 'J14-334室',
        dayOfWeek: 5,
        beginNumber: 1,
        length: 2,
        wholeDay: '2026-04-24',
        week: 7,
        startTime: '8:00',
        endTime: '10:00',
      );

      expect(lesson.sectionText, '第1-2节');
      expect(lesson.locationForGrid, 'J14-\n334室');
    },
  );
}

void _expectGrayColors(ColorScheme colors) {
  for (final color in [
    colors.primary,
    colors.surface,
    colors.surfaceContainerHigh,
    colors.secondaryContainer,
    colors.tertiaryContainer,
  ]) {
    expect(color.r, color.g);
    expect(color.g, color.b);
  }
}
