import 'package:flutter_test/flutter_test.dart';
import 'package:kumbh_app/features/more/presentation/widgets/report_detail_modal.dart';
import 'package:kumbh_app/features/more/data/models/public_lost_report.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('ReportDetailModal displays full uncropped image with BoxFit.contain', (WidgetTester tester) async {
    // Sample report with a known image URL (use a data URI for simplicity)
    const imageDataUri = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8Xw8AAsMB9U3RlXwAAAAASUVORK5CYII=';
    final report = PublicLostReport(
      id: 1,
      reportType: 'MISSING_PERSON',
      personOrItemName: 'Test Person',
      description: 'Test description',
      age: 30,
      gender: 'Male',
      lastSeenLocation: 'Test Location',
      imageUrl: imageDataUri,
      status: 'APPROVED',
      createdAt: DateTime.now(),
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ReportDetailModal(report: report),
      ),
    ));
    // Wait for modal to build
    await tester.pumpAndSettle();
    // Find the ReportImageWidget
    final imageFinder = find.byType(ReportImageWidget);
    expect(imageFinder, findsOneWidget);
    final widget = tester.widget<ReportImageWidget>(imageFinder);
    // Ensure fit is BoxFit.contain and the imageUrl matches
    expect(widget.fit, BoxFit.contain);
    expect(widget.imageUrl, imageDataUri);
  });
}

