#!/usr/bin/env python3
"""Regression checks for the generated bilingual landing pages."""
from html.parser import HTMLParser
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent.parent


class PageParser(HTMLParser):
    def __init__(self):
        super().__init__()
        self.html_attrs = {}
        self.tags = {}
        self.controls = []
        self.images = []
        self.active_controls = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        self.tags.setdefault(tag, []).append(attrs)
        if tag == "html":
            self.html_attrs = attrs
        if tag == "img":
            self.images.append(attrs)
        if tag in {"a", "summary", "button", "input", "select", "textarea"}:
            item = {"tag": tag, "attrs": attrs, "text": []}
            self.controls.append(item)
            self.active_controls.append(item)

    def handle_endtag(self, tag):
        for index in range(len(self.active_controls) - 1, -1, -1):
            if self.active_controls[index]["tag"] == tag:
                del self.active_controls[index:]
                break

    def handle_data(self, data):
        for item in self.active_controls:
            item["text"].append(data)


def fail(message):
    print(f"FAIL: {message}", file=sys.stderr)
    raise SystemExit(1)


def color(value):
    value = value.strip().lower()
    if not re.fullmatch(r"#[0-9a-f]{6}", value):
        fail(f"expected six-digit hex color, got {value!r}")
    return tuple(int(value[i:i + 2], 16) / 255 for i in (1, 3, 5))


def luminance(value):
    channels = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color(value)]
    return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]


def ratio(foreground, background):
    high, low = sorted((luminance(foreground), luminance(background)), reverse=True)
    return (high + 0.05) / (low + 0.05)


def css_variables(css):
    roots = re.findall(r":root\{([^}]*)\}", css)
    if len(roots) < 2:
        fail("expected light and dark :root palettes")
    palettes = []
    for declarations in roots[:2]:
        palettes.append(dict(re.findall(r"--([\w-]+):([^;]+)", declarations)))
    return palettes


def check_page(path, language, direction, skip_text, nav_label, accessibility_path):
    html = path.read_text(encoding="utf-8")
    parser = PageParser()
    parser.feed(html)
    parser.close()

    if parser.html_attrs.get("lang") != language or parser.html_attrs.get("dir") != direction:
        fail(f"{path.relative_to(ROOT)} must declare lang={language!r} and dir={direction!r}")
    if len(parser.tags.get("header", [])) != 1 or len(parser.tags.get("nav", [])) != 1:
        fail(f"{path.relative_to(ROOT)} must have one header and one navigation landmark")
    if parser.tags["nav"][0].get("aria-label") != nav_label:
        fail(f"{path.relative_to(ROOT)} navigation landmark must have its localized accessible label")
    if len(parser.tags.get("main", [])) != 1:
        fail(f"{path.relative_to(ROOT)} must have exactly one main landmark")
    main = parser.tags["main"][0]
    if main.get("id") != "main" or main.get("tabindex") != "-1":
        fail(f"{path.relative_to(ROOT)} main landmark must be the skip-link focus target")
    if len(parser.tags.get("h1", [])) != 1:
        fail(f"{path.relative_to(ROOT)} must have exactly one h1")
    skip_links = [c for c in parser.controls if c["attrs"].get("class") == "skip-link"]
    if len(skip_links) != 1 or "".join(skip_links[0]["text"]).strip() != skip_text:
        fail(f"{path.relative_to(ROOT)} must include one localized skip link")
    for control in parser.controls:
        attrs = control["attrs"]
        name = "".join(control["text"]).strip() or attrs.get("aria-label", "").strip() or attrs.get("title", "").strip()
        if not name:
            fail(f"unnamed {control['tag']} in {path.relative_to(ROOT)}")
    if not parser.images or any(not image.get("alt", "").strip() for image in parser.images):
        fail(f"all images in {path.relative_to(ROOT)} must have non-empty alt text")
    if accessibility_path not in html:
        fail(f"{path.relative_to(ROOT)} must link to {accessibility_path}")
    if "direction:ltr" not in html:
        fail(f"{path.relative_to(ROOT)} must keep code blocks left-to-right")
    return html


def main():
    en = check_page(ROOT / "site/index.html", "en", "ltr", "Skip to main content",
                    "Language and site navigation", "ACCESSIBILITY.md")
    ar = check_page(ROOT / "site/ar/index.html", "ar", "rtl", "تخطّ إلى المحتوى الرئيسي",
                    "التنقل بين اللغة والموقع", "ACCESSIBILITY.ar.md")
    style_match = re.search(r"<style>(.*?)</style>", en, re.S)
    ar_style_match = re.search(r"<style>(.*?)</style>", ar, re.S)
    if not style_match or not ar_style_match or style_match.group(1) != ar_style_match.group(1):
        fail("English and Arabic pages must use the same shared stylesheet")
    css = style_match.group(1)
    if ":focus-visible{outline:3px solid var(--accent2);outline-offset:2px}" not in css:
        fail("a visible focus-visible outline must be present")
    if "@media (prefers-reduced-motion:reduce){html{scroll-behavior:auto}}" not in css:
        fail("reduced-motion preference must disable smooth scrolling")

    light, dark = css_variables(css)
    for name, palette in (("light", light), ("dark", dark)):
        for foreground, background, label in (
            (palette["fg"], palette["bg"], "body text/background"),
            (palette["muted"], palette["bg"], "muted text/background"),
            (palette["muted"], palette["card"], "muted text/card"),
            (palette["accent2"], palette["bg"], "link and focus color/background"),
            ("#ffffff", palette["accent"], "primary button text/background"),
        ):
            measured = ratio(foreground, background)
            if measured < 4.5:
                fail(f"{name} {label} contrast is {measured:.2f}:1, below 4.5:1")

    print("PASS: bilingual accessibility semantics, names, alt text, keyboard affordances, reduced motion, and AA text contrast")


if __name__ == "__main__":
    main()
