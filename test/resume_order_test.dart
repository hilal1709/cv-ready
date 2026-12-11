import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lamar/core/theme/app_theme.dart';
import 'package:lamar/data/models.dart';
import 'package:lamar/data/resume_repository.dart';
import 'package:lamar/services/resume_order.dart';
import 'package:lamar/state/resume_store.dart';
import 'package:lamar/ui/screens/sections.dart';
import 'package:provider/provider.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

void main() {
  test('current roles first, then end date, then start date', () {
    final data = ResumeData(
      experiences: [
        Experience(start: '2024', end: 'Jan 2025'),
        Experience(start: '2022', current: true, end: '2023'),
        Experience(start: '2021', end: 'Des 2025'),
        Experience(start: '2023', end: 'Dec 2025'),
        Experience(start: '2024', end: 'Present'),
        Experience(start: 'Mei 2025'),
      ],
    );
    expect(data.sortExperiencesNewestFirst(), isTrue);
    expect(data.experiences.map((e) => (e.start, e.end)), [
      ('2024', 'Present'),
      ('2022', '2023'),
      ('2023', 'Dec 2025'),
      ('2021', 'Des 2025'),
      ('Mei 2025', ''),
      ('2024', 'Jan 2025'),
    ]);
    expect(data.sortExperiencesNewestFirst(), isFalse);
  });

  test('education uses graduation date, falls back to start and leaves undated entries last', () {
    final data = ResumeData(
      education: [
        Education(end: 'belum diisi'),
        Education(start: '2021', end: '2024'),
        Education(start: '2025'),
        Education(start: '2023', end: 'Sekarang'),
        Education(),
      ],
    );
    data.sortEducationNewestFirst();
    expect(data.education.map((e) => e.end), ['Sekarang', '', '2024', 'belum diisi', '']);
    expect(data.education[1].start, '2025');
  });

  test('equal dates keep their order and numeric months compare chronologically', () {
    final data = ResumeData(
      certifications: [
        Certification(name: 'A', year: '2025-08'),
        Certification(name: 'B', year: '08/2025'),
        Certification(name: 'C', year: 'Okt 2025'),
        Certification(name: 'D', year: '2026'),
      ],
    );
    data.sortCertificationsNewestFirst();
    expect(data.clone().certifications.map((c) => c.name), ['D', 'C', 'A', 'B']);
  });

  testWidgets('sorting certificates moves edited fields together and saves only changes', (tester) async {
    final repo = _Repo();
    final store = ResumeStore(repo);
    addTearDown(store.dispose);
    await store.bind('user');
    await tester.binding.setSurfaceSize(const Size(375, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: ShadApp.custom(
          theme: AppTheme.shad(Brightness.light),
          appBuilder: (context) => MaterialApp(
            theme: AppTheme.material(Brightness.light),
            builder: (context, child) => ShadAppBuilder(child: child!),
            home: const CertificationsSection(resumeId: 'cv'),
          ),
        ),
      ),
    );
    final sort = find.text('Urutkan dari tahun terbaru');
    expect(sort, findsNothing);
    await tester.tap(find.text('Tambah sertifikat'));
    await tester.pump();
    await tester.enterText(find.byType(EditableText).at(3), 'Baru');
    await tester.enterText(find.byType(EditableText).at(5), '2026');
    await tester.tap(sort);
    await tester.pump();
    expect(tester.getTopLeft(find.text('Baru')).dy, lessThan(tester.getTopLeft(find.text('Lama')).dy));
    expect(tester.getTopLeft(find.text('2026')).dy, lessThan(tester.getTopLeft(find.text('2023')).dy));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(repo.saved.single.certifications.map((c) => c.name), ['Baru', 'Lama']);
    await tester.tap(sort);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(repo.saved, hasLength(1));
  });
}

class _Repo extends Fake implements ResumeRepository {
  final saved = <ResumeData>[];

  @override
  Future<List<Resume>> list(String userId) async => [
    Resume(
      id: 'cv',
      title: 'Test',
      template: CvTemplate.harvard,
      data: ResumeData(
        certifications: [Certification(name: 'Lama', year: '2023')],
      ),
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
  ];

  @override
  Future<DateTime> save(String userId, Resume resume) async {
    saved.add(resume.data.clone());
    return DateTime(2026);
  }
}
