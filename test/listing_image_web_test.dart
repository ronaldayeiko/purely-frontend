@TestOn('browser')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marketplace_app/widgets/listing_image.dart';

void main() {
  testWidgets('listing image handles web file paths without assertions',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ListingImage(source: 'blob:http://localhost/image'),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
