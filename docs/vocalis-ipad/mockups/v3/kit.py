"""What v3 changes in the shared styles and components. See build.py.

The rule every component follows: a capsule or circle with a light fill and an outline can be
tapped. Nothing else has that shape. Information is flat, square-cornered text in a frame."""
from parts import CSS as BASE, ic, level, rail

CSS = BASE + """
/* v3 tokens: the status fill and its frame, and the two zones. */
.cv,.sub{--st:#E4E8EF;--stl:#AEB8C7;--them:#FFFFFF;--you:#E4EDFB;--youl:#A9C3EC}
.dark{--st:#0B0E12;--stl:#4A5565;--them:#1C2128;--you:#16243B;--youl:#36558A}
.hc{--st:#FFFFFF;--stl:#4A5260;--them:#FFFFFF;--you:#FFFFFF;--youl:#0B3F94}
/* Anything that can be tapped: light fill, outline, capsule. */
.b{background:var(--sf);box-shadow:inset 0 0 0 1.500px var(--bd)}
.b.pri{box-shadow:none}
.b.gl{background:var(--lens);box-shadow:inset 0 0 0 1.500px var(--bd)}
.b.redf{box-shadow:none}
.b.lk{background:transparent;box-shadow:none;text-decoration:underline;text-underline-offset:4px;
  text-decoration-thickness:1.500px}
.b.stk2{flex-direction:column;gap:6px;font-size:14px;line-height:16px;height:88px;padding:0 6px;
  border-radius:26px;white-space:normal;text-align:center}
.b.on{background:var(--as);box-shadow:inset 0 0 0 2.500px var(--pr);color:var(--pr)}
.b.on span{color:var(--tx)}
/* Zone 1. How it is going: flat, framed, no plates, no shadow, small corners. */
.top{display:flex;gap:14px;flex:none;align-items:stretch}
.status{flex:1;min-width:0;background:var(--st);border:2px solid var(--stl);border-radius:14px;
  padding:10px 16px 12px;display:flex;flex-direction:column;justify-content:space-between;gap:10px}
.status .hd{display:flex;align-items:baseline;gap:8px}
.status .bd2{display:flex;align-items:stretch;gap:14px}
.status .it{display:flex;flex-direction:column;justify-content:center;min-width:0}
.status .it+.it{border-left:2px solid var(--stl);padding-left:16px}
.status .val{display:flex;align-items:center;gap:8px;font:700 20px/26px Inter;letter-spacing:-.018em;white-space:nowrap}
.status .q{font:500 16px/20px Inter;color:var(--t2);letter-spacing:0}
.ctl{border-radius:34px;padding:8px;display:flex;gap:8px;align-items:center;flex:none}
/* Zones 2 and 3: two containers, each with its own ground. */
.zones{flex:1;min-height:0;display:grid;grid-template-columns:404px 1fr;grid-template-rows:minmax(0,1fr);gap:14px}
.zone{border-radius:28px;padding:15px 18px 16px;min-height:0;overflow:hidden;display:flex;flex-direction:column;gap:10px}
.zone.them{background:var(--them);box-shadow:var(--csh)}
.dark .zone.them{box-shadow:inset 0 0 0 1px rgba(255,255,255,.07)}
.zone.you{background:var(--you);box-shadow:inset 0 0 0 2px var(--youl)}
.hc .zone{box-shadow:inset 0 0 0 2px var(--bd)}
.hc .zone.you{box-shadow:inset 0 0 0 3px var(--pr)}
.zt{display:flex;align-items:baseline;gap:8px;flex:none}
.now{font:700 27px/33px Inter;letter-spacing:-.022em}
.how{font:400 18px/25px Inter;letter-spacing:-.01em;margin-top:4px}
.ask{background:var(--st);border-radius:14px;padding:12px 16px 14px;flex:none}
.hc .ask{box-shadow:inset 0 0 0 2px var(--bd)}
.zone .stream{padding:0 2px;gap:12px;justify-content:flex-start;-webkit-mask-image:none;mask-image:none}
.zone .me{border-radius:18px 18px 4px 18px}
.dark .me{background:#22375B}
.sent{background:var(--sf);border-radius:18px;padding:14px 14px 14px 18px}
.dark .sent{box-shadow:inset 0 0 0 1px rgba(255,255,255,.08)}
.hc .sent{box-shadow:inset 0 0 0 2px var(--bd)}
.sent .t{margin:0 0 12px;font-size:22px;line-height:29px}
.ans{display:grid;grid-template-columns:1fr 1fr;gap:12px}
.ans .b{height:86px;font-size:21px;white-space:normal;line-height:25px;border-radius:43px;padding:0 22px;gap:12px}
.dock .field{white-space:nowrap;font-size:20px}
.dock .vr{width:2px;height:44px;background:var(--ln);border-radius:1px;margin:0 2px}
.line1{display:flex;align-items:center;gap:12px;background:var(--sf);border-radius:16px;padding:8px 8px 8px 16px}
.hc .line1{box-shadow:inset 0 0 0 2px var(--bd)}
.kb{background:var(--se);border-radius:22px 22px 0 0;padding:12px 14px;display:flex;flex-direction:column;gap:9px}
.kb div{display:flex;gap:9px;flex:1}
.kb i{flex:1;font:500 21px/1 Inter;background:var(--sf);border-radius:9px;display:grid;place-items:center;
  color:var(--tx);box-shadow:0 1px 1px rgba(0,0,0,.25)}
"""


def page(title, width, height, theme, body):
  """A full HTML document: a label strip, then the screen at width x height."""
  cls = theme if theme == "raw" else "cv " + theme
  return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Mockup v3: {title}</title>
<style>{CSS}</style>
</head>
<body>
<div class="mk" style="width:{width}px">MOCKUP v3, not the app. {title}. {width} x {height}. Example text is invented.</div>
<div class="{cls}" style="width:{width}px;height:{height}px">
{body}
</div>
</body>
</html>
"""


NOTICE = "No audio is kept.<br>A short summary is saved."

HEARING = {
  # what the first item of the status says: mark, title, one line another person can read
  "listening": (level((8, 18, 12, 22, 10)), "Listening", NOTICE),
  "you": (level((12, 24, 16, 26, 14)), "Listening to you", NOTICE),
  "speaking": (ic("speak", 26), "Vocalis is speaking", "It does not listen<br>while it speaks."),
  "paused": (ic("pause", 26), "Paused", "Nothing is being<br>heard."),
  "message": (ic("paste", 26), "Message", "Microphone off.<br>Nothing is sent."),
  "off": (ic("mic", 26), "Not listening", "The microphone is off."),
}

GLYPHS = {"Positive": "g-positive", "Negative": "g-negative", "Neutral": "g-neutral", "Unclear": "g-unclear",
          "Formal": "g-formal", "Casual": "g-casual"}


def item(label, word, qual=""):
  """"probably" stands beside the label, so a longer word never changes the height of the frame."""
  q = f", {qual}" if qual else ""
  return (f'<div class="it" style="width:144px;flex:none"><div class="s">{label}{q}</div>'
          f'<div class="val">{ic(GLYPHS[word], 26)}{word}</div></div>')


def status(hearing="listening", tone=("Neutral", ""), style="Formal", why_open=False, message=False, simple=False, style_css=""):
  """Zone 1. Text and shapes only. The one thing to tap, "Why?", is drawn as every other button is."""
  mark, title, line = HEARING[hearing]
  first = (f'<div class="it" style="width:{"100%" if simple else "216px"};flex:none"><div class="val">{mark}{title}</div>'
           f'<div class="s" style="color:var(--tx);line-height:20px">{line}</div></div>')
  if simple:
    rest, line = "", line.replace("<br>", " ")
    first = first.replace(HEARING[hearing][2], line)
  elif tone:
    why = f'<span class="b s48{" on" if why_open else ""}" style="align-self:center;margin-left:auto">Why?</span>'
    rest = item("Tone", *tone) + item("Style", style) + why
  else:
    rest = '<div class="it"><div class="s" style="color:var(--tx)">Not enough words yet<br>to read tone and style.</div></div>'
  words = "the words" if message else "everyone’s words"
  note = "" if simple else f"read from {words}. It can be wrong"
  name = "How their message sounds" if message else "How it is going"
  return (f'<section class="status" aria-label="{name}" style="min-height:130px;{style_css}"><div class="hd"><h2 class="h2">{name}</h2>'
          f'<span class="s">{note}</span></div><div class="bd2">{first}{rest}</div></section>')


def controls(paused=False, ending=False, horizontal=False, less=False):
  """Next to the status, never inside it: what acts on the whole conversation."""
  size = "b gl" if horizontal else "b gl stk2"
  w = "flex:1" if horizontal else "width:84px"
  pause = ("play", "Resume listening") if paused else ("pause", "Pause listening")
  end = size.replace("gl", "on") if ending else size
  return (f'<div class="ctl g" aria-label="Conversation controls">'
          f'<span class="{size}" style="{w}">{ic(pause[0], 24)}{pause[1]}</span>'
          f'<span class="{size}" style="{w}">{ic("quiet", 24)}{"Show more" if less else "Show less"}</span>'
          f'<span class="{size}" style="{w}">{ic("bubbleyou", 24)}How you answer</span>'
          f'<span class="{end}" style="{w}">{ic("x", 24)}<span>End</span></span></div>')


def asked(text, note="They asked you", button=True, multiple=None):
  no = '<span class="b s44">Not for me</span>' if button else ""
  body = multiple or f'<div class="t" style="font-size:22px;line-height:29px">“{text}”</div>'
  return (f'<section class="ask" aria-label="{note}"><div class="row" style="min-height:30px;margin-bottom:4px">'
          f'<span class="row gr" style="gap:8px">{ic("bubbleq", 22)}<b class="h3">{note}</b></span>{no}</div>{body}</section>')


def said(lines, ask="", title="What was said", note="their words are not kept", extra="", foot=""):
  """Zone 2. Theirs on the leading side, yours on the trailing side in the colour of zone 3.
  In the order it was said: the question box is the last line, not lifted to the top."""
  out = ""
  for who, text in lines:
    if who.startswith("You"):
      out += f'<div class="me"><div class="s">{who}</div><div class="cap">{text}</div></div>'
    else:
      out += f'<div style="max-width:92%"><div class="s">{who}</div><div class="cap">{text}</div></div>'
  return (f'<section class="zone them" aria-label="{title}"><div class="zt"><h2 class="h2">{title}</h2>'
          f'<span class="s">{note}</span></div>{extra}<div class="stream">{out}{ask}</div>{foot}</section>')


def answer(now, how="", body="", foot="", style=""):
  """Zone 3. The title never changes. The large line says which moment it is and what a tap does."""
  h = f'<div class="how">{how}</div>' if how else ""
  f = f'<div style="margin-top:auto">{foot}</div>' if foot else ""
  return (f'<section class="zone you" aria-label="Your answer" style="{style}"><div class="zt"><h2 class="h2">Your answer</h2></div>'
          f'<div><div class="now">{now}</div>{h}</div>{body}{f}</section>')


def sentence(tag, note, text, best=False, own="speak", more=True, compact=False, copy_first=False):
  """One wording. The buttons say what happens to this sentence."""
  names = {"speak": ("speak", "Speak"), "show": ("expand", "Show large")}
  icon, name = names[own]
  s = " s48" if compact else ""
  first = f'<span class="b{" pri" if best and not copy_first else ""}{s}" style="min-width:140px">{ic(icon)}{name}</span>'
  copy = f'<span class="b{" pri" if best and copy_first else ""}{s}"{" style=min-width:140px" if copy_first else ""}>{ic("copy")}Copy</span>'
  acts = (copy + first) if copy_first else (first + copy)
  dots = f'<span class="b{s}">{ic("more")}More</span>' if more else ""
  return (f'<div style="flex:none"><div class="row" style="gap:8px;align-items:baseline;padding:0 4px 7px"><h3 class="h3">{tag}</h3>'
          f'<span class="sp"></span><span class="s" style="color:var(--tx)">{note}</span></div>'
          f'<article class="sent"><div class="t">{text}</div>'
          f'<div class="row" style="gap:8px">{acts}<span class="sp"></span>{dots}</div></article></div>')


def sub(title, note=""):
  n = f'<span class="s">{note}</span>' if note else ""
  return f'<div class="row" style="gap:8px;align-items:baseline;padding:2px 4px 0"><b class="h3">{title}</b>{n}</div>'


def dock(voice="ready", speaking=False, width=None, own="speak"):
  """The same five buttons in the same places in every moment.
  The mark on "I need a moment" says what a tap does: speaks it, or shows it large."""
  mark = "speak" if own == "speak" else "expand"
  stop = (f'<span class="b redf s72">{ic("stop", 28)}Stop voice</span>' if speaking
          else f'<span class="b gl s72 dim">{ic("stop", 28)}Stop voice</span>')
  mic = level((12, 28, 18, 32, 14)) if voice == "on" else ic("mic", 28)
  v = "b on s72" if voice == "on" else "b gl s72"
  small = width == "medium"
  moment = (f'<span class="b gl stk s72" style="width:104px;font-size:14px;line-height:16px;white-space:normal;text-align:center">{ic(mark, 24)}I need a moment</span>'
            if small else f'<span class="b gl s72">{ic(mark, 28)}I need a moment</span>')
  typ = (f'<span class="b gl stk s72" style="width:76px;font-size:14px">{ic("keyboard", 26)}Type</span>'
         if small else f'<span class="b gl s72">{ic("keyboard", 28)}Type</span>')
  if small:
    stop = (stop.replace(" s72", " stk s72").replace(ic("stop", 28), ic("stop", 24))
            .replace('">', '" style="width:92px;font-size:14px">', 1))
  return (f'<div class="dockw"><div class="dock g" aria-label="Always here">'
          f'<span class="b gl stk s72" style="width:96px;font-size:14px;line-height:15px;white-space:normal;text-align:center">{ic("tiles", 24)}Say a phrase</span>{moment}'
          f'<span class="vr"></span>{typ}'
          f'<span class="{v}">{mic}<span>Answer by voice</span></span>'
          f'<span class="vr"></span>{stop}</div></div>')


def screen(top, zone2, zone3, bottom, active="Talk"):
  return f"""{rail(active)}
<main class="ct" style="gap:14px">
<div class="top">{top}</div>
<div class="zones">{zone2}{zone3}</div>
{bottom}
</main>"""


def urgent_small():
  """Narrow windows: Urgent at the top trailing corner, with its name."""
  return (f'<div class="g b stk" style="width:68px;height:60px;border-radius:22px;flex:none;color:var(--er);'
          f'font-weight:700;box-shadow:var(--gsh),inset 0 0 0 2px var(--er)">{ic("urgent", 24)}Urgent</div>')
