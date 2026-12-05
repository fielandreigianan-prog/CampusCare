import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_fiel/models/email_message.dart';

void main() {
  group('EmailMessage sender name parsing tests', () {
    test('Extracts actual display name from standard RFC From field', () {
      const from = 'Engr. Arnel Santos <a.santos@catsu.edu.ph>';
      final parsed = EmailMessage.parseSender(from);
      expect(parsed.name, equals('Engr. Arnel Santos'));
      expect(parsed.email, equals('a.santos@catsu.edu.ph'));
    });

    test('Extracts display name with quotation marks', () {
      const from = '"Dr. Ramon Velasco" <r.velasco@catsu.edu.ph>';
      final parsed = EmailMessage.parseSender(from);
      expect(parsed.name, equals('Dr. Ramon Velasco'));
      expect(parsed.email, equals('r.velasco@catsu.edu.ph'));
    });

    test('Falls back to email address when sender has no display name (plain email)', () {
      const from = 'facilities@catsu.edu.ph';
      final parsed = EmailMessage.parseSender(from);
      expect(parsed.name, equals('facilities@catsu.edu.ph'));
      expect(parsed.email, equals('facilities@catsu.edu.ph'));
    });

    test('Falls back to email address when sender has angle brackets but no display name', () {
      const from = '<cict-dispatch@catsu.edu.ph>';
      final parsed = EmailMessage.parseSender(from);
      expect(parsed.name, equals('cict-dispatch@catsu.edu.ph'));
      expect(parsed.email, equals('cict-dispatch@catsu.edu.ph'));
    });

    test('EmailMessage.create populates senderName and senderEmail properly', () {
      final msgWithDisplayName = EmailMessage.create(
        id: '1',
        from: 'Campus Safety Directorate <safety@catsu.edu.ph>',
        subject: 'Fire Drill Notice',
        body: 'Scheduled drill tomorrow morning.',
      );
      expect(msgWithDisplayName.senderName, equals('Campus Safety Directorate'));
      expect(msgWithDisplayName.senderEmail, equals('safety@catsu.edu.ph'));

      final msgWithoutDisplayName = EmailMessage.create(
        id: '2',
        from: 'no-reply@catsu.edu.ph',
        subject: 'System Alert',
        body: 'Routine server backup complete.',
      );
      expect(msgWithoutDisplayName.senderName, equals('no-reply@catsu.edu.ph'));
      expect(msgWithoutDisplayName.senderEmail, equals('no-reply@catsu.edu.ph'));
    });
  });
}
