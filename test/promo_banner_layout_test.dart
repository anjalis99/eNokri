import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/shared/promo_banner_layout.dart';

void main() {
  test('1200x840 employer banner fills the card without cropping', () {
    const artwork = Size(1200, 840);
    const screens = <double>[320, 360, 390, 412, 600, 800, 1024];
    for (final screen in screens) {
      final width = screen - (PromoBannerLayout.horizontalPadding * 2);
      final height = PromoBannerLayout.heightForWidth(
        width,
        PromoBannerLayout.employerAspect,
      );
      final fit = applyBoxFit(BoxFit.contain, artwork, Size(width, height));

      expect(height, closeTo(width * 0.7, 0.001));
      expect(fit.source, artwork);
      expect(fit.destination.width, closeTo(width, 0.001));
      expect(fit.destination.height, closeTo(height, 0.001));
    }
  });

  test('1200x600 banner stays 2:1 after 16 dp side padding', () {
    const screens = <double>[320, 360, 375, 390, 412, 600, 800, 1024];
    for (final screen in screens) {
      final cardWidth =
          screen - (PromoBannerLayout.horizontalPadding * 2);
      final height = PromoBannerLayout.heightForWidth(
        cardWidth,
        PromoBannerLayout.fallbackAspect,
      );
      expect(PromoBannerLayout.fallbackAspect, 2.0);
      expect(height, closeTo(cardWidth / 2, 0.001));
      expect(cardWidth / height, closeTo(2.0, 0.001));
    }
  });

  testWidgets('cover-fit 1200x600 banner fills the card width',
      (tester) async {
    const screen = 360.0;
    final cardWidth =
        screen - (PromoBannerLayout.horizontalPadding * 2);
    final height = PromoBannerLayout.heightForWidth(
      cardWidth,
      PromoBannerLayout.fallbackAspect,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: screen,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PromoBannerLayout.horizontalPadding,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    PromoBannerLayout.borderRadius,
                  ),
                  child: SizedBox(
                    width: cardWidth,
                    height: height,
                    child: const FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(width: 1200, height: 600),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final box = tester.getSize(find.byType(FittedBox));
    expect(box.width, cardWidth);
    expect(box.height, height);
    expect(box.width / box.height, closeTo(2.0, 0.001));
  });
}
