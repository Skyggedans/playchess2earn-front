import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';

void main() {
  test('repBandFor maps scores to bands inclusive of the floor', () {
    expect(repBandFor(100).label, 'Excellent');
    expect(repBandFor(90).label, 'Excellent');
    expect(repBandFor(89).label, 'Good');
    expect(repBandFor(70).label, 'Good');
    expect(repBandFor(69).label, 'Warning');
    expect(repBandFor(50).label, 'Warning');
    expect(repBandFor(49).label, 'Restricted');
    expect(repBandFor(30).label, 'Restricted');
    expect(repBandFor(29).label, 'Suspended');
    expect(repBandFor(0).label, 'Suspended');
  });
}
