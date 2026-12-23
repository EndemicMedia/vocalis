"""The v3 mockup screens. Each entry: name -> (title, width, height, theme, body). See build.py."""
from parts import ic, level, rail, tabs, urgent_only
from kit import (answer, asked, controls, dock, said, screen, sentence, status, sub, urgent_small)

SCREENS = {}
W, H = 1210, 834

# ---------------------------------------------------------------- One conversation, moment by moment

ASKED = "Can you come on Friday at ten instead?"
HEARD = "no not friday i told"
OWN = "No. Not Friday. I told you."
OTHER = "Friday does not work for me. I did say that before."
L1 = [("They", "Good morning. Thanks for coming."),
      ("You, spoken by Vocalis", "Good morning."),
      ("They", "We need to move your appointment. The doctor is away on Monday.")]
AFTER = L1 + [("They asked", ASKED), ("You, spoken by Vocalis", OTHER)]


def flow(theme_tone=("Neutral", ""), hearing="listening"):
  return status(hearing, theme_tone) + controls()


def ready(yes="Yes."):
  t = "".join(f'<span class="b">{ic("speak", 26)}{x}</span>' for x in
              [yes, "No.", "I don’t know.", "Can you say that another way?"])
  return f'{sub("Ready-made answers")}<div class="ans">{t}</div>'


OWNWAY = ('<div class="how" style="border-top:2px solid var(--youl);padding-top:14px"><b>Or use your own words.</b> '
          'Tap Answer by voice or Type, below. Vocalis then shows your words, and a clearer way to say the same thing.</div>')

LISTEN = answer("Nothing to answer right now.",
                "You can just listen. When you want to say something, tap <b>Answer by voice</b> or <b>Type</b> first, "
                "so Vocalis knows it is you.")
TURN = answer("They asked you a question.", "Take your time. Tap an answer and Vocalis says it out loud.",
              ready(), OWNWAY)
HEARING_YOU = answer(
  "Vocalis is hearing you.", "The people near you can hear you too. After Done, you pick what Vocalis says.",
  f'<div class="sent" style="min-height:170px;padding:18px 22px"><div class="s"><b style="color:var(--tx)">Your words so far</b></div>'
  f'<div style="font:400 30px/40px Inter;letter-spacing:-.02em;margin-top:8px">{HEARD}'
  f'<span style="display:inline-block;width:3px;height:30px;background:var(--pr);margin-left:5px;vertical-align:-5px"></span></div></div>',
  f'<div class="row"><span class="b pri s72 gr">{ic("check", 28)}Done</span><span class="b s72" style="width:180px">Cancel</span></div>')
FOOT = (f'<div class="row"><span class="b">{ic("pencil", 22)}Change how it sounds</span><span class="sp"></span>'
        f'<span class="b">{ic("x", 22)}Clear answer</span></div>')


def pick(own="speak", foot=FOOT):
  how = ("Tap Speak on the one you want. Vocalis says it out loud." if own == "speak"
         else "Tap Show large on one, and read it out. Vocalis stays silent.")
  return answer("Pick one. Both say what you just said.", how,
                sentence("Your words", "may sound sharp to them", OWN, own=own)
                + sentence("Another way to say it, by Vocalis", "sounds clear and polite", OTHER, best=True, own=own), foot)


def chosen():
  fade = "opacity:.28"
  return (f'<section class="zone you" aria-label="Your answer"><div class="zt"><h2 class="h2">Your answer</h2></div>'
          f'<div><div class="now">You picked this one.</div><div class="how">Vocalis starts to speak at once.</div></div>'
          f'<div style="{fade}">{sentence("Your words", "may sound sharp to them", OWN)}</div>'
          f'<div class="sent" style="position:relative;margin-top:-60px;padding:22px 24px;box-shadow:inset 0 0 0 4px var(--pr),0 14px 34px rgba(24,36,64,.18)">'
          f'<div class="row s" style="gap:8px;color:var(--pr)">{ic("check", 22)}<b>Picked</b></div>'
          f'<div style="font:600 29px/37px Inter;letter-spacing:-.02em;margin-top:8px">{OTHER}</div></div></section>')


SPEAKING = answer(
  "Vocalis is saying this out loud.", "To stop it, tap <b>Stop voice</b>, below.",
  f'<div style="flex:1;min-height:0;display:flex;flex-direction:column;justify-content:center;gap:18px">'
  f'<span style="color:var(--pr)">{level((14, 32, 20, 38, 18))}</span>'
  f'<div style="font:700 42px/52px Inter;letter-spacing:-.026em">{OTHER}</div></div>',
  f'<div class="row"><span class="b">{ic("expand", 22)}Show large</span>'
  f'<span class="s" style="color:var(--tx)">if they cannot hear it</span></div>')
SAID_IT = answer(
  "Done. Vocalis said it.", "It is now your line in What was said. To say more, tap <b>Answer by voice</b> or <b>Type</b>.",
  f'<div class="row" style="gap:10px"><span class="b">{ic("speak", 22)}Say it again</span>'
  f'<span class="b">{ic("expand", 22)}Show large</span></div>')

FLOW = [
  ("1-listening", "Listening", "Nobody has asked anything. The answer area says so, and no button is filled.",
   screen(flow(), said(L1), LISTEN, dock())),
  ("2-they-ask", "They ask", "The question gets a box, where it was said. One tap speaks an answer.",
   screen(flow(), said(L1, asked(ASKED)), TURN, dock())),
  ("3-you-answer", "You answer by voice", "Only your words, Done and Cancel. The status says who is being heard.",
   screen(flow(hearing="you"), said(L1, asked(ASKED)), HEARING_YOU, dock(voice="on"))),
  ("4-options", "Pick one", "One sentence, two wordings. Yours first, then one written by Vocalis.",
   screen(flow(), said(L1, asked(ASKED)), pick(), dock())),
  ("5-chosen", "Chosen", "In between, about a third of a second: the picked wording grows, the other leaves.",
   screen(flow(hearing="speaking"), said(L1, asked(ASKED, button=False)), chosen(), dock(speaking=True))),
  ("6-speaking", "Speaking", "The sentence and one red button. Nothing else to read or choose.",
   screen(flow(hearing="speaking"), said(L1, asked(ASKED, button=False)), SPEAKING, dock(speaking=True))),
  ("7-after", "After", "Your line joins under the question. The box closes and nothing else moves.",
   screen(flow(), said(AFTER), SAID_IT, dock())),
]
for name, title, _, body in FLOW:
  SCREENS[f"flow-{name}"] = (f"Flow, {title}", W, H, "", body)
  SCREENS[f"flow-{name}-dark"] = (f"Flow, {title}, dark", W, H, "dark", body)

# ---------------------------------------------------------------- The same flow on one sheet


def board(theme):
  scale, gap = .58, 56
  fw, fh = int(W * scale), int(H * scale)
  ink = "#1B1F24" if theme != "dark" else "#F2F4F7"
  bg = "#C9CFD9" if theme != "dark" else "#2A3038"
  cells = ""
  for i, (_, title, text, body) in enumerate(FLOW):
    # The seventh frame is alone in its row and carries the key beside it.
    cells += (f'<figure style="width:{fw}px"><figcaption style="height:78px;color:{ink}">'
              f'<div style="font:700 26px/32px Inter;letter-spacing:-.02em">{i + 1}. {title}</div>'
              f'<div style="font:400 17px/22px Inter;margin-top:4px">{text}</div></figcaption>'
              f'<div class="fr" style="width:{fw}px;height:{fh}px"><div class="cv {theme}" style="width:{W}px;height:{H}px;'
              f'transform:scale({scale});transform-origin:0 0">{body}</div></div></figure>')
  key = [("How it is going", "A frame with flat text. Information only. Its one button is Why?"),
         ("What was said", "Theirs on the left, yours on the right in blue. Only what was really said."),
         ("Your answer", "The blue area. The large line says what is happening and what a tap does."),
         ("A speaker mark", "One tap says it out loud."),
         ("A pill with an outline", "You can tap it. Information never looks like this."),
         ("The bottom bar", "The same five buttons, in the same places, in every step.")]
  rows = "".join(f'<div style="margin-top:16px"><div style="font:700 19px/25px Inter">{a}</div>'
                 f'<div style="font:400 17px/23px Inter">{b}</div></div>' for a, b in key)
  cells += (f'<figure style="width:{fw}px;color:{ink};padding:78px 30px 0"><div style="font:700 26px/32px Inter;'
            f'letter-spacing:-.02em">How to read every step</div>{rows}</figure>')
  width = fw * 2 + gap * 3
  height = 40 + 4 * (78 + fh + 40)
  return width, height, (f'<div style="width:{width}px;height:{height}px;background:{bg};padding:36px {gap}px;display:flex;'
                         f'flex-wrap:wrap;gap:40px {gap}px;align-content:flex-start">{cells}</div>')


for suffix, theme in (("", ""), ("-dark", "dark")):
  bw, bh, bb = board(theme)
  SCREENS["storyboard" + suffix] = (
    "One question and one answer, step by step" + (", dark" if suffix else ""), bw, bh, "raw", bb)

# ---------------------------------------------------------------- A tense moment

TENSE_Q = "I have asked you twice now. Can you come on Friday or not?"
TENSE_L = [("You, spoken by Vocalis", OTHER), ("They", "You never said that. This is getting ridiculous.")]
TENSE = answer("They asked you a question.", "Tap an answer and Vocalis says it out loud.",
               f'<div class="line1"><span style="color:var(--pr)">{ic("bulb", 26)}</span>'
               f'<div class="gr how" style="margin:0">You do not have to answer now.</div>'
               f'<span class="b s48">Words to slow it down</span></div>' + ready(), OWNWAY)
tense = screen(status(tone=("Negative", "probably")) + controls(), said(TENSE_L, asked(TENSE_Q)), TENSE, dock())
SCREENS["tense"] = ("A tense moment: one line of help, the same places", W, H, "", tense)
SCREENS["tense-dark"] = ("A tense moment, dark", W, H, "dark", tense)
SCREENS["tense-contrast"] = ("A tense moment, Increase Contrast with Reduce Transparency", W, H, "hc", tense)

WHY = f"""<section class="status" aria-label="Why" style="flex:none;gap:12px">
<div class="row"><h3 class="h2 gr">Why?</h3><span class="b s44">{ic("x", 20)}Close</span></div>
<div><div class="s">Tone, probably Negative. They said:</div><div class="cap">“This is getting ridiculous.”</div></div>
<div><div class="s">Style, Formal</div><div class="cap">Full sentences, no slang.</div></div>
<div class="s" style="color:var(--tx)">Vocalis reads words, not feelings. It can be wrong. It says nothing about you.</div>
<div><span class="b s44">Not helpful</span></div></section>"""
SCREENS["tense-why"] = (
  "Why?: one button explains all the readings. It opens above the question; the answer area does not move", W, H, "",
  screen(status(tone=("Negative", "probably"), why_open=True) + controls(), said([], asked(TENSE_Q), extra=WHY), TENSE, dock()))

# ---------------------------------------------------------------- Message (was Chat)

MSG = "Hi! Are you still OK to help on Saturday? We start at 9. Also can you bring the big table? Let me know today please"
MOWN = "yes saturday ok. no table, no car"
MOTHER = "Yes, I can help on Saturday at 9. I can’t bring the table, I have no car."


def msg_controls():
  return (f'<div class="ctl g"><span class="b gl stk2" style="width:112px">{ic("paste", 24)}Paste next message</span>'
          f'<span class="b gl stk2" style="width:100px">{ic("x", 24)}Close message</span></div>')


def msg_dock(text=MOWN, button="Show other ways", width=410):
  return (f'<div class="dockw"><div class="dock g"><span class="b gl s72">{ic("mic", 28)}Dictate</span>'
          f'<div class="field" style="width:{width}px;flex:none;border-radius:20px">{text}<span class="car"></span></div>'
          f'<span class="b gl s72">{button}</span><span class="vr"></span>'
          f'<span class="b gl s72 dim">{ic("stop", 28)}Stop voice</span></div></div>')


def msg_pick_dock():
  """While the wordings are shown the words are on their card, once: the field is closed."""
  return (f'<div class="dockw"><div class="dock g"><span class="b gl s72">{ic("mic", 28)}Dictate</span>'
          f'<span class="b gl s72">{ic("keyboard", 28)}Change your words</span><span class="vr"></span>'
          f'<span class="b gl s72 dim">{ic("stop", 28)}Stop voice</span></div></div>')


MSG_ZONE = f"""<section class="zone them" aria-label="Their message"><div class="zt"><h2 class="h2">Their message</h2><span class="s">not kept</span></div>
<div class="cap">{MSG}</div>
{asked("", "They asked you two things", button=False, multiple='<div class="t">1. “Are you still OK to help on Saturday?”</div><div class="t" style="margin-top:8px">2. “Can you bring the big table?”</div><div class="s" style="color:var(--tx);margin-top:8px">They want an answer today.</div>')}</section>"""


def message(copied=False):
  best = sentence("Another way to say it, by Vocalis", "sounds clear and friendly", MOTHER, best=True, copy_first=True)
  now, how = "Pick one. Both say what you wrote.", "Tap Copy, then paste it in your chat app. Vocalis sends nothing."
  if copied:
    now, how = "Copied. Now paste it in your chat app.", "It stays on this iPad. Vocalis sends nothing."
    best = best.replace(f'{ic("copy")}Copy', f'{ic("check")}Copied')
  z3 = answer(now, how, sentence("Your words", "short", MOWN, copy_first=True)
              + best,
              FOOT)
  return screen(status("message", ("Positive", "probably"), "Casual", message=True) + msg_controls(), MSG_ZONE, z3, msg_pick_dock())


SCREENS["message"] = ("Message (was Chat): pick a wording and copy it", W, H, "", message())
SCREENS["message-dark"] = ("Message, dark", W, H, "dark", message())
SCREENS["message-copied"] = ("Message, copied: what to do next", W, H, "", message(copied=True))


def keyboard():
  rows = "".join("<div>" + "".join(f"<i>{k}</i>" for k in r) + "</div>" for r in
                 ["qwertyuiop", "asdfghjkl", ["⇧", *"zxcvbnm", ",", ".", "⇧"]])
  return (f'<div class="kb" style="position:absolute;left:0;right:0;bottom:0;height:330px">{rows}'
          f'<div><i style="flex:1">.?123</i><i style="flex:6">space</i><i style="flex:1">return</i></div></div>')


strip = (f'<section class="status" aria-label="How their message sounds" style="flex:none;padding:6px 8px 6px 16px"><div class="row" style="gap:18px">'
         f'<h2 class="h2">How their message sounds</h2><div class="val">{ic("g-positive", 24)}Positive<span class="q">probably</span></div>'
         f'<div class="val">{ic("g-casual", 24)}Casual</div><span class="sp"></span><span class="b s44">Why?</span></div></section>')
SCREENS["message-typing"] = (
  "Message with the keyboard open: the question and what you write stay in view", W, H, "",
  f"""{rail("Talk").replace('class="side"', 'class="side" style="display:none"')}
<main class="ct" style="left:16px;bottom:344px;gap:12px">{strip}
<div class="zones" style="grid-template-columns:480px 1fr">
<section class="zone them" aria-label="Their message"><div class="zt"><h2 class="h2">Their message</h2><span class="sp"></span><span class="b s44">Show all of it</span></div>
{asked("", "They asked you two things", button=False, multiple='<div class="t">1. “Are you still OK to help on Saturday?”</div><div class="t">2. “Can you bring the big table?”</div>')}</section>
{answer("Write it your way.", "Short is fine. Vocalis then shows a clearer way to say the same thing.")}</div>
{msg_dock(width=520)}</main>{keyboard()}""")

# ---------------------------------------------------------------- Variants of the moments

SCREENS["options-say-myself"] = (
  "Pick one, for someone who answers “I say it myself”: Show large comes first", W, H, "",
  screen(flow(), said(L1, asked(ASKED)), pick(own="show"), dock(own="show")))
MORE = ('<div><div style="padding:0 4px 8px"><b class="h3">Make the second one</b></div><div class="row" style="gap:8px">' + "".join(f'<span class="b gr">{x}</span>' for x in ["Softer", "Firmer", "Shorter", "Clearer"])
        + f'<span class="b">{ic("x", 20)}Close</span></div></div>')
SCREENS["options-more-ways"] = (
  "Pick one, Change how it sounds opened: a tap changes the second wording only", W, H, "",
  screen(flow(), said(L1, asked(ASKED)), pick(foot=MORE), dock()))
SCREENS["nothing-heard"] = (
  "Nothing heard after Answer by voice", W, H, "",
  screen(flow(), said(L1, asked(ASKED)), answer(
    "Vocalis did not catch that.", "This happens. It says nothing about your voice. The question is still here.",
    f'<div class="row" style="gap:12px"><span class="b s72 gr">{ic("mic", 28)}Try again</span>'
    f'<span class="b s72 gr">{ic("keyboard", 28)}Type instead</span></div>' + ready()), dock()))
SCREENS["paused"] = (
  "Paused: everything stays readable", W, H, "",
  screen(status("paused") + controls(paused=True), said(L1, asked(ASKED)), answer(
    "Listening is paused.", "What was said stays here to read. You can still answer. <b>Answer by voice</b> turns the microphone on only until Done.",
    f'<div class="row" style="gap:12px"><span class="b s72 gr">{ic("play", 26)}Resume listening</span>'
    f'<span class="b s72 gr">Clear what was said</span></div>'), dock()))
SCREENS["end-ask"] = (
  "End asks once, in the answer area, before anything is deleted", W, H, "",
  screen(flow().replace(controls(), controls(ending=True)), said(AFTER), answer(
    "End this conversation?", "Vocalis stops listening. What the others said is deleted. Your own lines and a short summary are saved in History. "
    "To stop and read in peace, use Pause listening instead.",
    f'<div class="row" style="gap:12px"><span class="b s72 gr">End conversation</span>'
    f'<span class="b s72 gr">Go back</span></div>'), dock()))

ENDED = f"""{rail("Talk")}
<main class="ct" style="gap:14px"><div class="top"><section class="status" aria-label="Status" style="flex:1">
<div class="bd2"><div class="it"><div class="val">{ic("mic", 26)}Not listening</div><div class="s" style="color:var(--tx)">The conversation ended. The microphone is off.</div></div></div></section></div>
<section class="zone them" style="flex:1;gap:18px" aria-label="Summary"><div><div class="now">Conversation with Dr. Lima</div>
<div class="how">Summary written by Vocalis. It may be wrong; you can change it. What the others said was deleted.</div></div>
<div style="display:grid;grid-template-columns:1fr 1fr;gap:14px">
<div class="ask"><h3 class="h3">What it was about</h3><div class="t" style="margin-top:4px">Moving your appointment, because the doctor is away on Monday.</div></div>
<div class="ask"><h3 class="h3">What was agreed</h3><div class="t" style="margin-top:4px">Thursday at 15:00.</div></div>
<div class="ask"><h3 class="h3">What you said you would do</h3><div class="t" style="margin-top:4px">Bring your test results.</div></div>
<div class="ask"><h3 class="h3">Still open</h3><div class="t" style="margin-top:4px">Whether the doctor calls before the visit.</div></div></div>
<div class="row" style="margin-top:auto"><span class="b">{ic("pencil", 22)}Change summary</span><span class="b">{ic("clock", 22)}Open in History</span>
<span class="sp"></span><span class="b">Start another</span></div></section>{dock()}</main>"""
SCREENS["ended"] = ("Ended: the summary in parts; an empty part is left out", W, H, "", ENDED)

# ---------------------------------------------------------------- Portrait, compact, large text


def portrait(z3, lines, ask=ASKED):
  return f"""{rail("Talk")}
<main class="ct" style="gap:12px"><div class="top" style="flex-direction:column;gap:12px">{status()}
{controls(horizontal=True).replace("Pause listening", "Pause")}</div>
<div class="zones" style="grid-template-columns:1fr;grid-template-rows:minmax(0,1fr) auto">{said(lines, asked(ask))}{z3}</div>
{dock(width="medium")}</main>"""


SCREENS["portrait-they-ask"] = ("Portrait, They ask: the same three areas, one under the other", 834, 1210, "", portrait(TURN, L1[1:]))
SCREENS["portrait-options"] = ("Portrait, Pick one", 834, 1210, "", portrait(pick(), L1[2:]))


def compact(z3):
  bar = (f'<div class="row" style="gap:8px;flex:none;align-items:stretch"><section class="status" aria-label="How it is going" style="padding:8px 12px 10px">'
         f'<h2 class="h3">How it is going</h2><div class="s" style="color:var(--tx);line-height:20px">Listening. No audio is kept. A short summary is saved.</div>'
         f'<div class="row" style="gap:12px"><div class="val" style="font-size:18px;gap:5px">{ic("g-neutral", 22)}Neutral</div>'
         f'<div class="val" style="font-size:18px;gap:5px">{ic("g-formal", 22)}Formal</div></div></section>'
         f'<div class="col" style="gap:8px;justify-content:space-between">{urgent_small()}<span class="b s48" style="width:68px;padding:0">Why?</span></div></div>')
  ctl = (f'<div class="row" style="gap:8px;flex:none"><span class="b s48 gr">{ic("pause", 20)}Pause</span>'
         f'<span class="b s48 gr">{ic("x", 20)}End</span><span class="b s48 gr">{ic("more")}More</span></div>')
  dk = (f'<div class="dock g" style="min-height:72px;border-radius:36px;padding:6px;gap:5px;flex:none">'
        + "".join(f'<span class="b gl stk gr" style="height:62px;padding:0 2px;font-size:13px;line-height:15px;white-space:normal;border-radius:20px;text-align:center">{ic(i, 22)}{t}</span>'
                  for i, t in [("tiles", "Say a phrase"), ("speak", "I need a moment"), ("keyboard", "Type"), ("mic", "Answer by voice"), ("stop", "Stop voice")]) + '</div>')
  return f"""<main class="ct" style="left:10px;right:10px;top:10px;bottom:10px;gap:8px">{bar}{ctl}
<div style="flex:1;min-height:0;overflow:hidden;display:flex;flex-direction:column;gap:8px">
<section class="zone them" style="padding:10px 12px 12px;border-radius:22px;gap:8px;flex:none"><div class="row"><h2 class="h3 gr">What was said</h2><span class="b s44">Show 3 lines</span></div>
<div class="ask" style="padding:8px 12px"><b class="h3">They asked you</b><div class="cap" style="font-size:19px;line-height:25px">“{ASKED}”</div></div></section>{z3}</div>{dk}{tabs("Talk", "flex:none")}</main>"""


SCREENS["compact-they-ask"] = (
  "Narrow window, They ask. The part between the controls and the bar scrolls", 375, 834, "",
  compact('<section class="zone you" style="padding:10px 12px;border-radius:22px;gap:7px"><div><h2 class="h3">Your answer</h2><div class="now" style="font-size:21px;line-height:26px">They asked you a question.</div>'
          '<div class="s" style="color:var(--tx)">Tap one and Vocalis says it.</div></div><div class="ans" style="gap:8px">'
          + "".join(f'<span class="b" style="height:56px;font-size:17px;line-height:20px;padding:0 10px;gap:8px;{'grid-column:1 / 3' if len(t) > 5 else ''}">{ic("speak", 20)}{t}</span>' for t in ["Yes.", "No.", "I don’t know.", "Can you say that another way?"])
          + '</div></section>'))

# ---------------------------------------------------------------- Urgent, and one new question in first run


def utile(text):
  return (f'<span class="b" style="height:128px;border-radius:40px;font-size:25px;line-height:30px;white-space:normal;gap:14px;padding:0 22px;justify-content:flex-start">'
          f'{ic("speak", 28)}{text}</span>')


SCREENS["urgent"] = (
  "Urgent: says what it does not do", W, H, "",
  screen(flow(), said(L1, asked(ASKED)), TURN, dock()).replace('<div class="urg g">', '<div class="urg g" style="visibility:hidden">')
  + f"""<div class="scrim"></div><section class="panel" aria-label="Urgent" style="position:absolute;left:16px;top:50%;transform:translateY(-50%);width:860px;padding:22px;
box-shadow:0 18px 48px rgba(24,36,64,.28),inset 0 0 0 3px var(--er)"><div class="row" style="align-items:flex-start;padding:0 0 16px 4px"><span style="color:var(--er)">{ic("urgent", 34)}</span>
<div class="gr"><div class="h1" style="color:var(--er)">Urgent</div><div class="t" style="margin-top:2px">Tap one and Vocalis says it out loud, here. <b>It does not call anyone.</b></div></div>
<span class="b">{ic("x")}Close</span></div><div style="display:grid;grid-template-columns:repeat(3,1fr);gap:12px">
{utile("I need help now")}{utile("Please wait. I am typing")}{utile("I am in pain")}{utile("Yes")}{utile("No")}{utile("Please ask someone to call Ana")}</div>
<div class="row" style="padding-top:16px"><span class="b">{ic("person", 22)}Show my contacts</span><span class="sp"></span>
<span class="b">Change these</span></div></section>""")


def way(icon, title, text):
  return (f'<div class="b" style="height:auto;flex:1;border-radius:40px;padding:26px 28px;flex-direction:column;align-items:flex-start;gap:12px;white-space:normal;line-height:1.35">'
          f'<span style="color:var(--pr)">{ic(icon, 40)}</span><span style="font:700 25px/31px Inter">{title}</span>'
          f'<span style="font:400 18px/25px Inter">{text}</span></div>')


SCREENS["first-run-answer"] = (
  "First run, new step: how the user answers", W, H, "",
  f"""<main class="ct" style="align-items:center"><div class="row" style="align-self:stretch"><span class="b gl">{ic("chevl", 20)}Back</span><span class="sp"></span><b>Step 4 of 6</b><span class="sp"></span><span class="b gl">Skip set-up</span></div>
<div style="width:800px;flex:1;display:flex;flex-direction:column;justify-content:center;gap:20px"><div><div class="h0">How do you want to answer?</div>
<div class="cap" style="margin-top:6px">Tap one to go on. You can change it at any time, also during a conversation.</div></div>
<div class="row" style="gap:16px;align-items:stretch">{way("speak", "Vocalis speaks for me", "I choose the words. Vocalis says them out loud.")}{way("person", "I say it myself", "Vocalis shows the words large. I read them out.")}</div></div></main>{urgent_only()}""")


# ---------------------------------------------------------------- Start, less on screen, no model, large text

FAVS = ["I need a break", "Please speak slowly", "Thank you", "Can you write that down?", "I use this app to talk", "Yes, that is fine"]


def pills(names, height=76):
  return ('<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:12px">' + "".join(
    f'<span class="b" style="height:{height}px;border-radius:{height // 2}px;font-size:19px;line-height:23px;white-space:normal;gap:12px">{ic("speak", 24)}{n}</span>' for n in names) + "</div>")


OFF = (f'<section class="status" aria-label="Status"><div class="bd2"><div class="it"><div class="val">{ic("mic", 26)}Not listening</div>'
       '<div class="s" style="color:var(--tx)">{}</div></div></div></section>')
SCREENS["start"] = (
  "Start: nothing is running yet", W, H, "", f"""{rail("Talk")}
<main class="ct" style="gap:14px"><div class="top">{OFF.format("The microphone is off. It turns on only when you start a conversation or tap Answer by voice.")}</div>
<div style="padding:8px 6px 0"><div class="h0">What do you need?</div></div>
<div style="display:grid;grid-template-columns:1fr 1fr;gap:14px;flex:none">
<section class="zone them"><h2 class="now">Talk with someone here</h2><div class="how" style="margin:0">Vocalis shows what was said, how it is going, and helps with your answer.</div>
<div class="row"><span class="b pri">{ic("mic")}Start a conversation</span><span class="b">See an example</span></div></section>
<section class="zone them"><h2 class="now">Answer a message</h2><div class="how" style="margin:0">Paste a message you got. Vocalis shows what they ask and helps you write back.</div>
<div class="row"><span class="b">{ic("paste")}Open a message</span></div></section></div>
<section class="zone you" style="flex:1"><div class="zt"><h2 class="h2">Favourite phrases</h2><span class="s" style="color:var(--tx)">Tap one and Vocalis says it out loud</span></div>{pills(FAVS, 72)}</section>
{dock()}</main>""")
SCREENS["show-less"] = (
  "Show less: no readings and no help line; everything else stays in its place", W, H, "",
  screen(status(simple=True) + controls(less=True), said(L1, asked(ASKED)), TURN, dock()))
SCREENS["no-model"] = (
  "No AI model: what works is all that is shown", W, H, "", f"""{rail("Talk")}
<main class="ct" style="gap:14px"><div class="top">{OFF.format("Vocalis can speak for you. It cannot follow a conversation yet.")}
<div class="ctl g"><span class="b gl">{ic("download")}Add the AI model</span></div></div>
{answer("Tap one and Vocalis says it out loud.", "Or tap Type, below, and write your own.",
        sub("Ready-made answers") + pills(["Yes.", "No.", "I don’t know."]) + pills(["Can you say that another way?", "Please give me time.", "Can you write that down?"])
        + '<div style="height:4px"></div>' + sub("Favourite phrases") + pills(["I need a break", "Please speak slowly", "Thank you"]), style="flex:1")}
{dock().replace(f'<span class="b gl s72">{ic("mic", 28)}<span>Answer by voice</span></span>', "")}</main>""")

BIG = "font:700 50px/58px Inter;letter-spacing:-.02em"


def big_bottom():
  """The largest text size: the dock, then Pause and Urgent, then the four places."""
  s = f"{BTN};font-size:40px;line-height:44px;min-height:96px;padding:8px 14px;gap:14px"
  places = "".join(
    f'<a style="display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;height:108px;border-radius:44px;font:600 37px/1 Inter;'
    f'{"background:var(--lens);box-shadow:inset 0 0 0 3px var(--pr);color:var(--pr)" if n == "Talk" else ""}">{ic(i, 40)}{n}</a>'
    for i, n in [("talk", "Talk"), ("tiles", "Phrases"), ("clock", "History"), ("sliders", "Settings")])
  return (f'<div class="g" style="border-radius:56px;padding:8px;display:grid;grid-template-columns:repeat(6,1fr);gap:8px;flex:none">'
          f'<span class="b gl" style="{s};grid-column:span 3">{ic("mic", 44)}Answer by voice</span>'
          f'<span class="b gl dim" style="{s};grid-column:span 3">{ic("stop", 44)}Stop voice</span>'
          f'<span class="b gl" style="{s};grid-column:span 2">{ic("pause", 40)}Pause</span>'
          f'<span class="b gl" style="{s};grid-column:span 2">{ic("more", 40)}More</span>'
          f'<span class="b" style="{s};grid-column:span 2;color:var(--er);box-shadow:inset 0 0 0 3px var(--er)">{ic("urgent", 40)}Urgent</span></div>'
          f'<nav class="g" aria-label="Places" style="border-radius:52px;padding:8px;display:grid;grid-template-columns:repeat(4,1fr);gap:4px;flex:none">{places}</nav>')


BTN = "height:auto;min-height:104px;font-size:48px;line-height:54px;border-radius:52px;padding:14px 30px;gap:20px;white-space:normal"
SCREENS["large-text"] = (
  "They ask, at the largest text size, portrait. The middle scrolls", 834, 1210, "",
  f"""<main class="ct" style="left:16px;gap:14px"><section class="status" style="flex:none;padding:14px 22px;gap:4px" aria-label="How it is going"><div style="font:700 40px/48px Inter">How it is going</div>
<div class="row" style="gap:16px;{BIG}">{level((18, 40, 26, 46, 22))}Listening</div><div style="font:400 40px/48px Inter">No audio is kept. A short summary is saved.</div></section>
<div style="flex:1;min-height:0;overflow:hidden;display:flex;flex-direction:column;gap:14px"><section class="zone them" style="flex:none;padding:18px 24px"><div style="font:700 40px/48px Inter">What was said</div><div class="ask"><div style="font:700 40px/48px Inter">They asked you</div>
<div style="font:400 50px/58px Inter;letter-spacing:-.02em">“{ASKED}”</div></div></section>
<section class="zone you" style="flex:none;padding:18px 24px"><div style="font:700 40px/48px Inter">Your answer</div><div style="{BIG}">Tap one and Vocalis says it.</div>
<span class="b" style="{BTN}">{ic("speak", 48)}Yes.</span><span class="b" style="{BTN}">{ic("speak", 48)}No.</span></section></div>
{big_bottom()}</main>""")



def check(who, text):
  """A line while "Check a line" is on: a button, still with its label and on its own side."""
  mine = who.startswith("You")
  pos = "align-self:flex-end;border-bottom-right-radius:6px;background:var(--you)" if mine else "align-self:stretch"
  return (f'<span class="b" style="height:auto;white-space:normal;flex-direction:column;align-items:flex-start;gap:0;border-radius:24px;'
          f'padding:9px 18px 11px;font:400 19px/25px Inter;flex:none;{pos}"><span class="s">{who}</span>{text}</span>')


SCREENS["check-a-line"] = (
  "Listening, with the two gated helpers for what was said; Check a line is on", W, H, "",
  screen(flow(), said([], extra='<div class="s" style="color:var(--tx)">Tap a line to see what it might mean, or to say who said it.</div>'
                      + "".join(check(*line) for line in L1),
    foot='<div class="row" style="gap:8px"><span class="b s48 gr">Catch me up</span><span class="b on s48 gr">Check a line</span></div>'), LISTEN, dock()))
