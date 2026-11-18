import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';

PickedEvidence _file(String name, {int size = 1200}) =>
    PickedEvidence(name: name, bytes: Uint8List(size));

void main() {
  group('the client checks evidence by the server’s rules', () {
    test('an image, a PDF, a PGN and a text file are taken', () {
      final selection = checkAppealEvidence([
        _file('board.png'),
        _file('photo.JPG'),
        _file('study.pdf'),
        _file('prep.pgn'),
        _file('notes.txt'),
      ], alreadyChosen: 0);

      expect(selection.rejected, isEmpty);
      expect(selection.accepted.map((file) => file.contentType), [
        'image/png',
        'image/jpeg',
        'application/pdf',
        'text/plain',
        'text/plain',
      ]);
    });

    test('a file over 10 MB is left out, and one of exactly 10 MB is not', () {
      final selection = checkAppealEvidence([
        _file('big.pdf', size: appealMaxFileBytes + 1),
        _file('cap.pdf', size: appealMaxFileBytes),
      ], alreadyChosen: 0);

      expect(selection.accepted.map((file) => file.name), ['cap.pdf']);
      expect(selection.rejected.single.name, 'big.pdf');
      expect(
        selection.rejected.single.reason,
        AppealEvidenceRejectionReason.tooLarge,
      );
    });

    test('a kind the server refuses is left out', () {
      final selection = checkAppealEvidence([
        _file('clip.mp4'),
        _file('tool.exe'),
        _file('vector.svg'),
        _file('no-extension'),
      ], alreadyChosen: 0);

      expect(selection.accepted, isEmpty);
      expect(selection.rejected.map((rejection) => rejection.reason).toSet(), {
        AppealEvidenceRejectionReason.wrongType,
      });
    });

    test('an empty file is left out', () {
      final selection = checkAppealEvidence([
        _file('empty.txt', size: 0),
      ], alreadyChosen: 0);

      expect(
        selection.rejected.single.reason,
        AppealEvidenceRejectionReason.empty,
      );
    });

    test('past the fifth file the rest are left out', () {
      final selection = checkAppealEvidence([
        _file('four.png'),
        _file('five.png'),
        _file('six.png'),
      ], alreadyChosen: 3);

      expect(selection.accepted.map((file) => file.name), [
        'four.png',
        'five.png',
      ]);
      expect(selection.rejected.single.name, 'six.png');
      expect(
        selection.rejected.single.reason,
        AppealEvidenceRejectionReason.tooMany,
      );
    });
  });
}
