"""The v2 mockup screens. Each entry: name -> (title, width, height, theme, body). See build.py."""
from parts import (NOTICE, band, convbar, dock, ic, level, nowspeaking, rail, reading, reply,
                   searchfield, setting, tabs, tip, title_bar, toggle, urgent_only, zone_head)

SCREENS = {}

ASKED = "Can you come on Friday at ten instead?"
OWN = ("Your words", "may sound sharp", "No. Not Friday. I told you.")
BEST = ("Suggested", "clear and calm", "Friday does not work for me. I did say that before.")
SOFT = ("Softer", "warm", "I’m sorry, Friday does not work for me, as I said.")
TIP = ("Try a short, calm reply", "A pause is fine too. You do not have to answer now.", "Ask for a pause")

READ_NEG = [
  reading("Tone", "Negative", "g-negative", "probably"),
  reading("Style", "Formal", "g-formal"),
  reading("Sound", "Louder", "g-louder"),
  reading("Waiting", "A question is open", "bubbleq"),
]

LINES = [
  ("They", "Good morning. Thanks for coming in."),
  ("me", "Good morning."),
  ("They", "We need to move your appointment. The doctor is away on Monday."),
  ("They", ASKED),
]


def asked_card(extra="", text=ASKED, label="What was asked"):
  return (f'<section class="c" aria-label="{label}" style="padding:14px 18px;flex:none">'
          f'<div class="row s" style="gap:6px"><span style="color:var(--pr)">{ic("pin", 18)}</span>'
          f'<b style="color:var(--tx)">{label}</b><span class="sp"></span>{extra}</div>'
          f'<div class="t" style="margin-top:4px">“{text}”</div></section>')


def stream(lines, style=""):
  out = ""
  for who, text in lines:
    if who == "me":
      out += (f'<div class="me"><div class="s">You, spoken by Vocalis</div>'
              f'<div class="cap">{text}</div></div>')
    else:
      out += f'<div><div class="s">{who}</div><div class="cap">{text}</div></div>'
  return f'<section class="stream" aria-label="What was said" style="{style}">{out}</section>'


def reply_head(chips=True, title="Your reply"):
  ch = ""
  if chips:
    ch = ('<span class="s" style="margin-right:2px">Different words</span>'
          '<span class="chip">Softer</span><span class="chip">Firmer</span>'
          '<span class="chip">Shorter</span><span class="chip">Clearer</span>')
  return (f'<div class="row" style="height:44px;flex:none;gap:8px"><div class="h2">{title}</div>'
          f'<span class="sp"></span>{ch}</div>')


SAID_HEAD = zone_head("What was said", "not kept")


def left_col(lines=LINES):
  return f'<div class="col" style="gap:8px">{SAID_HEAD}{asked_card()}{stream(lines)}</div>'


def talk_choose(speaking=None, mode_open=False, why="", dock_state="ready", lines=LINES):
  cards = reply(*OWN) + reply(*BEST, best=True, speaking=bool(speaking)) + reply(*SOFT)
  return f"""{rail("Talk")}
<main class="ct">
{convbar(mode_open=mode_open, speaking=speaking)}
{band(READ_NEG, why_open=bool(why))}{why}
<div class="cols">
{left_col(lines)}
<div class="col{" fadeb" if why else ""}" style="gap:10px">{reply_head()}{cards}</div>
</div>
{tip(*TIP)}
{dock(state=dock_state, speaking=speaking)}
</main>"""


SCREENS["talk-choose-landscape"] = (
  "Talk, Choose mode, replies ready, landscape", 1210, 834, "t-neg", talk_choose())
SCREENS["talk-choose-landscape-dark"] = (
  "Talk, Choose mode, dark appearance", 1210, 834, "dark t-neg", talk_choose())
SCREENS["talk-choose-landscape-contrast"] = (
  "Talk, Choose mode, Increase Contrast with Reduce Transparency", 1210, 834, "hc", talk_choose())
SCREENS["talk-speaking-landscape"] = (
  "Talk, the app is speaking: Stop in the dock, and a second Stop at the top; Pause keeps its place", 1210, 834, "t-neg",
  talk_choose(speaking="Friday does not work for me. I did say that before."))

# ---------------------------------------------------------------- Talk, no conversation yet


def fav(text, on=False):
  ring = "box-shadow:inset 0 0 0 2.500px var(--pr),var(--csh);" if on else ""
  icon = level((8, 18, 12, 20, 10)) if on else f'<span class="m">{ic("speak", 22)}</span>'
  return (f'<div class="tile" style="min-height:92px;{ring}"><div class="t">{text}</div>'
          f'<div class="row" style="gap:6px">{icon}</div></div>')


FAVS = ["I need a break", "Please speak slowly", "Thank you", "Can you write that down?",
        "I use this app to talk", "Yes, that is fine"]


def start_tiles(setup=False):
  if setup:
    goals = "".join(f'<span class="chip{" on" if i == 0 else ""}">{g}</span>' for i, g in enumerate(
      ["Be clear", "Keep the peace", "Set a boundary", "Ask for time", "End the conversation"]))
    return f"""<section class="c" aria-label="Start a conversation" style="padding:20px 22px;flex:none">
<div class="row"><div class="h2 gr">Start a conversation</div>
<span class="b out s48">Cancel</span></div>
<div class="row" style="margin-top:12px;gap:20px;align-items:flex-start">
<div class="gr"><div class="h3">Who is it with?</div><div class="s">A label for you. I do not identify anyone.</div>
<div class="field" style="height:56px;margin-top:8px;font-size:19px">Dr. Lima<span class="car"></span></div></div>
<div style="width:520px"><div class="h3">What do you want today?</div><div class="s">It guides the tips. You can change it later.</div>
<div class="row" style="flex-wrap:wrap;gap:8px;margin-top:8px">{goals}</div></div></div>
<hr class="sep" style="margin:16px 0 4px">
{setting("Tell them I am listening", "I say: “I use this app to follow conversations. It keeps no audio.”", True)}
<div class="row" style="margin-top:8px"><div class="s gr">The microphone turns on when you tap Start. It turns off when you pause, end, or leave Vocalis.</div>
<span class="b pri" style="min-width:180px">{ic("mic")}Start</span></div></section>"""
  return f"""<div class="row" style="gap:20px;align-items:stretch;flex:none">
<section class="c gr" style="padding:20px 22px"><div class="h2">Start a conversation</div>
<div class="s" style="margin:6px 0 16px;color:var(--tx)">I listen, show what was said and what was asked, and help with your reply. You tell people I am listening.</div>
<span class="b pri">{ic("mic")}Start a conversation</span></section>
<section class="c gr" style="padding:20px 22px"><div class="h2">Help with a message</div>
<div class="s" style="margin:6px 0 16px;color:var(--tx)">Paste a message someone sent you. I show what was asked and help you answer. No microphone.</div>
<span class="b out">{ic("paste")}Open chat</span></section></div>"""


def talk_idle(setup=False):
  favs = "".join(fav(t) for t in (FAVS[:3] if setup else FAVS))
  hello = ("" if setup else
           '<div style="padding:10px 6px 2px"><div class="h0">Ready when you are</div>'
           '<div class="cap m" style="margin-top:4px">Start a conversation, type, or tap a phrase.</div></div>')
  return f"""{rail("Talk")}
<main class="ct">
{convbar(state="off", kind="idle")}
{hello}
{start_tiles(setup)}
<div class="row" style="height:36px;flex:none;padding:0 6px"><div class="h2 gr">Favourite phrases</div>
<span class="s">Tap one to speak it</span></div>
<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:12px;flex:1;min-height:0;align-content:start;overflow:hidden">{favs}</div>
{dock(state="ready" if setup else "ready", talk="Talk")}
</main>"""


SCREENS["talk-idle-landscape"] = (
  "Talk, no conversation yet", 1210, 834, "", talk_idle())
SCREENS["talk-setup-landscape"] = (
  "Talk, the start card opened in place", 1210, 834, "", talk_idle(setup=True))

# ---------------------------------------------------------------- Mode chooser, in place


def mode_row(icon, name, line, detail, on=False, badge=""):
  radio = (f'<span style="width:28px;height:28px;border-radius:14px;flex:none;display:grid;place-items:center;'
           f'box-shadow:inset 0 0 0 2px var({"--pr" if on else "--bd"});'
           f'background:{"var(--pr)" if on else "transparent"};color:var(--op)">{ic("check", 18) if on else ""}</span>')
  bg = "background:var(--lens);box-shadow:inset 0 0 0 2px var(--pr);" if on else ""
  return (f'<div class="row" style="padding:14px 16px;border-radius:24px;gap:14px;align-items:flex-start;{bg}">'
          f'{radio}<div class="gr"><div class="row" style="gap:8px">{ic(icon, 22)}<span class="h2">{name}</span>{badge}</div>'
          f'<div class="cap" style="font-size:18px;line-height:24px;margin-top:2px">{line}</div>'
          f'<div class="s" style="margin-top:2px">{detail}</div></div></div>')


MODE_PANEL = f"""<div class="scrim" style="background:rgba(20,28,44,.10)"></div>
<section class="panel" aria-label="How I reply" style="position:absolute;right:16px;top:88px;width:470px">
<div class="row" style="padding:4px 8px 8px 14px"><div class="h2 gr">How I reply</div>
<span class="b out s44">{ic("x", 20)}Close</span></div>
{mode_row("list", "Choose", "I show replies. You pick one.", "I never speak without a tap.", on=True)}
{mode_row("sparkle", "Quick", "I speak the suggested reply after you talk.",
          "After 1 second. If I am not sure, I show the choices.")}
{mode_row("live", "Live", "I listen all the time and speak when you stop.",
          "Needs a short set-up so I can tell your voice.", badge='<span class="bdg">Set up first</span>')}
<div class="row s" style="padding:10px 14px 4px">Delays and the “not sure” choice are in Settings.
<span class="sp"></span><b style="color:var(--pr);white-space:nowrap">Open Settings</b></div></section>"""

SCREENS["talk-mode-panel"] = (
  "Talk, the mode chooser grows from its button, in the canvas. It is a solid panel", 1210, 834, "t-neg",
  talk_choose(mode_open=True) + MODE_PANEL)

# ---------------------------------------------------------------- Quick and Live


def ring(seconds="1"):
  return (f'<svg class="ring" viewBox="0 0 72 72" aria-hidden="true"><circle cx="36" cy="36" r="30" fill="none" '
          f'stroke="var(--se)" stroke-width="8"/><circle cx="36" cy="36" r="30" fill="none" stroke="var(--pr)" '
          f'stroke-width="8" stroke-linecap="round" stroke-dasharray="188.500" stroke-dashoffset="62" '
          f'transform="rotate(-90 36 36)"/><text x="36" y="46" text-anchor="middle" font-family="Inter" '
          f'font-weight="700" font-size="28" fill="var(--tx)">{seconds}</text></svg>')


QUICK_CARD = f"""<article class="c best" style="padding:14px 14px 14px 22px;box-shadow:inset 0 0 0 2.500px var(--pr)">
<div class="row s" style="gap:6px"><span style="color:var(--pr)">{ic("sparkle", 18)}</span>
<b style="color:var(--tx)">Suggested</b><span>· clear and calm</span><span class="sp"></span>
<span class="bdg">{ic("check", 16)}Says what you said</span></div>
<div style="font:600 28px/35px Inter;letter-spacing:-.02em;margin:6px 0 10px">{BEST[2]}</div>
<div class="row" style="gap:16px">{ring()}<div class="gr"><div class="h2">Speaking in 1 second</div>
<div class="s">Touch the screen or press any key to stop.</div></div>
<span class="b pri s72" style="min-width:170px">{ic("x", 26)}Cancel</span></div></article>"""


def talk_quick():
  cards = QUICK_CARD + reply(*OWN) + reply(*SOFT)
  return f"""{rail("Talk")}
<main class="ct">
{convbar(mode="Quick")}
{band(READ_NEG)}
<div class="cols">
{left_col()}
<div class="col" style="gap:10px;overflow:hidden">{cards}</div>
</div>
<div class="tip" style="min-height:76px"></div>
{dock()}
</main>"""


SCREENS["talk-quick-landscape"] = (
  "Talk, Quick mode: countdown before speaking", 1210, 834, "t-neg", talk_quick())

LIVE_CARD = f"""<article class="c" style="padding:18px 22px">
<div class="row s" style="gap:6px"><b style="color:var(--tx)">I heard you say</b></div>
<div class="cap m" style="margin-top:2px">no not friday i told you</div>
<hr class="sep" style="margin:14px 0">
<div class="row s" style="gap:8px">{level((8, 18, 12, 20, 10))}<b style="color:var(--tx)">Saying now</b>
<span class="sp"></span><span class="bdg">{ic("check", 16)}Says what you said</span></div>
<div style="font:600 30px/38px Inter;letter-spacing:-.02em;margin-top:6px">{BEST[2]}</div></article>"""


def said_row(text, when):
  return (f'<div class="c row" style="padding:10px 10px 10px 20px"><div class="gr"><div class="s">{when}</div>'
          f'<div class="cap">{text}</div></div><span class="b out s48">That was wrong</span></div>')


def talk_live():
  right = (reply_head(chips=False, title="Your voice") + LIVE_CARD
           + '<div class="s" style="padding:6px 6px 0">Said before</div>'
           + said_row("Good morning.", "2 minutes ago, spoken without a tap"))
  return f"""{rail("Talk")}
<main class="ct">
{convbar(state="live", mode="Live", speaking=BEST[2])}
{band(READ_NEG)}
<div class="cols">
{left_col()}
<div class="col" style="gap:10px">{right}</div>
</div>
{tip(*TIP)}
{dock(state="live", speaking="x")}
</main>"""


SCREENS["talk-live-landscape"] = (
  "Talk, Live mode: listening all the time, speaking now", 1210, 834, "t-neg", talk_live())

# ---------------------------------------------------------------- Chat mode

MESSAGE = ("Hi! Are you still OK to help on Saturday? We start at 9. "
           "Also can you bring the big table? Let me know today please")


def talk_chat():
  readings = [reading("Tone", "Positive", "g-positive", "probably"),
              reading("Style", "Casual", "g-casual"),
              reading("Waiting", "Two questions are open", "bubbleq")]
  left = f"""<section class="c" aria-label="Message you received" style="padding:14px 18px;flex:none">
<div class="row s" style="gap:6px">{ic("paste", 18)}<b style="color:var(--tx)">Message you received</b>
<span class="sp"></span><span class="b out s44">{ic("paste", 20)}Paste another</span></div>
<div class="cap" style="margin-top:6px">{MESSAGE}</div></section>
<section class="c" aria-label="What was asked" style="padding:14px 18px;flex:none">
<div class="row s" style="gap:6px"><span style="color:var(--pr)">{ic("pin", 18)}</span><b style="color:var(--tx)">What was asked</b></div>
<div class="t" style="margin-top:4px">1. “Are you still OK to help on Saturday?”</div>
<div class="t" style="margin-top:4px">2. “Can you bring the big table?”</div>
<div class="s" style="margin-top:6px">They want an answer today.</div></section>"""
  cards = (reply("Your words", "short", "yes saturday ok. no table, no car", copy_first=True)
           + reply("Suggested", "clear and friendly",
                   "Yes, I can help on Saturday at 9. I can’t bring the table, I have no car.",
                   best=True, copy_first=True)
           + reply("Shorter", "direct", "Yes to Saturday. No to the table, sorry.", copy_first=True))
  return f"""{rail("Talk")}
<main class="ct">
{convbar(state="chat", kind="chat")}
{band(readings)}
<div class="cols">
<div class="col">{left}</div>
<div class="col" style="gap:10px">{reply_head()}{cards}</div>
</div>
<div class="tip" style="min-height:58px;padding:0 6px"><span class="s">“Copied” stays on this iPad. Open your chat app and paste. Nothing is sent by Vocalis.</span></div>
{dock(field='yes saturday ok. no table, no car<span class="car"></span>', field_primary=False, field_width=380)}
</main>"""


SCREENS["talk-chat-landscape"] = (
  "Talk, chat: help with a pasted message", 1210, 834, "t-pos", talk_chat())

# ---------------------------------------------------------------- Portrait, compact, large text


def talk_portrait():
  cards = reply(*OWN) + reply(*BEST, best=True) + reply(*SOFT)
  ctl = ('<div class="col" style="gap:6px;grid-row:1 / span 2;grid-column:3;align-items:stretch">'
         '<span class="b s44 out">Why?</span><span class="b s44 lk">Hide</span></div>')
  grid = ('<section class="band" aria-label="How it is going" style="display:grid;'
          'grid-template-columns:1fr 1fr auto;gap:12px 20px;padding:4px 6px">' + "".join(READ_NEG) + ctl + '</section>')
  return f"""{rail("Talk")}
<main class="ct">
{convbar(show_mode=False)}
{grid}
{SAID_HEAD}
{asked_card()}
{stream(LINES[1:], style="flex:1")}
{reply_head()}
{cards}
{tip(*TIP)}
{dock(narrow=True)}
</main>"""


SCREENS["talk-portrait"] = (
  "Talk, portrait: one column, the same order as landscape, the tip above the dock", 834, 1210, "t-neg",
  talk_portrait())


def urgent_small():
  """Compact and large text: Urgent at the top trailing corner, with its name."""
  return (f'<div class="g b stk" style="width:68px;height:60px;border-radius:22px;flex:none;color:var(--er);'
          f'font-weight:700;box-shadow:var(--gsh),inset 0 0 0 2px var(--er)">{ic("urgent", 24)}Urgent</div>')


def talk_compact():
  rd = lambda g, w: f'{ic(g, 22)}<b>{w}</b>'
  strip = (f'<section class="g" aria-label="How it is going" style="border-radius:26px;padding:6px 8px 6px 14px;flex:none">'
           f'<div class="row" style="min-height:42px;gap:8px">{rd("g-negative", "Negative")}{rd("g-formal", "Formal")}'
           f'{rd("g-louder", "Louder")}<span class="sp"></span>{ic("chevd", 22)}</div>'
           f'<hr class="sep"><div class="row" style="min-height:42px;gap:8px"><span style="color:var(--pr)">{ic("bulb", 22)}</span>'
           f'<span class="gr b6">{TIP[0]}</span>{ic("chevr", 22)}</div></section>')
  asked = (f'<section class="c" style="padding:12px 16px;flex:none"><div class="row s" style="gap:6px">'
           f'<span style="color:var(--pr)">{ic("pin", 18)}</span><b style="color:var(--tx)">What was asked</b>'
           f'<span>· a question is open</span></div>'
           f'<div class="cap" style="margin-top:2px">“{ASKED}”</div></section>')
  cards = (reply(*OWN, vertical=True, compact=True) + reply(*BEST, best=True, vertical=True, compact=True))
  cards = cards.replace('<div class="t" style="margin-top:3px">', '<div class="t" style="margin-top:2px;font-size:19px;line-height:25px">')
  bar = (f'<div class="row" style="gap:8px;flex:none;align-items:flex-start">'
         f'<header class="bar g" style="flex:1 1 0;min-width:0;padding:6px 6px 8px 14px;gap:0;flex-direction:column;align-items:stretch;border-radius:26px">'
         f'<div class="row" style="gap:6px">{level((8, 18, 12, 22, 10))}<div class="h3 gr" style="font-size:19px">Listening</div>'
         f'<span class="b gl stk" style="height:52px;width:60px">{ic("pause", 20)}Pause</span>'
         f'<span class="b gl s48 ico" title="More: Quiet screen, How I reply, End">{ic("more")}</span></div>'
         f'<div class="s" style="color:var(--tx);padding:2px 4px 0 0">{NOTICE}</div></header>'
         f'{urgent_small()}</div>')
  dk = (f'<div class="dock g" style="min-height:72px;border-radius:36px;padding:6px;flex:none">'
        f'<span class="b gl stk" style="height:60px;width:64px">{ic("keyboard", 24)}Type</span>'
        f'<span class="b gl talk gr" style="height:60px">{ic("mic", 26)}<span>Talk again</span></span>'
        f'<span class="b gl dim" style="height:60px">{ic("stop", 24)}Stop</span></div>')
  scroll = (f'<div style="flex:1;min-height:0;overflow:hidden;display:flex;flex-direction:column;gap:8px;'
            f'-webkit-mask-image:linear-gradient(to top,transparent 0,#000 26px);mask-image:linear-gradient(to top,transparent 0,#000 26px)">'
            f'{asked}<div class="row" style="flex:none;height:26px;padding:0 4px"><div class="h3 gr">Your reply</div>'
            f'<span class="s b6" style="color:var(--pr)">Show 1 more</span></div>{cards}</div>')
  return f"""<main class="ct" style="left:10px;right:10px;top:10px;bottom:10px;gap:8px">
{bar}{strip}{scroll}{dk}{tabs("Talk", "flex:none")}
</main>"""


SCREENS["talk-compact"] = (
  "Talk, compact width (a narrow window). The part between the strip and the dock scrolls", 375, 834, "t-neg",
  talk_compact())

BIG = "font:700 56px/64px Inter;letter-spacing:-.02em"
BIGBODY = "font:400 53px/62px Inter;letter-spacing:-.02em"
BIGBTN = "height:auto;min-height:120px;font-size:50px;border-radius:36px;padding:14px 28px;gap:18px"
BIGSTK = "height:auto;min-height:132px;font-size:40px;font-weight:700;border-radius:36px;padding:10px 22px;gap:6px;flex-direction:column"


def big_content(clip):
  """Large text: the same order. What was asked, then the user's own words first."""
  return f"""<section class="row" style="gap:18px;padding:0 8px;flex:none">{ic("g-negative", 60)}
<div style="{BIG}">Tone: Negative</div><span class="sp"></span>{ic("chevd", 48)}</section>
<div style="flex:1;min-height:0;overflow:hidden;display:flex;flex-direction:column;gap:14px;
-webkit-mask-image:linear-gradient(to top,transparent 0,#000 {clip}px);mask-image:linear-gradient(to top,transparent 0,#000 {clip}px)">
<section class="c" style="padding:18px 26px;border-radius:36px;flex:none">
<div style="font:600 40px/48px Inter">What was asked</div>
<div style="{BIGBODY};margin-top:6px">“Can you come on Friday at ten instead?”</div></section>
<article class="c" style="padding:18px 26px;border-radius:36px;flex:none">
<div style="font:600 40px/48px Inter">Your words · may sound sharp</div>
<div style="{BIGBODY};margin:6px 0 16px">No. Not Friday. I told you.</div>
<span class="b" style="{BIGBTN};width:100%">{ic("speak", 52)}Speak</span></article>
<article class="c best" style="padding:18px 26px;box-shadow:inset 0 0 0 4px var(--pr);border-radius:36px;flex:none">
<div style="font:600 40px/48px Inter">Suggested · clear and calm</div>
<div style="{BIGBODY};margin:6px 0 16px">Friday does not work for me. I did say that before.</div>
<span class="b pri" style="{BIGBTN};width:100%">{ic("speak", 52)}Speak</span></article></div>"""


def big_bar():
  return (f'<header class="g row" style="border-radius:40px;padding:10px 10px 10px 22px;flex:none;gap:12px">'
          f'{level((18, 40, 26, 46, 22))}<div class="gr" style="{BIG}">Listening</div>'
          f'<span class="b gl" style="{BIGSTK}">{ic("pause", 44)}Pause</span>'
          f'<span class="b" style="{BIGSTK};color:var(--er);background:var(--lens);box-shadow:inset 0 0 0 3px var(--er)">'
          f'{ic("urgent", 44)}Urgent</span></header>')


def big_dock():
  return (f'<div class="g row" style="border-radius:44px;padding:10px;gap:10px;flex:none">'
          f'<span class="b gl talk gr" style="{BIGBTN}">{ic("mic", 52)}<span>Talk</span></span>'
          f'<span class="b gl dim gr" style="{BIGBTN}">{ic("stop", 48)}Stop</span>'
          f'<span class="b gl gr" style="{BIGBTN}">{ic("more", 48)}More</span></div>')


def big_nav(columns):
  cell = "".join(
    f'<a style="display:flex;align-items:center;justify-content:center;min-height:{118 if columns == 2 else 124}px;border-radius:30px;'
    f'font:{"700" if n == "Talk" else "500"} {44 if columns == 2 else 36}px/1 Inter;'
    f'flex-direction:{"row" if columns == 2 else "column"};gap:{16 if columns == 2 else 8}px;'
    f'{"background:var(--lens);box-shadow:inset 0 0 0 3px var(--pr);color:var(--pr)" if n == "Talk" else ""}">'
    f'{ic(i, 52 if columns == 2 else 44)}{n}</a>' for i, n in
    [("talk", "Talk"), ("tiles", "Phrases"), ("clock", "History"), ("sliders", "Settings")])
  return (f'<nav class="g" aria-label="Places" style="border-radius:40px;padding:10px;display:grid;'
          f'grid-template-columns:repeat({columns},1fr);gap:8px;flex:none">{cell}</nav>')


def talk_large_text():
  return f"""<main class="ct" style="left:16px;right:16px;gap:14px">
{big_bar()}
{big_content(60)}
{big_dock()}
{big_nav(2)}
</main>"""


def talk_large_text_landscape():
  return f"""<div style="position:absolute;left:16px;top:16px;bottom:16px;width:212px;display:flex;flex-direction:column;justify-content:center">{big_nav(1)}</div>
<main class="ct" style="left:244px;right:16px;gap:12px">
{big_bar()}
{big_content(50)}
{big_dock()}
</main>"""


SCREENS["talk-large-text"] = (
  "Talk at the largest text size (AX5), portrait: one column, your own words first, the middle scrolls", 834, 1210,
  "t-neg", talk_large_text())
SCREENS["talk-large-text-landscape"] = (
  "Talk at the largest text size (AX5), landscape: the places move to the side so the words keep the height",
  1210, 834, "t-neg", talk_large_text_landscape())

# ---------------------------------------------------------------- Urgent, Show large


def utile(text):
  return (f'<div class="tile" style="min-height:138px;border-radius:28px;padding:18px 20px;background:var(--bg);'
          f'box-shadow:inset 0 0 0 1.500px var(--bd)">'
          f'<div style="font:700 27px/33px Inter;letter-spacing:-.02em">{text}</div>'
          f'<span class="m">{ic("speak", 26)}</span></div>')


URGENT = f"""<div class="scrim"></div>
<section class="panel" aria-label="Urgent" style="position:absolute;left:16px;top:50%;transform:translateY(-50%);width:820px;padding:18px;
box-shadow:0 18px 48px rgba(24,36,64,.28),inset 0 0 0 3px var(--er)">
<div class="row" style="padding:0 2px 14px 8px"><span style="color:var(--er)">{ic("urgent", 34)}</span>
<div class="gr"><div class="h1" style="color:var(--er)">Urgent</div>
<div class="s" style="color:var(--tx)">One tap speaks it at once. These work with no AI model and no internet.</div></div>
<span class="b out">{ic("x")}Close</span></div>
<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:12px">
{utile("I need help now")}{utile("Please wait. I am typing")}{utile("I am in pain")}
{utile("Yes")}{utile("No")}{utile("Please call Ana")}</div>
<div class="row" style="padding:14px 4px 0;gap:8px"><span class="b out s48">{ic("person", 22)}People I can contact</span>
<span class="sp"></span><span class="b lk s48">Change these phrases</span></div></section>"""

SCREENS["urgent"] = (
  "Urgent: a solid board grows from its button, over any place. Close or Escape closes it", 1210, 834, "t-neg",
  talk_choose().replace('<div class="urg g">', '<div class="urg g" style="visibility:hidden">') + URGENT)

SHOW_LARGE = f"""<main class="ct" style="left:16px;gap:0">
<div class="row" style="flex:none;height:64px;padding:0 8px"><div class="s b6">Your reply, shown large</div><span class="sp"></span>
<span class="b gl">{ic("x")}Close</span></div>
<div style="flex:1;display:grid;place-items:center;padding:0 60px"><div style="font:700 86px/98px Inter;letter-spacing:-.03em;text-align:center">
Friday does not work for me. I did say that before.</div></div>
<div class="dockw"><div class="dock g"><span class="b gl s72">{ic("copy", 28)}Copy</span>
<span class="b pri s72" style="min-width:250px">{ic("speak", 30)}Speak</span>
<span class="b gl s72 dim">{ic("stop", 28)}Stop</span></div></div></main>"""

SCREENS["show-large"] = (
  "Show large: one sentence fills the canvas, to show or to read aloud yourself", 1210, 834, "", SHOW_LARGE)

# ---------------------------------------------------------------- Phrases

GROUPS = ["Favourites", "Home", "Doctor", "Food", "Feelings", "Out and about", "All"]
PHRASES = ["I need a break", "Please speak slowly", "Thank you", "Can you write that down?",
           "I use this app to talk", "Yes, that is fine", "I did not understand", "Please wait a moment",
           "Can we talk about this later?"]


def chips(names, on=0):
  return "".join(f'<span class="chip{" on" if i == on else ""}">{n}</span>' for i, n in enumerate(names))


def phrases(edit=False):
  session = (f'<div class="g row" style="height:56px;border-radius:28px;padding:0 4px 0 16px;gap:10px">'
             f'{level((8, 18, 12, 22, 10))}<b>Listening</b><span class="b gl s48">{ic("pause", 20)}Pause</span></div>')
  tools = (session + searchfield("Search phrases", 230) + f'<span class="b gl">{ic("plus")}Add</span>'
           + (f'<span class="b gl talk">{ic("check")}<span>Done</span></span>' if edit
              else '<span class="b gl">Edit</span>'))
  tiles = ""
  for i, text in enumerate(PHRASES[:6] if edit else PHRASES):
    if edit:
      sel = "box-shadow:inset 0 0 0 2.500px var(--pr),var(--csh);" if i == 1 else ""
      tiles += (f'<div class="tile" style="padding:16px 14px;{sel}"><div class="t" style="padding:0 4px">{text}</div><div class="row" style="gap:6px">'
                f'<span class="b out s44 ico" title="Favourite: {"on" if i < 3 else "off"}">{ic("starf" if i < 3 else "star", 20)}</span>'
                f'<span class="b out s44">{ic("pencil", 20)}Change</span><span class="sp"></span>'
                f'<span class="b out s44">{ic("trash", 20)}Delete</span></div></div>')
    else:
      tiles += fav(text, on=(i == 0))
  cols = 2 if edit else 3
  grid = (f'<div style="display:grid;grid-template-columns:repeat({cols},1fr);gap:12px;flex:1;min-height:0;'
          f'align-content:start;overflow:hidden">{tiles}</div>')
  if edit:
    editor = f"""<section class="c" aria-label="Change phrase" style="width:400px;flex:none;padding:20px;display:flex;flex-direction:column;gap:12px">
<div class="row"><div class="h2 gr">Change phrase</div><span class="b out s44">{ic("x", 20)}Close</span></div>
<div><div class="h3">Words</div><div class="field" style="height:auto;min-height:92px;border-radius:20px;padding:14px 18px;align-items:flex-start;line-height:28px;margin-top:6px">Please speak slowly<span class="car"></span></div></div>
<div><div class="h3">Group</div><div class="row" style="flex-wrap:wrap;gap:8px;margin-top:6px">{chips(["Home", "Doctor", "Food", "Feelings"], 1)}</div></div>
{setting("Favourite", "Shown on Talk when no reply is waiting.", True)}
{setting("Language", "The voice follows this.", control='<span class="b out s44">English' + ic("chevd", 18) + '</span>')}
<span class="sp"></span>
<div class="row"><span class="b out gr">{ic("speak")}Hear it</span><span class="b pri gr">Save</span></div></section>"""
    body = f'<div class="row" style="flex:1;min-height:0;align-items:stretch;gap:16px">{grid}{editor}</div>'
    bottom = (f'<div class="row s" style="height:44px;flex:none;padding:0 6px">Editing: tiles do not speak. '
              f'Tap Done to speak again.</div>')
  else:
    body = grid
    bottom = nowspeaking("I need a break")
  return f"""{rail("Phrases", session_dot=True)}
<main class="ct">
{title_bar("Phrases", tools)}
<div class="row" style="flex-wrap:wrap;gap:8px;flex:none">{chips(GROUPS)}</div>
{body}
{bottom}
</main>"""


SCREENS["phrases"] = ("Phrases: tap a tile to speak; Stop stays in reach", 1210, 834, "", phrases())
SCREENS["phrases-edit"] = ("Phrases, Edit: the editor opens beside the tiles, not over them", 1210, 834, "",
                           phrases(edit=True))

WHY_PANEL = f"""<section class="panel" aria-label="Why negative" style="flex:none;padding:14px 16px 14px 20px;border-radius:28px">
<div class="row" style="align-items:flex-start;gap:16px"><div class="gr">
<div class="row" style="gap:8px">{ic("g-negative", 26)}<div class="h2">Tone: Negative, probably</div></div>
<div class="s" style="color:var(--tx);margin-top:6px">I read it from these words:</div>
<div class="cap" style="margin-top:2px;padding-left:14px;box-shadow:inset 3px 0 0 var(--bd)">“We need to move your appointment. The doctor is away on Monday.”</div>
<div class="s" style="margin-top:8px">This is my reading of the words. It can be wrong. I do not read how anyone feels.</div></div>
<div class="col" style="gap:8px;flex:none"><span class="b out s48">{ic("x", 20)}Close</span>
<span class="b lk s48">Not helpful</span></div></div></section>"""

SCREENS["talk-why-panel"] = (
  "Talk, Why: the words that led to a reading open under the band and push the rest down; no sheet", 1210, 834, "t-neg",
  talk_choose(why=WHY_PANEL, lines=LINES[2:]))


def rtile(text, show=False):
  icon = ic("expand", 22) if show else ic("speak", 22)
  return (f'<div class="tile" style="min-height:76px;padding:12px 16px;background:var(--bg);box-shadow:inset 0 0 0 1.500px var(--bd)">'
          f'<div class="t" style="font-size:19px;line-height:25px">{text}</div><span class="m">{icon}</span></div>')


READY_PANEL = f"""<div class="scrim" style="background:rgba(20,28,44,.10)"></div>
<section class="panel" aria-label="Ready phrases" style="position:absolute;left:265px;bottom:112px;width:600px;padding:16px">
<div class="row" style="padding:0 2px 10px 6px"><div class="gr"><div class="h2">Ready phrases</div>
<div class="s">One tap speaks it. They work with no AI model.</div></div><span class="b out s44">{ic("x", 20)}Close</span></div>
<div class="row" style="flex-wrap:wrap;gap:8px">{chips(["Slow down", "I need a moment", "A boundary", "Leaving", "That came out wrong", "Help"], 1)}</div>
<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-top:12px">
{rtile("I need a minute.")}{rtile("Can we pause for a moment?")}
{rtile("Please give me time to answer.")}{rtile("I am thinking. I will answer soon.")}</div>
<hr class="sep" style="margin:14px 0 10px">
<div class="h3" style="padding:0 6px 8px">Show to the other person</div>
<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px">
{rtile("I use this app to follow conversations.", show=True)}{rtile("Please give me time.", show=True)}</div></section>"""

SCREENS["talk-ready-panel"] = (
  "Talk, Ready phrases: the panel grows upward from its dock button; one group at a time", 1210, 834, "t-neg",
  talk_choose(dock_state="ready-open") + READY_PANEL)

# ---------------------------------------------------------------- History


def conv_row(title, meta, on=False, icon="talk"):
  cls = "lr on" if on else "lr"
  return (f'<div class="{cls}"><span class="m" style="{"color:var(--pr)" if on else ""}">{ic(icon, 26)}</span>'
          f'<div class="gr"><div class="h3">{title}</div><div class="s">{meta}</div></div>{ic("chevr", 20)}</div>')


def said(time, own, spoken, auto=False):
  mark = '<span class="bdg">Spoken without a tap</span>' if auto else ""
  own_line = f'<div class="s" style="margin-top:2px">My words: {own}</div>' if own else ""
  return (f'<div class="row" style="align-items:flex-start;gap:14px;padding:10px 0"><div class="xs" style="width:44px;padding-top:6px">{time}</div>'
          f'<div class="gr"><div class="t">{spoken}</div>{own_line}{mark}'
          f'<div class="row" style="gap:8px;margin-top:8px"><span class="b out s44">{ic("speak", 20)}Speak again</span>'
          f'<span class="b out s44">{ic("copy", 20)}Copy</span>'
          f'<span class="b out s44 ico" title="More">{ic("more", 20)}</span></div></div></div>')


HISTORY_LIST = f"""<div class="col" style="gap:4px;overflow:hidden">
<div class="xs" style="padding:4px 16px">Today</div>
{conv_row("Appointment on Friday", "14:10 · 12 min · you said 6 things", on=True)}
{conv_row("At the pharmacy", "10:32 · 4 min · you said 3 things")}
{conv_row("Message from Rui", "09:05 · chat · 1 reply copied", icon="paste")}
<div class="xs" style="padding:12px 16px 4px">Yesterday</div>
{conv_row("Dinner with family", "19:40 · 35 min · you said 11 things")}
{conv_row("Single phrases", "8 phrases spoken on their own", icon="tiles")}
<div class="xs" style="padding:12px 16px 4px">Monday 21 December</div>
{conv_row("Phone shop", "16:02 · 9 min · you said 5 things")}
</div>"""

SUMMARY = ("They need to move the appointment because the doctor is away on Monday. "
           "You said Friday does not work. You agreed on Thursday at 15:00.")


def history_detail():
  return f"""<section class="c" aria-label="Conversation" style="padding:20px 24px;display:flex;flex-direction:column;min-height:0;overflow:hidden">
<div class="row"><div class="gr"><div class="h1">Appointment on Friday</div>
<div class="s">Today 14:10 to 14:22 · with Dr. Lima · Choose mode</div></div>
<span class="b out">{ic("share")}Export</span><span class="b out ico" title="More">{ic("more")}</span></div>
<div class="soft" style="border-radius:20px;padding:14px 18px;margin-top:14px">
<div class="row s" style="gap:6px"><b style="color:var(--tx)">Summary</b><span>· made by Vocalis on this iPad. It may be wrong.</span>
<span class="sp"></span><b style="color:var(--pr)">Change</b></div>
<div class="cap" style="font-size:18px;line-height:25px;margin-top:4px">{SUMMARY}</div></div>
<div class="xs" style="margin-top:14px">What you said · other people’s words are not kept</div>
{said("14:12", "No. Not Friday. I told you.", "Friday does not work for me. I did say that before.")}
<hr class="sep">{said("14:15", "", "Can we do Thursday instead?")}
<hr class="sep">{said("14:19", "thursday 3 ok", "Thursday at three is fine. Thank you.")}
</section>"""


def history(export=False):
  tools = searchfield("Search history", 300) + '<span class="b gl">Select</span>'
  if not export:
    left, right = HISTORY_LIST, history_detail()
  else:
    left = f"""<section class="c" aria-label="Export" style="padding:18px 20px;display:flex;flex-direction:column;gap:6px;overflow:hidden">
<div class="row"><span class="b out s44">{ic("chevl", 20)}Back</span><div class="h2 gr" style="text-align:center;margin-right:80px">Export</div></div>
<div class="h3" style="margin-top:8px">File type</div>
<div class="row" style="gap:8px"><span class="chip on gr" style="justify-content:center;height:52px">{ic("doc", 20)}PDF</span>
<span class="chip gr" style="justify-content:center;height:52px">{ic("lines", 20)}Markdown</span></div>
<div class="h3" style="margin-top:10px">What goes in the file</div>
{setting("What was spoken", "Always included.", True, control='<span class="bdg">' + ic("lock", 14) + 'Always</span>')}
<hr class="sep">{setting("My own words", "What you typed or said first.", True)}
<hr class="sep">{setting("Times", "", True)}
<hr class="sep">{setting("Summary", "It is about other people too. Off each time.", False)}
<span class="sp"></span>
<div class="s">File name: <b style="color:var(--tx)">Vocalis conversation 2026-12-23.pdf</b></div>
<span class="b pri" style="margin-top:8px">{ic("share")}Share or save…</span>
<div class="xs" style="text-align:center">Opens the iPad share sheet. Nothing leaves until you choose.</div></section>"""
    entry = ('<div style="margin-top:14px"><div style="font:600 13px/18px Inter;color:#4A5260">{t}</div>'
             '<div style="font:400 17px/24px Inter;color:#1B1F24">{s}</div>'
             '<div style="font:400 13px/18px Inter;color:#4A5260">{o}</div></div>')
    page = (f'<div style="width:480px;height:600px;background:#fff;color:#1B1F24;border-radius:6px;padding:44px 48px;'
            f'box-shadow:0 10px 40px rgba(24,36,64,.22),0 0 0 1px rgba(24,36,64,.08)">'
            f'<div style="font:700 24px/30px Inter;letter-spacing:-.02em">Conversation</div>'
            f'<div style="font:400 14px/20px Inter;color:#4A5260">23 December 2026, 14:10 to 14:22</div>'
            f'<div style="height:1px;background:#D9DEE6;margin:16px 0 2px"></div>'
            + entry.format(t="14:12", s="Friday does not work for me. I did say that before.",
                           o="My words: No. Not Friday. I told you.")
            + entry.format(t="14:15", s="Can we do Thursday instead?", o="")
            + entry.format(t="14:19", s="Thursday at three is fine. Thank you.", o="My words: thursday 3 ok")
            + '<div style="font:400 12px/16px Inter;color:#4A5260;margin-top:188px">Made with Vocalis on this iPad. '
              'Other people’s words are not in this file. Page 1 of 1</div></div>')
    right = (f'<section aria-label="Preview" style="display:flex;flex-direction:column;align-items:center;gap:10px;min-height:0;overflow:hidden">'
             f'<div class="row s" style="align-self:stretch;padding:0 6px"><b style="color:var(--tx)">Preview</b>'
             f'<span>· exactly what will be in the file</span></div>{page}</section>')
  return f"""{rail("History")}
<main class="ct">
{title_bar("History", tools)}
<div class="cols" style="grid-template-columns:{370 if not export else 400}px 1fr">{left}{right}</div>
</main>"""


SCREENS["history"] = ("History: conversations beside the open conversation", 1210, 834, "", history())
SCREENS["history-export"] = (
  "History, Export: options replace the list, the conversation becomes the preview", 1210, 834, "",
  history(export=True))

# ---------------------------------------------------------------- Settings

SECTIONS = [("talk", "Conversation", "Choose · waits 1.2 s after you talk"),
            ("eye", "What I show you", "Standard · tone, style, tips"),
            ("person", "Words and style", "Warm · 14 words · instructions"),
            ("speak", "Voice", "Samantha · normal speed"),
            ("shield", "History and privacy", "Kept · app lock off"),
            ("chip", "AI on this iPad", "Ready · works offline"),
            ("aa", "Accessibility", "Tap to talk · sounds off")]


def settings():
  rows = ""
  for i, (icon, name, meta) in enumerate(SECTIONS):
    on = i == 2
    rows += (f'<div class="lr{" on" if on else ""}" style="min-height:72px;padding:10px 14px">'
             f'<span style="width:44px;height:44px;border-radius:14px;background:var({"--as" if on else "--se"});display:grid;place-items:center;flex:none;'
             f'color:var({"--pr" if on else "--tx"})">{ic(icon, 24)}</span>'
             f'<div class="gr"><div class="h3">{name}</div><div class="s">{meta}</div></div>{ic("chevr", 20)}</div>')
  words = "".join(f'<span class="chip">{w}{ic("x", 16)}</span>' for w in ["Bia", "Dr. Lima", "physio", "Rua Augusta"])
  detail = f"""<section aria-label="Words and style" style="display:flex;flex-direction:column;gap:12px;min-height:0;overflow:hidden">
<div class="c" style="padding:18px 22px"><div class="h2">How I should sound</div>
<div class="s">The style of the replies I suggest. Your own words are never changed.</div>
<div class="row" style="flex-wrap:wrap;gap:8px;margin-top:10px">{chips(["Casual", "Formal", "Warm", "Short", "Playful"], 2)}</div></div>
<div class="c" style="padding:18px 22px"><div class="row"><div class="gr"><div class="h2">My words and names</div>
<div class="s">Words I should know and spell your way.</div></div><span class="b out s48">{ic("plus", 20)}Add a word</span></div>
<div class="row" style="flex-wrap:wrap;gap:8px;margin-top:10px">{words}<span class="chip" style="color:var(--pr)">10 more</span></div></div>
<div class="c" style="padding:18px 22px"><div class="row"><div class="gr"><div class="h2">My instructions</div>
<div class="s">In your own words. They shape wording only. They never add facts.</div></div><span class="b out s48">{ic("undo", 20)}Reset</span></div>
<div class="field" style="height:auto;border-radius:20px;padding:14px 18px;margin-top:10px;display:block;line-height:28px">Keep it short. I call my sister Bia. Do not say “sorry” for me unless I do.
<div class="xs" style="text-align:right;margin-top:4px">86 of 500</div></div></div>
<div class="c" style="padding:8px 22px">{setting("Tips about my wording", "For example: “This may sound sharp.”", True)}<hr class="sep">
{setting("Learn from what I pick", "Stays on this iPad. You can see and clear it.", False)}</div></section>"""
  return f"""{rail("Settings")}
<main class="ct">
{title_bar("Settings", searchfield("Search settings", 300))}
<div class="cols" style="grid-template-columns:400px 1fr"><div class="col" style="gap:4px">{rows}</div>{detail}</div>
</main>"""


SCREENS["settings"] = ("Settings: sections beside the open section (Words and style)", 1210, 834, "", settings())

# ---------------------------------------------------------------- First run


def wire(standard):
  bar = '<div style="height:10px;border-radius:5px;background:var(--bd);opacity:.55"></div>'
  top = ('<div class="row" style="gap:6px"><div style="width:22px;height:22px;border-radius:7px;background:var(--pr);opacity:.7"></div>'
         '<div style="width:22px;height:22px;border-radius:7px;background:var(--pr);opacity:.7"></div>'
         '<div style="width:22px;height:22px;border-radius:7px;background:var(--pr);opacity:.7"></div></div>') if standard else ""
  tipw = '<div style="height:16px;border-radius:8px;background:var(--as);box-shadow:inset 0 0 0 1px var(--pr)"></div>' if standard else ""
  return (f'<div style="height:150px;border-radius:16px;background:var(--bg);padding:12px;display:flex;flex-direction:column;gap:8px">'
          f'{top}<div class="row" style="gap:8px;flex:1"><div class="col gr" style="gap:6px">{bar}{bar}<div style="width:60%">{bar}</div></div>'
          f'<div class="col gr" style="gap:6px"><div style="height:26px;border-radius:8px;background:var(--sf);box-shadow:inset 0 0 0 1px var(--ln)"></div>'
          f'<div style="height:26px;border-radius:8px;background:var(--sf);box-shadow:inset 0 0 0 2px var(--pr)"></div></div></div>{tipw}</div>')


def choice(name, line, standard, on):
  ringc = "box-shadow:inset 0 0 0 3px var(--pr),var(--csh);" if on else ""
  mark = (f'<span style="width:28px;height:28px;border-radius:14px;display:grid;place-items:center;background:var(--pr);color:var(--op)">{ic("check", 18)}</span>'
          if on else '<span style="width:28px;height:28px;border-radius:14px;box-shadow:inset 0 0 0 2px var(--bd)"></span>')
  return (f'<div class="c gr" style="padding:16px;{ringc}">{wire(standard)}<div class="row" style="margin-top:12px">'
          f'<div class="gr"><div class="h2">{name}</div><div class="s" style="color:var(--tx)">{line}</div></div>{mark}</div></div>')


def dots(n, total=6):
  return "".join(f'<i style="width:{28 if i == n else 10}px;height:10px;border-radius:5px;display:block;'
                 f'background:var({"--pr" if i == n else "--bd"});opacity:{1 if i <= n else .5}"></i>' for i in range(total))


FIRST_RUN = f"""<main class="ct" style="left:124px;align-items:center">
<div class="row" style="align-self:stretch;height:56px;flex:none"><span class="b gl">{ic("chevl", 20)}Back</span><span class="sp"></span>
<div class="row" style="gap:6px" aria-label="Step 4 of 6">{dots(3)}</div><span class="sp"></span><span class="b gl">Skip set-up</span></div>
<div style="width:760px;flex:1;display:flex;flex-direction:column;justify-content:center;gap:16px">
<div><div class="s">Step 4 of 6</div><div class="h0">What should I show you?</div>
<div class="cap m" style="margin-top:4px">Pick one. You can change it later in Settings.</div></div>
<div class="row" style="gap:16px;align-items:stretch">
{choice("Simple", "What was said, what was asked, your reply.", False, False)}
{choice("Standard", "Adds how it is going (tone and style, from the words people say) and one tip at a time.", True, True)}</div>
<div class="s" style="color:var(--tx);padding:0 6px">“How it is going” describes the conversation. It never judges a person, and it can be wrong. Nothing is read until you pick Standard.</div>
<div class="row"><span class="s gr" style="padding-left:6px">Nothing is listening yet. The microphone question comes next.</span>
<span class="b pri s72" style="min-width:220px">Continue{ic("arrowr", 26)}</span></div></div>
<div style="height:40px;flex:none"></div></main>
{urgent_only()}"""

SCREENS["first-run"] = ("First run, step 4 of 6: one question, the user picks; Urgent already works", 1210, 834, "", FIRST_RUN)

# ---------------------------------------------------------------- States that are not the happy path


def cell(ident, name, inner, span=""):
  return (f'<div style="{span}"><div class="xs" style="padding:0 6px 6px"><b style="color:var(--tx)">{name}</b> · {ident}</div>'
          f'<section class="c" style="padding:18px 20px;height:288px;display:flex;flex-direction:column;gap:8px;overflow:hidden">{inner}</section></div>')


def msg(icon, title, text, buttons, color="--pr"):
  return (f'<div class="row" style="align-items:flex-start;gap:12px"><span style="color:var({color})">{ic(icon, 30)}</span>'
          f'<div class="gr"><div class="h2" style="font-size:19px;line-height:25px">{title}</div>'
          f'<div class="s" style="color:var(--tx);margin-top:4px">{text}</div></div></div><span class="sp"></span>'
          f'<div class="row" style="gap:8px;flex-wrap:wrap">{buttons}</div>')


def sb(label, kind="out", icon=None):
  return f'<span class="b {kind} s48">{ic(icon, 22) if icon else ""}{label}</span>'


PROGRESS = ('<div style="height:12px;border-radius:6px;background:var(--se);overflow:hidden;margin-top:10px">'
            '<div style="width:42%;height:100%;background:var(--pr);border-radius:6px"></div></div>')
SKEL = ('<div class="row" style="padding:10px 0;gap:12px"><div class="gr col" style="gap:8px"><div class="sk" style="width:70%;height:14px"></div>'
        '<div class="sk"></div></div><div class="sk" style="width:104px;height:48px;border-radius:24px"></div></div>')

STATES = "".join([
  cell("talk-permission-ask", "Microphone not asked yet", msg(
    "mic", "To follow a conversation, I need the microphone",
    "Sound stays on this iPad and is not kept. iPadOS asks you next. You can still type and use phrases.",
    sb("Allow microphone", "pri") + sb("Not now"))),
  cell("talk-permission-denied", "Microphone refused", msg(
    "mic", "The microphone is off for Vocalis",
    "Turn it on in iPad Settings to follow a conversation. Typing, phrases and speaking still work.",
    sb("Open iPad Settings") + sb("Type instead"), "--wa")),
  cell("talk-no-model", "No AI model yet", msg(
    "chip", "Suggestions are not set up yet",
    "I can speak what you type, your phrases and the ready phrases. For suggestions and readings, add the AI model (1.1 GB).",
    sb("Add the AI model", "out", "download") + sb("Later", "lk"))),
  cell("talk-model-downloading", "Model downloading", (
    f'<div class="row" style="align-items:flex-start;gap:12px"><span style="color:var(--pr)">{ic("download", 30)}</span>'
    f'<div class="gr"><div class="h2" style="font-size:19px;line-height:25px">Getting the AI model</div>'
    f'<div class="s" style="color:var(--tx);margin-top:4px">42% · 460 MB of 1.1 GB · about 3 minutes left</div>{PROGRESS}'
    f'<div class="s" style="margin-top:8px">You can keep using Vocalis. This is the only time it uses the internet.</div></div></div>'
    f'<span class="sp"></span><div class="row">{sb("Pause", "out", "pause")}{sb("Cancel", "lk")}</div>')),
  cell("talk-offline-no-model", "Offline, model missing", msg(
    "wifioff", "No internet right now",
    "The AI model can only be downloaded with internet. Everything else works offline: typing, phrases, history, speech.",
    sb("Try again", "out", "undo"), "--wa")),
  cell("talk-tier-d", "This iPad cannot run the model", msg(
    "info", "Suggestions do not run on this iPad",
    "It does not have enough memory for the AI model. Phrases, ready phrases, typing, history, speech and copy all work.",
    sb("What works here"))),
  cell("talk-composing", "Replies loading", (
    f'<div class="row" style="gap:12px"><div class="gr"><div class="s"><b style="color:var(--tx)">Your words</b> · ready now</div>'
    f'<div class="cap">No. Not Friday. I told you.</div></div>{sb("Speak", "", "speak")}</div><hr class="sep">'
    f'<div class="s">Finding other ways to say it…</div>{SKEL}<span class="sp"></span><div class="row">{sb("Cancel", "out")}</div>')),
  cell("talk-low-confidence", "Not sure what was heard", msg(
    "g-unclear", "I am not sure I heard that right",
    "I heard: “no not fry day I told you”. I will not speak it by myself.",
    sb("Try again", "", "mic") + sb("Change", "out", "pencil") + sb("Speak it", "out", "speak"))),
  cell("talk-not-sure", "Quick or Live: a check did not pass", msg(
    "info", "I did not speak. I may have added something",
    "Your own words are first below. Tap the one you want. This follows your “not sure” setting.",
    sb("Your words", "", "speak") + sb("Suggestion", "out", "speak"))),
  cell("talk-speech-failed", "Speech failed", msg(
    "urgent", "I could not speak that",
    "The words are still here: “Friday does not work for me.” You can show them instead.",
    sb("Again", "", "undo") + sb("Show large", "out", "expand") + sb("Copy", "out", "copy"), "--er")),
  cell("talk-paused", "Paused", msg(
    "pause", "Paused. Nothing is being heard",
    "Anyone at the table can pause. What I heard so far stays until you end or clear it.",
    sb("Resume", "", "play") + sb("Clear what I heard") + sb("End", "lk"))),
  cell("talk-ended", "Conversation ended", (
    f'<div class="h2" style="font-size:19px;line-height:25px">Conversation ended</div>'
    f'<div class="soft" style="border-radius:16px;padding:10px 14px"><div class="s"><b style="color:var(--tx)">Summary</b> · it may be wrong</div>'
    f'<div class="s" style="color:var(--tx)">You agreed on Thursday at 15:00 instead of Friday.</div></div>'
    f'<div class="s">Other people’s words were deleted.</div>'
    f'<span class="sp"></span><div class="row">{sb("Open in History")}{sb("Start another", "out")}</div>')),
  cell("expansion-error", "Suggestions did not arrive", (
    f'<div class="row" style="gap:12px"><div class="gr"><div class="s"><b style="color:var(--tx)">Your words</b> · ready now</div>'
    f'<div class="cap">No. Not Friday. I told you.</div></div>{sb("Speak", "", "speak")}</div><hr class="sep">'
    f'<div class="s" style="color:var(--tx)">I could not find other ways to say it this time. Your own words still work.</div>'
    f'<span class="sp"></span><div class="row">{sb("Try again", "out", "undo")}</div>')),
  cell("talk-voice-none", "No voice installed at all", msg(
    "speak", "I cannot speak on this iPad yet",
    "No voice is installed for English. I can show your words large for the other person to read.",
    sb("Show large", "", "expand") + sb("Add a voice in iPad Settings"), "--wa")),
  cell("talk-route-private", "Sound goes to headphones", msg(
    "info", "Your voice is playing in your headphones",
    "People near you cannot hear it. Take the headphones off, or show the words instead.",
    sb("Show large", "", "expand") + sb("Speak again", "out", "speak"))),
  cell("talk-volume-low", "The iPad is almost silent", msg(
    "speak", "The volume is very low",
    "I spoke, but people may not have heard it. Turn the volume up with the buttons on the iPad.",
    sb("Speak again", "", "speak") + sb("Show large", "out", "expand"), "--wa")),
  cell("talk-cleared-away", "Back after a long time away", msg(
    "pause", "I cleared what I heard while you were away",
    "Other people’s words are not kept when you leave Vocalis for long. Your own words and the summary so far are still here.",
    sb("Resume", "", "play") + sb("End", "lk"))),
  cell("talk-input-too-long", "Typed text over the limit", (
    f'<div class="field" style="height:auto;min-height:92px;border-radius:20px;padding:12px 16px;align-items:flex-start;line-height:27px;font-size:19px;flex:none">'
    f'…and then I would like to ask about the second appointment as well<span class="car"></span></div>'
    f'<div class="row s" style="color:var(--tx);gap:8px"><span style="color:var(--wa)">{ic("info", 22)}</span>'
    f'<span class="gr">This is too long to suggest from. I can still speak it as typed, or you can shorten it.</span></div>'
    f'<span class="sp"></span><div class="row">{sb("Speak as typed", "", "speak")}</div>')),
])

SCREENS["talk-states"] = (
  "Talk: permission, no model, offline, loading, error and sound states, at real size", 1210, 2100, "",
  f'<main class="ct" style="left:16px;gap:10px"><div class="h1" style="padding:0 6px">Talk: every state that is not the happy path</div>'
  f'<div class="s" style="padding:0 6px">Each card replaces only the zone it concerns. Typing, phrases, Urgent and Stop stay available in all of them. '
  f'The identifier after each name is the accessibility identifier of the state.</div>'
  f'<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:14px 16px;margin-top:4px">{STATES}</div></main>')

# ---------------------------------------------------------------- First run, all steps


def step(n, title, text, primary, secondary="", extra=""):
  sec = f'<span class="b out s48">{secondary}</span>' if secondary else ""
  return (f'<div class="sub fr" style="height:290px;padding:18px 20px;display:flex;flex-direction:column;gap:6px">'
          f'<div class="row" style="gap:5px">{dots(n - 1)}</div><div class="s" style="margin-top:6px">Step {n} of 6</div>'
          f'<div class="h1" style="font-size:24px;line-height:30px">{title}</div><div class="s" style="color:var(--tx)">{text}</div>{extra}'
          f'<span class="sp"></span><div class="row"><span class="b pri s48">{primary}</span>{sec}</div></div>')


STEPS = "".join([
  step(1, "Welcome to Vocalis", "It helps you follow a conversation and say what you mean. Set-up takes about two minutes.", "Start"),
  step(2, "It stays on this iPad", "No account. Nothing is sent anywhere. No audio is kept. Other people’s words are not kept, only a short summary.", "Continue",
       extra='<div class="row s" style="gap:8px;margin-top:6px;color:var(--tx)">' + toggle(False) + 'Lock Vocalis with Face ID or the passcode</div>'),
  step(3, "Which language do you speak here?", "You can add another later.", "Continue",
       extra=f'<div class="row" style="gap:8px;margin-top:6px">{chips(["English", "Português (Brasil)"])}</div>'),
  step(4, "What should I show you?", "Simple, or Standard, which adds how the conversation is going and one tip. You pick; nothing is chosen for you.", "Continue"),
  step(5, "May I use the microphone?", "Only during a conversation you start. iPadOS will ask you next. You tell people I am listening.",
       "Allow microphone", "Not now"),
  step(6, "Add the AI model?", "1.1 GB, once, over Wi-Fi. It gives suggestions and readings. Without it you can still type, use phrases and speak.",
       "Add it", "Later"),
])

SCREENS["first-run-steps"] = (
  "First run: the six steps. Each has one question and one main button", 1210, 720, "",
  f'<main class="ct" style="left:16px"><div class="h1" style="padding:0 6px">First run, six steps on one canvas</div>'
  f'<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:16px">{STEPS}</div></main>')

# ---------------------------------------------------------------- Navigation variants

GHOST = ('<div style="position:absolute;inset:0;padding:12px 0 0 122px">'
         + "".join('<div class="c" style="height:74px;margin-top:10px;border-radius:24px 0 0 24px"></div>' for _ in range(5)) + '</div>')


def nav_frame(title, note, theme="", body=None, w=136, h=520):
  inner = body if body is not None else GHOST + rail("Phrases")
  return (f'<div style="width:{w}px"><div class="h3" style="height:46px">{title}</div><div class="s" style="height:134px">{note}</div>'
          f'<div class="sub fr {theme}" style="width:{w}px;height:{h}px">{inner}</div></div>')


COMPACT_NAV = (f'<div style="position:absolute;left:10px;right:10px;bottom:10px;display:flex;flex-direction:column;gap:8px">'
               f'<div class="dock g" style="min-height:72px;border-radius:36px;padding:6px">'
               f'<span class="b gl stk" style="height:60px;width:60px">{ic("keyboard", 24)}Type</span>'
               f'<span class="b pri gr" style="height:60px">{ic("mic", 26)}Talk</span>'
               f'<span class="b gl dim stk" style="height:60px;width:60px">{ic("stop", 22)}Stop</span></div>{tabs("Talk")}</div>'
               f'<div style="position:absolute;right:10px;top:10px">{urgent_small()}</div>'
               f'<div style="position:absolute;left:16px;top:20px" class="h1">Talk</div>')


def ax_cells(size, direction):
  return "".join(
    f'<a style="min-height:{72 if direction == "row" else 84}px;border-radius:22px;display:flex;flex-direction:{direction};align-items:center;justify-content:center;gap:{10 if direction == "row" else 4}px;'
    f'font:{"700" if n == "Talk" else "500"} {size}px/1 Inter;{"background:var(--lens);box-shadow:inset 0 0 0 3px var(--pr);color:var(--pr)" if n == "Talk" else ""}">'
    f'{ic(i, 22)}{n}</a>' for i, n in [("talk", "Talk"), ("tiles", "Phrases"), ("clock", "History"), ("sliders", "Settings")])


AX_URG = (f'<span class="b stk" style="height:auto;min-height:64px;font-size:17px;font-weight:700;border-radius:22px;padding:6px 12px;'
          f'color:var(--er);background:var(--lens);box-shadow:var(--gsh),inset 0 0 0 2px var(--er)">{ic("urgent", 24)}Urgent</span>')
AX_NAV = ('<div style="position:absolute;left:8px;right:8px;bottom:8px"><nav class="g" style="border-radius:28px;padding:6px;display:grid;'
          f'grid-template-columns:1fr 1fr;gap:6px">{ax_cells(16, "row").replace("gap:10px", "gap:6px")}</nav></div>'
          f'<div style="position:absolute;right:8px;top:8px">{AX_URG}</div>'
          '<div style="position:absolute;left:14px;top:18px;font:700 38px/44px Inter">Talk</div>')
AX_SIDE = ('<div style="position:absolute;left:8px;top:8px;bottom:8px;width:108px;display:flex;flex-direction:column;justify-content:center">'
           f'<nav class="g" style="border-radius:28px;padding:6px;display:grid;gap:6px">{ax_cells(19, "column")}</nav></div>'
           f'<div style="position:absolute;right:8px;top:8px">{AX_URG}</div>'
           '<div style="position:absolute;left:128px;top:86px;font:700 30px/36px Inter">Talk</div>')

SCREENS["navigation"] = (
  "Place switcher: one component, six looks. Urgent has its name in every one", 1210, 790, "",
  '<main class="ct" style="left:16px"><div class="h1" style="padding:0 6px">The place switcher</div>'
  '<div class="row" style="gap:10px;align-items:flex-start">'
  + nav_frame("Regular width", "Glass on 26, material on 18. Urgent is under it. The dot: a conversation is running.",
              body=GHOST + rail("Phrases", session_dot=True))
  + nav_frame("Dark", "The same tokens, dark values.", "dark")
  + nav_frame("Reduce Transparency", "Also Increase Contrast: solid, 2 pt outline, no blur.", "hc")
  + nav_frame("Compact width", "A capsule at the bottom, the Talk dock above it, Urgent at the top trailing corner.", body=COMPACT_NAV, w=270)
  + nav_frame("Large text, tall window", "Two by two at the bottom. No name is ever cut.", body=AX_NAV, w=215)
  + nav_frame("Large text, short window", "The places go to the side, so the words keep the height.", body=AX_SIDE, w=215, h=360)
  + '</div></main>')

# ---------------------------------------------------------------- Reading states


def mini(glyph, word):
  return (f'<div style="display:flex;flex-direction:column;align-items:center;gap:6px;width:104px">'
          f'<div class="rd"><div class="pl">{ic(glyph, 32)}</div></div><div class="h3" style="text-align:center">{word}</div></div>')


READING_ROWS = [
  ("Tone", "from the words", [("g-positive", "Positive"), ("g-negative", "Negative"), ("g-neutral", "Neutral"),
                             ("g-mixed", "Mixed"), ("g-unclear", "Unclear")]),
  ("Style", "from the words", [("g-formal", "Formal"), ("g-casual", "Casual"), ("g-playful", "Playful"),
                              ("g-unclear", "Unclear")]),
  ("Sound", "what is audible", [("g-steady", "Steady"), ("g-louder", "Louder"), ("g-faster", "Faster"),
                               ("g-overlap", "Overlapping"), ("g-unclear", "Unclear")]),
  ("Now", "sound level only", [("wave", "Someone is speaking"), ("g-quiet", "Quiet")]),
  ("Waiting", "from the words", [("bubbleq", "A question is open"), ("bubbleyou", "Waiting for you"), ("talk", "Nothing open")]),
]


def reading_sheet(gray=False):
  rows = ""
  for name, src, items in READING_ROWS:
    rows += (f'<div class="row" style="align-items:flex-start;gap:8px;padding:7px 0"><div style="width:70px;padding-top:8px">'
             f'<div class="h3">{name}</div><div class="xs">{src}</div></div>{"".join(mini(g, w) for g, w in items)}</div>')
  cls = "sub fr gray" if gray else "sub fr t-neg"
  head = "Greyscale: every state still differs" if gray else "As drawn"
  return f'<div class="{cls}" style="padding:16px 18px;flex:1"><div class="h2">{head}</div>{rows}</div>'


SCREENS["reading-states"] = (
  "Readings: one word and one shape per state; colour only repeats", 1210, 700, "",
  f'<main class="ct" style="left:16px"><div class="h1" style="padding:0 6px">How it is going: all states</div>'
  f'<div class="row" style="gap:16px;align-items:stretch;flex:1">{reading_sheet()}{reading_sheet(gray=True)}</div></main>')

# ---------------------------------------------------------------- Tokens

TOKENS = [
  # role, light, dark, light increased contrast, dark increased contrast, new?
  ("background", "F5F6F8", "101317", "FFFFFF", "000000", False),
  ("surface", "FFFFFF", "1C2128", "FFFFFF", "0E1115", False),
  ("textPrimary", "1B1F24", "F2F4F7", "000000", "FFFFFF", False),
  ("textSecondary", "4A5260", "B4BCC8", "2E3440", "D8DEE8", False),
  ("primary", "1F5FBF", "6FA3F5", "0B3F94", "9CC2FF", False),
  ("onPrimary", "FFFFFF", "0B1220", "FFFFFF", "000000", False),
  ("secondary", "E3E8F0", "2B3340", "D5DCE8", "2B3340", False),
  ("border", "7A8494", "7C8696", "4A5260", "B4BCC8", False),
  ("statusError / urgent", "B3261E", "FF8A80", "8E1510", "FFB3AD", False),
  ("accentSoft", "E4EDFB", "1A2A44", "D6E4FA", "14233B", True),
  ("separator", "D9DEE6", "2E3641", "4A5260", "B4BCC8", True),
  ("onUrgent", "FFFFFF", "1B0A08", "FFFFFF", "000000", True),
  ("atmosphere neutral", "DDE8FC", "172848", "FFFFFF", "000000", True),
  ("atmosphere warm", "F6E4C8", "38290F", "FFFFFF", "000000", True),
  ("atmosphere cool", "CFEFE7", "0F2E2B", "FFFFFF", "000000", True),
  ("atmosphere grey", "E3E7ED", "1A1F27", "FFFFFF", "000000", True),
  ("atmosphere lilac", "EAE4FB", "261D44", "FFFFFF", "000000", True),
]


def lum(hexv):
  def ch(v):
    v = v / 255
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
  r, g, b = (int(hexv[i:i + 2], 16) for i in (0, 2, 4))
  return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def contrast(a, b):
  la, lb = sorted((lum(a), lum(b)), reverse=True)
  return (la + 0.05) / (lb + 0.05)


def token_column(name, index, theme):
  rows = ""
  for role, *vals in TOKENS:
    hexv = vals[index]
    new = ' <span class="bdg" style="height:20px;font-size:11px;padding:0 6px">new</span>' if vals[4] else ""
    rows += (f'<div class="row" style="gap:10px;padding:3px 0"><span style="width:40px;height:28px;border-radius:8px;flex:none;'
             f'background:#{hexv};box-shadow:inset 0 0 0 1px var(--bd)"></span><span class="gr" style="font:500 14px/18px Inter">{role}{new}</span>'
             f'<span class="xs">#{hexv}</span></div>')
  get = lambda role: next(v[index] for r, *v in TOKENS if r == role)
  pairs = [("textPrimary", "background"), ("textSecondary", "background"), ("textSecondary", "atmosphere warm"),
           ("textSecondary", "accentSoft"), ("primary", "surface"), ("primary", "accentSoft"), ("onPrimary", "primary"),
           ("statusError / urgent", "surface"), ("onUrgent", "statusError / urgent"), ("border", "background"),
           ("border", "atmosphere neutral"), ("border", "atmosphere lilac"), ("border", "atmosphere warm")]
  checks = "".join(
    f'<div class="row xs" style="gap:6px"><span class="gr">{f.split(" /")[0]} on {b.replace("atmosphere ", "atm. ")}</span>'
    f'<b style="color:var(--tx)">{contrast(get(f), get(b)):.1f}:1</b></div>' for f, b in pairs)
  return (f'<div class="sub fr {theme}" style="padding:14px 16px;flex:1"><div class="h2">{name}</div>{rows}'
          f'<hr class="sep" style="margin:8px 0"><div class="h3" style="font-size:14px">Contrast</div>{checks}</div>')


TYPE = [("largeTitle", "34 bold", "h0", "History"), ("title", "28 bold", "h1", "Appointment on Friday"),
        ("reading (new)", "24 bold, rounded", "word", "Negative"), ("communication", "22 regular", "t", "Friday does not work for me."),
        ("caption (new)", "20 regular", "cap", "We need to move your appointment."), ("headline", "17 semibold", "h3", "Your reply"),
        ("body", "17 regular", "", "A pause is fine too."), ("callout", "16 regular; the smallest on Talk", "s", "No audio is kept."),
        ("footnote", "13 medium; times in History only", "xs", "14:12")]
TYPE_ROWS = "".join(f'<div class="row" style="gap:14px;padding:2px 0"><span class="xs" style="width:190px">{n} · {s}</span>'
                    f'<span class="{c}" style="color:var(--tx)">{t}</span></div>' for n, s, c, t in TYPE)
SHAPES = "".join(f'<div style="text-align:center"><div style="width:{w}px;height:64px;border-radius:{r}px;background:var(--sf);'
                 f'box-shadow:inset 0 0 0 1.500px var(--bd)"></div><div class="xs" style="margin-top:4px">{n}</div></div>'
                 for n, r, w in [("12 field", 12, 84), ("20 inset", 20, 84), ("24 card", 24, 84), ("32 panel", 32, 100),
                                 ("capsule control", 32, 130)])

SCREENS["tokens"] = (
  "Tokens: colour in four appearances, type and shape", 1210, 1420, "",
  f'<main class="ct" style="left:16px"><div class="h1" style="padding:0 6px">Tokens</div>'
  f'<div class="row" style="gap:12px;align-items:stretch">{token_column("Light", 0, "")}{token_column("Dark", 1, "dark")}'
  f'{token_column("Light, Increase Contrast", 2, "hc")}{token_column("Dark, Increase Contrast", 3, "hc dark")}</div>'
  f'<div class="row" style="gap:12px;align-items:stretch;flex:1"><div class="c gr" style="padding:14px 18px"><div class="h2">Type, at the default size. All of it scales</div>{TYPE_ROWS}</div>'
  f'<div class="c" style="padding:14px 18px;width:560px"><div class="h2">Shape and layers</div><div class="row" style="gap:14px;margin-top:10px;align-items:flex-end">{SHAPES}</div>'
  f'<div class="s" style="color:var(--tx);margin-top:14px"><b>Atmosphere</b>: soft colour behind everything. It repeats the tone and never carries it.<br>'
  f'<b>Content</b>: solid cards, or straight on the atmosphere, whose every tint is in the contrast table.<br>'
  f'<b>Controls</b>: glass capsules that float over the atmosphere only: place switcher, conversation bar, dock.<br>'
  f'<b>Panels</b>: solid, never glass: they hold several lines of words and float over content.<br>'
  f'<b>Stage</b>: one thing takes the canvas, solid: first run, Urgent, Show large, app lock.</div></div></div></main>')

# ---------------------------------------------------------------- Motion storyboard


def box(x, y, w, h, r, style="background:var(--sf);box-shadow:inset 0 0 0 1px var(--ln)", inner=""):
  return f'<div style="position:absolute;left:{x}px;top:{y}px;width:{w}px;height:{h}px;border-radius:{r}px;{style}">{inner}</div>'


GL = "background:var(--gl);box-shadow:var(--gsh),inset 0 0 0 1px var(--glb)"
PR = "background:var(--pr)"
LN = "background:var(--bd);opacity:.5"


def frame(label, shapes, opacity=""):
  return (f'<div><div class="sub fr" style="width:236px;height:150px">{shapes}</div>'
          f'<div class="xs" style="margin-top:4px">{label}</div></div>')


def bar_shapes(pill):
  return box(8, 8, 220, 26, 13, GL) + pill


def dock_shapes(inner):
  return box(28, 112, 180, 30, 15, GL) + inner


CONTENT = box(8, 44, 100, 56, 10) + box(116, 44, 112, 26, 10) + box(116, 74, 112, 26, 10)
MOTION_ROWS = [
  ("Mode chooser", "The button becomes the panel. morph: spring 0.45 s, bounce 0.12. Reduce Motion: the panel fades in at full size, 0.2 s.", [
    ("0 ms", CONTENT + bar_shapes(box(160, 11, 46, 20, 10, PR))),
    ("180 ms", CONTENT + bar_shapes("") + box(130, 11, 92, 60, 14, GL)),
    ("450 ms, settled", CONTENT + bar_shapes(box(160, 11, 46, 20, 10, PR)) + box(104, 40, 124, 100, 16, GL,
      box(8, 10, 108, 22, 8, "box-shadow:inset 0 0 0 2px var(--pr)") + box(8, 38, 108, 22, 8, LN) + box(8, 66, 108, 22, 8, LN))),
    ("Reduce Motion", CONTENT + bar_shapes(box(160, 11, 46, 20, 10, PR)) + box(104, 40, 124, 100, 16, GL + ";opacity:.55")),
  ]),
  ("Type", "The Type button widens into the field; Talk and Ready slide aside. morph: spring 0.45 s. The keyboard follows the system curve.", [
    ("0 ms", CONTENT + dock_shapes(box(36, 117, 30, 20, 10) + box(70, 117, 30, 20, 10, "box-shadow:inset 0 0 0 2px var(--pr)")
                                   + box(104, 117, 62, 20, 10) + box(170, 117, 30, 20, 10))),
    ("180 ms", CONTENT + dock_shapes(box(34, 117, 22, 20, 10) + box(60, 117, 76, 20, 10, "box-shadow:inset 0 0 0 2px var(--pr)")
                                     + box(140, 117, 34, 20, 10) + box(178, 117, 24, 20, 10))),
    ("450 ms, settled", CONTENT + box(12, 112, 212, 30, 15, GL) + box(18, 117, 20, 20, 10)
     + box(42, 117, 104, 20, 10, "box-shadow:inset 0 0 0 2px var(--pr)") + box(150, 117, 30, 20, 10) + box(184, 117, 34, 20, 10, PR)),
    ("Reduce Motion", CONTENT + box(12, 112, 212, 30, 15, GL + ";opacity:.55")),
  ]),
  ("Open a conversation (one column)", "The row grows into the conversation; the list fades. morph: spring 0.45 s. Reduce Motion: cross-fade, 0.2 s.", [
    ("0 ms", box(8, 8, 220, 28, 10) + box(8, 42, 220, 28, 10, "box-shadow:inset 0 0 0 2px var(--pr);background:var(--sf)")
     + box(8, 76, 220, 28, 10) + box(8, 110, 220, 28, 10)),
    ("180 ms", box(8, 8, 220, 28, 10, "background:var(--sf);opacity:.4") + box(8, 30, 220, 84, 14, "box-shadow:inset 0 0 0 2px var(--pr);background:var(--sf)")
     + box(8, 120, 220, 20, 10, "background:var(--sf);opacity:.4")),
    ("450 ms, settled", box(8, 8, 220, 134, 16, "background:var(--sf);box-shadow:inset 0 0 0 1px var(--ln)",
      box(12, 12, 120, 12, 6, LN) + box(12, 34, 196, 30, 8, "background:var(--as)") + box(12, 74, 170, 10, 5, LN) + box(12, 92, 150, 10, 5, LN))),
    ("Reduce Motion", box(8, 8, 220, 134, 16, "background:var(--sf);opacity:.55")),
  ]),
  ("Urgent", "The round button becomes the solid board. stage: spring 0.5 s, bounce 0.1. Reduce Motion: the board appears at once, with a 0.15 s fade.", [
    ("0 ms", CONTENT + box(8, 104, 30, 30, 15, "background:var(--lens);box-shadow:inset 0 0 0 2px var(--er)")),
    ("200 ms", CONTENT + box(8, 62, 110, 76, 16, "background:var(--sf);box-shadow:inset 0 0 0 2px var(--er)")),
    ("500 ms, settled", CONTENT + box(0, 0, 236, 150, 0, "background:var(--scrim)")
     + box(8, 34, 164, 108, 16, "background:var(--sf);box-shadow:inset 0 0 0 2px var(--er)",
           "".join(box(8 + (i % 3) * 51, 28 + (i // 3) * 38, 46, 32, 8, "background:var(--se)") for i in range(6)))),
    ("Reduce Motion", CONTENT + box(8, 34, 164, 108, 16, "background:var(--sf);opacity:.55;box-shadow:inset 0 0 0 2px var(--er)")),
  ]),
]
MOTION = "".join(
  f'<div class="row" style="gap:14px;align-items:flex-start"><div style="width:200px"><div class="h3">{name}</div><div class="xs">{note}</div></div>'
  + "".join(frame(lbl, shp) for lbl, shp in frames) + '</div>' for name, note, frames in MOTION_ROWS)

SCREENS["motion"] = (
  "Motion storyboard: four transitions, with the Reduce Motion variant", 1210, 800, "",
  f'<main class="ct" style="left:16px;gap:10px"><div class="h1" style="padding:0 6px">Things move from where they were tapped</div>{MOTION}</main>')
