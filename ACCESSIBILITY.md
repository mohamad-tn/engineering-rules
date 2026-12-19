# Accessibility

The English and Arabic landing pages were audited in Chromium on 2026-12-15. The checks covered keyboard navigation, disclosure controls, light and dark color schemes, and reduced-motion emulation.

## Verified on both landing pages

- The first Tab stop is a visible “Skip to main content” link. Pressing Enter moves focus to the page’s main landmark.
- Links and FAQ disclosure summaries have visible text names. The navigation landmark has a language-specific accessible label, and the page has one main landmark and one level-one heading.
- Keyboard focus has a 3-pixel outline with a 2-pixel offset. The focus indicator contrasts with each page background.
- The FAQ disclosure controls open and close with keyboard input.
- Images have non-empty alternative text. The HTML declares the page language and direction. Code blocks stay left-to-right on the Arabic page.
- The landing page honors `prefers-reduced-motion: reduce` by disabling smooth scrolling.
- Normal text contrast meets 4.5:1 in the checked light and dark palettes. White text on the dark green primary button has a contrast ratio of 4.63:1.

This verification covers the two generated landing pages. It is not a full WCAG conformance assessment or a screen-reader compatibility report.
