"""Generate the wordmark, app icon layers and synthesized audio."""
from pathlib import Path
import math
import struct
import wave
from PIL import Image, ImageDraw, ImageFont, ImageFilter

root = Path(__file__).resolve().parents[1]
assets = root / "assets"
art = assets / "icons"
logo = assets / "logos"
navy = "#101629"
mark = Image.new("RGBA", (1024, 1024))
d = ImageDraw.Draw(mark)
for x, y, color in [(244, 275, "#57f5da"), (428, 275, "#ada3ff"),
                     (612, 275, "#ada3ff"), (244, 375, "#57f5da")]:
    d.rounded_rectangle((x, y, x + 158, y + 73), 20, fill=color)
    d.line((x + 18, y + 14, x + 140, y + 14), fill="#e2fbff", width=4)
for points in [[(465, 378), (533, 371), (510, 425)],
               [(638, 379), (686, 412), (662, 468)],
               [(746, 424), (773, 449), (727, 472)]]:
    d.polygon(points, fill="#ada3ff")
glow = Image.new("RGBA", mark.size)
ImageDraw.Draw(glow).ellipse((500, 390, 656, 546), fill="#57f5da")
mark.alpha_composite(glow.filter(ImageFilter.GaussianBlur(36)))
d.ellipse((533, 423, 623, 513), fill="#f0ffff")
d.rounded_rectangle((351, 625, 700, 669), 22, fill="#57f5da")
mark.save(art / "adaptive.png")
if not (art / "icon.png").exists():
    icon = Image.new("RGBA", mark.size, navy)
    icon.alpha_composite(mark)
    icon.convert("RGB").save(art / "icon.png")

title = Image.new("RGBA", (900, 410))
title.alpha_composite(mark.crop((225, 250, 800, 695)).resize((338, 262), Image.Resampling.LANCZOS), (281, 0))
d = ImageDraw.Draw(title)
font = ImageFont.truetype("DejaVuSans-Bold.ttf", 81)
d.text((450, 309), "PRISM BREAKER", font=font, fill="#eef5ff", anchor="mm")
d.rounded_rectangle((355, 373, 545, 380), 4, fill="#57f5da")
title.save(logo / "logo.png")
title.resize((450, 205), Image.Resampling.LANCZOS).save(logo / "logo-small.png")
title.resize((675, 308), Image.Resampling.LANCZOS).save(logo / "logo-splash.png")
(logo / "logo.svg").write_text('''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 900 410" role="img" aria-label="Prism Breaker logo">
<g transform="translate(281 0) scale(.588) translate(-225 -250)">
<g fill="#57f5da"><rect x="244" y="275" width="158" height="73" rx="20"/><rect x="244" y="375" width="158" height="73" rx="20"/><rect x="351" y="625" width="349" height="44" rx="22"/></g>
<g fill="#ada3ff"><rect x="428" y="275" width="158" height="73" rx="20"/><rect x="612" y="275" width="158" height="73" rx="20"/><path d="m465 378 68 -7 -23 54z m173 1 48 33 -24 56z m108 45 27 25 -46 23z"/></g>
<circle cx="578" cy="468" r="45" fill="#f0ffff"/></g>
<text x="450" y="336" text-anchor="middle" font-family="DejaVu Sans,sans-serif" font-weight="bold" font-size="81" fill="#eef5ff">PRISM BREAKER</text>
<rect x="355" y="373" width="190" height="7" rx="4" fill="#57f5da"/></svg>
''', encoding="utf-8")

rate = 22050
def audio(name, duration, sample):
    with wave.open(str(assets / "sounds" / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        file.writeframes(b"".join(struct.pack("<h", round(32767 * sample(i / rate)))
                                  for i in range(round(duration * rate))))

for name, notes, duration in [
    ("button", [523], .07), ("paddle", [220], .075), ("hit", [390], .075),
    ("broken", [587, 784], .14), ("lost", [329, 196], .32),
    ("complete", [392, 494, 587, 784], .66),
]:
    length = duration / len(notes)
    def effect(t, notes=notes, length=length):
        index = int(t / length)
        beat = t % length
        envelope = min(beat / .008, 1) * (1 - beat / length) ** 2
        return .24 * envelope * math.sin(2 * math.pi * notes[index] * beat)
    audio(name, duration, effect)

def music(t):
    chords = [(131, 196, 262, 311), (104, 156, 208, 262),
              (117, 175, 233, 294), (98, 147, 196, 247)]
    chord = chords[int(t / 4) % 4]
    beat = t % .5
    note = chord[int(t * 2) % 4]
    pad = t % 4
    return (.14 * math.sin(2 * math.pi * note * beat) * min(beat * 35, 1)
            * (1 - beat * 2) ** 2 + .08 * math.sin(math.pi * pad / 4)
            * math.sin(2 * math.pi * chord[0] * pad))
audio("music", 16, music)
