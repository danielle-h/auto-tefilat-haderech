"""Add a title, subtitle and phone frame to Play store screenshots.

Reads play-screenshots/en and play-screenshots/he (1080x2160 screen captures)
and writes play-screenshots/en-captioned and play-screenshots/he-captioned.
Captions are in CAPTIONS below; edit them there.

Needs: pip install pillow python-bidi
Uses the Segoe UI fonts that come with Windows.

Usage: python tools/caption_screenshots.py [play-screenshots dir]
"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from bidi.algorithm import get_display

REPO = Path(__file__).resolve().parent.parent
W, H = 1080, 2160
FONT_B = "C:/Windows/Fonts/segoeuib.ttf"
FONT_R = "C:/Windows/Fonts/segoeui.ttf"

CAPTIONS = {
    "en": [
        ("1-home.png", "The full traveler's prayer", "Recite it now, or set a time"),
        ("2-recite-later.png", "Set it before you leave", "From 5 minutes up to 2 hours"),
        ("3-scheduled.png", "It plays on the road", "Never before the time you chose"),
        ("4-dark-mode.png", "Dark mode", "Easy on the eyes at night"),
        ("5-settings.png", "Your voice, your language", "A woman's or a man's voice, or your own recording"),
        ("6-settings-dark.png", "Questions or ideas?", "Contact me or join the beta testers"),
        ("7-notification.png", "Stop it from the notification", "No need to open the app"),
    ],
    "he": [
        ("1-home.png", "תפילת הדרך המלאה", "להשמיע עכשיו, או לקבוע זמן"),
        ("2-recite-later.png", "קובעים לפני היציאה", "מ־5 דקות ועד שעתיים"),
        ("3-scheduled.png", "התפילה מושמעת בדרך", "אף פעם לא לפני הזמן שבחרתם"),
        ("4-dark-mode.png", "מצב כהה", "נוח לעיניים בלילה"),
        ("5-settings.png", "הקול שלכם, השפה שלכם", "קול אישה, קול גבר או הקלטה שלכם"),
        ("6-notification.png", "עוצרים מההתראה", "בלי לפתוח את האפליקציה"),
    ],
}


def background():
    # The app icon's Ashdod sunset, enlarged to fill the screenshot and softened.
    src = Image.open(REPO / "playstore-icon.png").convert("RGB")
    src = src.crop((10, 10, 502, 502))
    s = H / src.height
    big = src.resize((int(src.width * s), H), Image.LANCZOS)
    left = (big.width - W) // 2
    img = big.crop((left, 0, left + W, H)).filter(ImageFilter.GaussianBlur(6))
    # Lighten the top so the dark caption text stays readable.
    veil = Image.new("RGB", (W, H), (235, 228, 220))
    m = Image.linear_gradient("L").resize((W, H)).point(lambda v: max(0, 150 - v))
    img.paste(veil, mask=m)
    return img


def text_center(draw, y, text, font, fill, rtl):
    s = get_display(text) if rtl else text
    w = draw.textlength(s, font=font)
    draw.text(((W - w) / 2, y), s, font=font, fill=fill)


def fit_font(draw, text, path, size, max_w, rtl):
    s = get_display(text) if rtl else text
    while draw.textlength(s, font=ImageFont.truetype(path, size)) > max_w and size > 30:
        size -= 2
    return ImageFont.truetype(path, size)


def compose(src, title, sub, rtl, out):
    bg = background()
    d = ImageDraw.Draw(bg)
    text_center(d, 90, title, fit_font(d, title, FONT_B, 86, W - 100, rtl), (25, 25, 25), rtl)
    text_center(d, 215, sub, fit_font(d, sub, FONT_R, 50, W - 120, rtl), (40, 40, 40), rtl)

    shot = Image.open(src).convert("RGB")
    sw = 820
    sh = int(shot.height * sw / shot.width)
    shot = shot.resize((sw, sh), Image.LANCZOS)
    bezel, r_out, r_in = 26, 90, 66
    fw, fh = sw + 2 * bezel, sh + 2 * bezel
    fx, fy = (W - fw) // 2, H - fh - 40

    shadow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(shadow).rounded_rectangle([fx + 10, fy + 20, fx + fw + 10, fy + fh + 20], r_out, fill=120)
    bg.paste((0, 0, 0), mask=shadow.filter(ImageFilter.GaussianBlur(25)))

    d = ImageDraw.Draw(bg)
    d.rounded_rectangle([fx, fy, fx + fw, fy + fh], r_out, fill=(18, 18, 20), outline=(70, 70, 75), width=3)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw, sh], r_in, fill=255)
    bg.paste(shot, (fx + bezel, fy + bezel), mask)
    bg.save(out)


if __name__ == "__main__":
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO / "play-screenshots"
    for lang, items in CAPTIONS.items():
        outdir = root / f"{lang}-captioned"
        outdir.mkdir(exist_ok=True)
        for name, title, sub in items:
            compose(root / lang / name, title, sub, lang == "he", outdir / name)
            print(outdir / name)
