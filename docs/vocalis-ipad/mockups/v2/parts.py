"""Shared styles, icons and components of the v2 mockups. See build.py."""

ICONS = {
  "talk": '<path d="M4 5.5h16v10.500H11.500L7 20v-4H4z"/>',
  "tiles": '<rect x="4" y="4.500" width="7" height="6.500" rx="2"/>'
           '<rect x="13" y="4.500" width="7" height="6.500" rx="2"/>'
           '<rect x="4" y="13" width="7" height="6.500" rx="2"/>'
           '<rect x="13" y="13" width="7" height="6.500" rx="2"/>',
  "clock": '<circle cx="12" cy="12" r="8"/><path d="M12 7.500V12l3 2"/>',
  "sliders": '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/>'
             '<circle cx="15" cy="7" r="2.200"/><circle cx="9" cy="17" r="2.200"/>',
  "urgent": '<path d="M12 4 21 19.500H3z"/><path d="M12 10v4.500M12 17v.4"/>',
  "mic": '<rect x="9" y="3" width="6" height="11" rx="3"/>'
         '<path d="M5.500 11.500a6.500 6.500 0 0 0 13 0M12 18v3"/>',
  "keyboard": '<rect x="3" y="6" width="18" height="12" rx="2.500"/>'
              '<path d="M7 10h.1M11 10h.1M15 10h.1M8 14.500h8"/>',
  "stop": '<rect x="6.500" y="6.500" width="11" height="11" rx="2.500" fill="currentColor"/>',
  "speak": '<path d="M4 9.500v5h3.500L12 18.500v-13L7.500 9.500z"/>'
           '<path d="M15.500 9a4 4 0 0 1 0 6M18 6.500a8 8 0 0 1 0 11"/>',
  "copy": '<rect x="8.500" y="8.500" width="11" height="11" rx="2.500"/>'
          '<path d="M15.500 8.500V6.500a2 2 0 0 0-2-2h-7a2 2 0 0 0-2 2v7a2 2 0 0 0 2 2h2"/>',
  "more": '<circle cx="6" cy="12" r="1.400" fill="currentColor"/>'
          '<circle cx="12" cy="12" r="1.400" fill="currentColor"/>'
          '<circle cx="18" cy="12" r="1.400" fill="currentColor"/>',
  "pause": '<path d="M9 6v12M15 6v12" stroke-width="3"/>',
  "play": '<path d="M8 5.500v13l10-6.500z" fill="currentColor"/>',
  "bulb": '<path d="M9 17h6M10 20.500h4M12 3.500a6 6 0 0 0-3.500 10.800V17h7v-2.700A6 6 0 0 0 12 3.500z"/>',
  "pin": '<path d="M9 4h6l-1 6 3 3H7l3-3zM12 13v7"/>',
  "hand": '<path d="M8 12.500V6.500a1.500 1.500 0 0 1 3 0V11V5a1.500 1.500 0 0 1 3 0v6V6.500a1.500 1.500 0 0 1 3 0'
          'V14a6.500 6.500 0 0 1-6.500 6.500A6 6 0 0 1 5.500 18L4 14.500a1.400 1.400 0 0 1 2.500-1.200L8 15"/>',
  "wave": '<path d="M4 10v4M8 6v12M12 9v6M16 4v16M20 10v4"/>',
  "check": '<path d="m5 12.500 4.500 4.500L19 7.500"/>',
  "x": '<path d="M6 6l12 12M18 6 6 18"/>',
  "share": '<path d="M12 15V4M8 7.500l4-4 4 4M7 11H5v9.500h14V11h-2"/>',
  "search": '<circle cx="11" cy="11" r="6.500"/><path d="m16 16 4.500 4.500"/>',
  "plus": '<path d="M12 5v14M5 12h14"/>',
  "star": '<path d="m12 4 2.500 5.200 5.700.8-4.100 4 1 5.700-5.100-2.700-5.100 2.700 1-5.700-4.100-4 5.700-.8z"/>',
  "starf": '<path d="m12 4 2.500 5.200 5.700.8-4.100 4 1 5.700-5.100-2.700-5.100 2.700 1-5.700-4.100-4 5.700-.8z" '
           'fill="currentColor"/>',
  "pencil": '<path d="M4 20l1-4L16.500 4.500l3 3L8 19zM14.500 6.500l3 3"/>',
  "trash": '<path d="M5 7h14M10 7V4.500h4V7M7 7l1 13h8l1-13"/>',
  "chevd": '<path d="m7 10 5 5 5-5"/>',
  "chevr": '<path d="m10 7 5 5-5 5"/>',
  "chevl": '<path d="m14 7-5 5 5 5"/>',
  "expand": '<path d="M14 4h6v6M10 20H4v-6M20 4l-7 7M4 20l7-7"/>',
  "lock": '<rect x="5.500" y="10.500" width="13" height="9.500" rx="2.500"/>'
          '<path d="M8.500 10.500V8a3.500 3.500 0 0 1 7 0v2.500"/>',
  "chip": '<rect x="7" y="7" width="10" height="10" rx="2"/>'
          '<path d="M10 3.500V7M14 3.500V7M10 17v3.500M14 17v3.500M3.500 10H7M3.500 14H7M17 10h3.500M17 14h3.500"/>',
  "person": '<circle cx="12" cy="8.500" r="3.500"/><path d="M5 20a7 7 0 0 1 14 0"/>',
  "eye": '<path d="M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12z"/>'
         '<circle cx="12" cy="12" r="2.800"/>',
  "aa": '<path d="M3 18 7.500 6 12 18M4.500 14.500h6M14.500 18v-4a3 3 0 0 1 6 0v4M14.500 15.500h6"/>',
  "doc": '<path d="M7 3.500h7l4 4V20.500H7z"/><path d="M14 3.500v4h4M9.500 12h5M9.500 15.500h5"/>',
  "paste": '<rect x="6" y="5" width="12" height="15.500" rx="2.500"/>'
           '<path d="M9.500 5V3.500h5V5M9 11h6M9 14.500h4"/>',
  "sparkle": '<path d="M12 4l1.800 5.200L19 11l-5.200 1.800L12 18l-1.800-5.200L5 11l5.200-1.800z"/>',
  "shield": '<path d="M12 3.500 19 6v6c0 4.500-3 7.500-7 8.500-4-1-7-4-7-8.500V6z"/>',
  "globe": '<circle cx="12" cy="12" r="8"/><path d="M4 12h16M12 4c3 3 3 13 0 16M12 4c-3 3-3 13 0 16"/>',
  "arrowr": '<path d="M5 12h14M13 6l6 6-6 6"/>',
  "undo": '<path d="M9 8H4V3M4.500 8A8 8 0 1 1 4.500 15"/>',
  "quiet": '<rect x="4" y="5" width="16" height="14" rx="3"/><path d="M8 15h8"/>',
  "lines": '<path d="M5 6h14M5 11h14M5 16h9"/>',
  "download": '<path d="M12 4v11M8 11.500l4 4 4-4M5 20h14"/>',
  "wifioff": '<path d="M4 4l16 16M8.500 15.500a5 5 0 0 1 7 0M5.500 12a9 9 0 0 1 4-2.300M14 9.500a9 9 0 0 1 4.500 2.500'
             'M12 19v.1"/>',
  "info": '<circle cx="12" cy="12" r="8"/><path d="M12 11v5M12 8v.2"/>',
  "bubbleq": '<path d="M4 5.500h16v10.500H11.500L7 20v-4H4z"/>'
             '<path d="M10 9.200a2 2 0 1 1 3 1.800c-.7.4-1 .8-1 1.500M12 14v.2"/>',
  "bubbleyou": '<path d="M4 5.500h16v10.500H11.500L7 20v-4H4z"/><path d="M8.500 10.700h6.500M12.700 8.200l2.500 2.500-2.500 2.500"/>',
  "live": '<circle cx="12" cy="12" r="3" fill="currentColor"/>'
          '<path d="M6.500 6.500a8 8 0 0 0 0 11M17.500 6.500a8 8 0 0 1 0 11"/>',
  "list": '<path d="M9 6.500h11M9 12h11M9 17.500h11M4.500 6.500h.1M4.500 12h.1M4.500 17.500h.1" stroke-width="2.400"/>',
  # Reading glyphs: one shape per state, so states differ without colour.
  "g-positive": '<circle cx="12" cy="12" r="8.500"/><path d="M12 8v8M8 12h8"/>',
  "g-negative": '<rect x="4" y="4" width="16" height="16" rx="2"/><path d="M8 12h8"/>',
  "g-neutral": '<path d="M12 3.500 20.500 12 12 20.500 3.500 12z"/>',
  "g-mixed": '<circle cx="12" cy="12" r="8.500"/><path d="M12 3.500a8.500 8.500 0 0 1 0 17z" fill="currentColor"/>',
  "g-unclear": '<circle cx="12" cy="12" r="8.500" stroke-dasharray="3 3.200"/>'
               '<path d="M9.800 9.600a2.300 2.300 0 1 1 3.400 2c-.8.5-1.200 1-1.200 1.800M12 16.400v.2"/>',
  "g-formal": '<rect x="4.500" y="4" width="15" height="16" rx="1.500"/><path d="M8 9h8M8 12.500h8M8 16h5"/>',
  "g-casual": '<path d="M3 12c2-5.500 4.500-5.500 6 0s4 5.500 6 0 4-5 6-1"/>',
  "g-playful": '<path d="M12 3.500l2 6 6.500 2.500-6.500 2.500-2 6-2-6L3.500 12 10 9.500z"/>',
  "g-steady": '<path d="M6 9v6M12 9v6M18 9v6" stroke-width="3"/>',
  "g-louder": '<path d="M6 14v3M12 10v7M18 5v12" stroke-width="3"/>',
  "g-faster": '<path d="m5 6 6 6-6 6M13 6l6 6-6 6"/>',
  "g-overlap": '<circle cx="9" cy="12" r="5.500"/><circle cx="15" cy="12" r="5.500"/>',
  "g-quiet": '<path d="M4 12h.1M8 12h.1M12 12h.1M16 12h.1M20 12h.1" stroke-width="3"/>',
}


def ic(name, size=24, cls=""):
  """Inline placeholder icon. Decorative: the label next to it carries the name."""
  return (f'<svg class="i {cls}" width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" '
          f'stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" '
          f'aria-hidden="true">{ICONS[name]}</svg>')


CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{font:17px/1.35 Inter,-apple-system,"SF Pro Text",system-ui,sans-serif;background:#8E96A3;
  -webkit-font-smoothing:antialiased;letter-spacing:-.011em}
.mk{height:28px;background:#14181D;color:#fff;font:500 13px/28px Inter,sans-serif;padding:0 14px;
  white-space:nowrap;overflow:hidden;letter-spacing:0}
.i{flex:none;display:block}
/* Tokens. Values match section 3 of the specification. */
.cv,.sub{--bg:#F5F6F8;--sf:#FFFFFF;--tx:#1B1F24;--t2:#4A5260;--pr:#1F5FBF;--op:#FFFFFF;--se:#E3E8F0;
  --bd:#7A8494;--ln:#D9DEE6;--as:#E4EDFB;--er:#B3261E;--ok:#1B7A3D;--wa:#8A5A00;
  --gl:rgba(255,255,255,.56);--glb:rgba(255,255,255,.9);--lens:rgba(255,255,255,.86);
  --gsh:0 12px 32px rgba(24,36,64,.13),0 1px 2px rgba(24,36,64,.08);
  --csh:0 1px 2px rgba(24,36,64,.05),0 4px 14px rgba(24,36,64,.04);
  --a1:#DDE8FC;--a2:#EAE4FB;--a3:#DDF0F4;--scrim:rgba(20,28,44,.40)}
.dark{--bg:#101317;--sf:#1C2128;--tx:#F2F4F7;--t2:#B4BCC8;--pr:#6FA3F5;--op:#0B1220;--se:#2B3340;
  --bd:#7C8696;--ln:#2E3641;--as:#1A2A44;--er:#FF8A80;--ok:#5ED18A;--wa:#F0B84A;
  --gl:rgba(46,54,68,.58);--glb:rgba(255,255,255,.16);--lens:rgba(255,255,255,.13);
  --gsh:0 12px 32px rgba(0,0,0,.45),0 1px 2px rgba(0,0,0,.4);--csh:none;
  --a1:#172848;--a2:#261D44;--a3:#10302F;--scrim:rgba(0,0,0,.5)}
/* Increase Contrast with Reduce Transparency: flat, solid, outlined. */
.hc{--bg:#FFFFFF;--sf:#FFFFFF;--tx:#000000;--t2:#2E3440;--pr:#0B3F94;--se:#D5DCE8;--bd:#4A5260;
  --ln:#4A5260;--as:#D6E4FA;--er:#8E1510;--ok:#0F5C2A;--wa:#6B4300;--gl:#FFFFFF;--glb:#4A5260;
  --lens:#FFFFFF;--gsh:none;--csh:none;--a1:#FFFFFF;--a2:#FFFFFF;--a3:#FFFFFF}
.t-neg{--a1:#F6E4C8}
.t-pos{--a1:#CFEFE7}
.t-unc{--a1:#E3E7ED;--a2:#EAECF1;--a3:#E6E9EE}
.dark.t-neg{--a1:#38290F}
.cv{position:relative;overflow:hidden;color:var(--tx);background:var(--bg)}
.cv:before{content:"";position:absolute;inset:-10%;pointer-events:none;background:
  radial-gradient(46% 52% at 12% 4%,var(--a1) 0,transparent 72%),
  radial-gradient(48% 56% at 96% 92%,var(--a2) 0,transparent 72%),
  radial-gradient(38% 40% at 70% 0%,var(--a3) 0,transparent 70%)}
.cv>*{position:relative}
.sub{position:relative;overflow:hidden;color:var(--tx);background:
  radial-gradient(60% 60% at 8% 0%,var(--a1) 0,transparent 72%),
  radial-gradient(60% 60% at 100% 100%,var(--a2) 0,transparent 72%),var(--bg)}
.hc.dark{--bg:#000000;--sf:#0E1115;--tx:#FFFFFF;--t2:#D8DEE8;--pr:#9CC2FF;--op:#000000;--se:#2B3340;
  --bd:#B4BCC8;--ln:#B4BCC8;--as:#14233B;--er:#FFB3AD;--ok:#86E8AB;--wa:#FFD27A;--gl:#0E1115;--glb:#B4BCC8;
  --lens:#0E1115;--a1:#000000;--a2:#000000;--a3:#000000}
/* Control layer: glass. */
.g{background:var(--gl);-webkit-backdrop-filter:blur(30px) saturate(1.8);
  backdrop-filter:blur(30px) saturate(1.8);border:1px solid var(--glb);box-shadow:var(--gsh)}
.hc .g{-webkit-backdrop-filter:none;backdrop-filter:none;border:2px solid var(--bd)}
/* Content layer: solid cards. */
.c{background:var(--sf);border-radius:24px;padding:16px;box-shadow:var(--csh)}
.hc .c{border:2px solid var(--bd)}
.dark .c{box-shadow:inset 0 0 0 1px rgba(255,255,255,.05)}
.dark .c.best,.dark .c.rp.best{box-shadow:inset 0 0 0 2.500px var(--pr)}
.hc .c.best{border:3px solid var(--pr)}
.hc .tip,.hc .soft{box-shadow:inset 0 0 0 2px var(--bd)}
.hc .b.talk{box-shadow:inset 0 0 0 3px var(--pr)}
.soft{background:var(--as)}
/* Type. */
.h0{font:700 34px/40px Inter;letter-spacing:-.022em}
.h1{font:700 28px/34px Inter;letter-spacing:-.02em}
.h2{font:700 20px/26px Inter;letter-spacing:-.015em}
.h3{font:600 17px/22px Inter}
.t{font:400 21px/28px Inter;letter-spacing:-.014em}
.cap{font:400 20px/27px Inter;letter-spacing:-.012em}
.s{font:400 16px/21px Inter;color:var(--t2)}
.xs{font:500 13px/18px Inter;color:var(--t2);letter-spacing:0}
.word{font:700 24px/29px Inter;letter-spacing:-.022em;white-space:nowrap}
.m{color:var(--t2)} .b7{font-weight:700} .b6{font-weight:600}
/* Buttons. One filled button on a screen. */
.b{font:600 17px/1 Inter;height:56px;padding:0 18px;border-radius:999px;border:0;display:inline-flex;
  align-items:center;justify-content:center;gap:8px;color:var(--tx);background:var(--se);
  white-space:nowrap;flex:none;letter-spacing:-.011em}
.b.pri{background:var(--pr);color:var(--op)}
.b.gl{background:var(--lens);box-shadow:inset 0 0 0 1px var(--glb)}
.b.out{background:transparent;box-shadow:inset 0 0 0 1.500px var(--bd)}
.b.pl{background:transparent}
.b.lk{background:transparent;color:var(--pr);padding:0 12px}
.hc .b.lk{color:var(--pr)}
.b.ico{width:56px;padding:0}
.b.s44{height:44px;font-size:16px;padding:0 14px} .b.s44.ico{width:44px;padding:0}
.b.s48{height:48px;padding:0 16px} .b.s48.ico{width:48px;padding:0}
.b.s72{height:72px;font-size:20px;padding:0 26px} .b.s72.ico{width:72px;padding:0}
.b.dim{color:var(--t2)}
.b.talk{box-shadow:inset 0 0 0 2px var(--pr);color:var(--pr)} .b.talk span{color:var(--tx)}
.b.red{color:var(--er);box-shadow:inset 0 0 0 2px var(--er);background:var(--lens)}
.b.redf{background:var(--er);color:#fff} .dark .b.redf{color:#1B0A08}
.hc .b:not(.pri):not(.redf){box-shadow:inset 0 0 0 2px var(--bd)}
.hc .b.red{box-shadow:inset 0 0 0 3px var(--er)}
.chip{font:600 16px/1 Inter;height:44px;padding:0 16px;border-radius:999px;display:inline-flex;
  align-items:center;gap:6px;background:var(--sf);color:var(--tx);box-shadow:inset 0 0 0 1px var(--ln)}
.chip.on{background:var(--as);box-shadow:inset 0 0 0 2px var(--pr);font-weight:700}
.hc .chip{box-shadow:inset 0 0 0 2px var(--bd)} .hc .chip.on{box-shadow:inset 0 0 0 3px var(--pr)}
.row{display:flex;align-items:center;gap:12px} .col{display:flex;flex-direction:column;gap:12px;min-width:0}
.gr{flex:1;min-width:0} .sp{flex:1}
/* Place switcher. */
.side{position:absolute;left:16px;top:50%;transform:translateY(-50%);width:92px;display:flex;
  flex-direction:column;align-items:center;gap:14px}
.rail{width:92px;border-radius:46px;padding:8px;display:flex;flex-direction:column;gap:4px}
.rail a{position:relative;height:76px;border-radius:38px;display:flex;flex-direction:column;align-items:center;
  justify-content:center;gap:5px;font:500 14px/1 Inter;color:var(--tx);letter-spacing:0}
.rail a.on{background:var(--lens);box-shadow:inset 0 0 0 2px var(--pr),0 2px 8px rgba(24,36,64,.10);
  font-weight:700;color:var(--pr)}
.hc .rail a.on{box-shadow:inset 0 0 0 3px var(--pr)}
.rail a .dot{position:absolute;right:14px;top:10px;width:10px;height:10px;border-radius:5px;
  background:var(--pr);box-shadow:0 0 0 2px var(--sf)}
.urg{width:84px;height:84px;border-radius:42px;flex:none;
  display:flex;flex-direction:column;align-items:center;justify-content:center;gap:3px;
  font:700 14px/1 Inter;color:var(--er);box-shadow:var(--gsh),inset 0 0 0 2px var(--er);letter-spacing:0}
.tabs{display:flex;border-radius:36px;padding:6px;gap:2px}
.tabs a{flex:1;height:60px;border-radius:30px;display:flex;flex-direction:column;align-items:center;
  justify-content:center;gap:3px;font:500 13px/1 Inter;letter-spacing:0;color:var(--tx)}
.tabs a.on{background:var(--lens);box-shadow:inset 0 0 0 2px var(--pr);font-weight:700;color:var(--pr)}
/* Canvas regions. */
.ct{position:absolute;left:124px;right:16px;top:16px;bottom:16px;display:flex;flex-direction:column;gap:12px}
.bar{min-height:64px;border-radius:32px;padding:4px 4px 4px 20px;display:flex;align-items:center;gap:10px;flex:none}
.bar .st{min-width:0}
.bar.spk{padding-left:4px}
.lv{display:flex;align-items:center;gap:3px;height:28px;color:var(--pr)}
.lv i{width:4px;border-radius:2px;background:currentColor}
.band{display:flex;align-items:center;gap:20px;padding:2px 4px 0 6px;flex:none;min-height:60px}
.rd{display:flex;align-items:center;gap:12px;min-width:0}
.rd .pl{width:52px;height:52px;border-radius:18px;background:var(--lens);display:grid;place-items:center;
  flex:none;box-shadow:inset 0 0 0 1px var(--glb),0 2px 10px rgba(24,36,64,.07)}
.hc .rd .pl{box-shadow:inset 0 0 0 2px var(--bd)}
.cols{flex:1;min-height:0;display:grid;grid-template-columns:400px 1fr;grid-template-rows:minmax(0,1fr);gap:20px}
.cols>.col{min-height:0;overflow:hidden}
.fadeb{-webkit-mask-image:linear-gradient(to top,transparent 0,#000 44px);mask-image:linear-gradient(to top,transparent 0,#000 44px)}
.stream{flex:1;min-height:0;display:flex;flex-direction:column;justify-content:flex-end;gap:10px;
  padding:0 6px;-webkit-mask-image:linear-gradient(to bottom,transparent 0,#000 22px);
  mask-image:linear-gradient(to bottom,transparent 0,#000 22px);overflow:hidden}
.hc .stream{-webkit-mask-image:none;mask-image:none}
.me{align-self:flex-end;max-width:86%;background:var(--as);border-radius:22px 22px 6px 22px;padding:9px 16px}
.hc .me{box-shadow:inset 0 0 0 2px var(--bd)}
.rp{display:grid;grid-template-columns:1fr auto;gap:14px;align-items:center;padding:12px 12px 12px 20px}
.rp.best{box-shadow:inset 0 0 0 2.500px var(--pr),var(--csh)}
.rp.v{grid-template-columns:1fr;gap:10px;padding:14px 14px 14px 18px}
.tip{border-radius:28px;padding:10px 10px 10px 18px;display:flex;align-items:center;gap:14px;flex:none}
.dockw{display:flex;justify-content:center;flex:none}
.dock{min-height:88px;border-radius:44px;padding:8px;display:flex;align-items:center;gap:8px}
.b.stk{flex-direction:column;gap:3px;font-size:13px;padding:0 10px}
.zh{display:flex;align-items:center;gap:8px;height:32px;flex:none;padding:0 6px}
.field{height:72px;border-radius:36px;background:var(--sf);box-shadow:inset 0 0 0 1.500px var(--bd);
  display:flex;align-items:center;padding:0 22px;font:400 21px/1 Inter;color:var(--tx);flex:1;min-width:0}
.field .ph{color:var(--t2)} .field .car{width:2px;height:28px;background:var(--pr);margin-left:2px}
.panel{border-radius:32px;padding:14px;background:var(--sf);
  box-shadow:0 18px 48px rgba(24,36,64,.22),0 0 0 1px var(--ln)}
.dark .panel{box-shadow:0 18px 48px rgba(0,0,0,.6),0 0 0 1px var(--ln)}
.hc .panel{box-shadow:0 0 0 2px var(--bd)}
.scrim{position:absolute;inset:0;background:var(--scrim)}
.sep{height:1px;background:var(--ln);border:0} .hc .sep{height:2px}
.tog{width:58px;height:34px;border-radius:17px;background:var(--bd);flex:none;position:relative}
.tog:after{content:"";position:absolute;top:3px;left:3px;width:28px;height:28px;border-radius:14px;background:#fff}
.tog.on{background:var(--pr)} .tog.on:after{left:27px}
.tog b{position:absolute;top:8px;font:700 12px/18px Inter;color:#fff;letter-spacing:0}
.tog.on b{left:9px} .tog:not(.on) b{right:8px}
.sk{border-radius:10px;background:linear-gradient(90deg,var(--se),var(--ln),var(--se));height:22px}
.tile{background:var(--sf);border-radius:24px;padding:16px 18px;min-height:104px;display:flex;
  flex-direction:column;justify-content:space-between;gap:10px;box-shadow:var(--csh)}
.hc .tile{border:2px solid var(--bd)}
.lr{display:flex;align-items:center;gap:14px;padding:14px 16px;border-radius:22px;min-height:76px}
.lr.on{background:var(--sf);box-shadow:inset 0 0 0 2px var(--pr),var(--csh)}
.bdg{display:inline-flex;align-items:center;gap:6px;font:600 14px/1 Inter;height:28px;padding:0 10px;
  border-radius:14px;background:var(--se);color:var(--tx);letter-spacing:0}
.ring{width:72px;height:72px;flex:none}
.kbd{font:600 13px/1 Inter;padding:5px 8px;border-radius:7px;box-shadow:inset 0 0 0 1px var(--bd);
  color:var(--t2);letter-spacing:0}
.fr{position:relative;border-radius:22px;overflow:hidden;box-shadow:0 2px 14px rgba(0,0,0,.25)}
.gray{filter:grayscale(1)}
.note{font:500 14px/19px Inter;color:#EAF0FA;letter-spacing:0}
"""


def page(title, width, height, theme, body):
  """A full HTML document: a label strip, then the screen at width x height."""
  return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>Mockup v2: {title}</title>
<style>{CSS}</style>
</head>
<body>
<div class="mk" style="width:{width}px">MOCKUP v2, not the app. {title}. {width} x {height}. Example text is invented.</div>
<div class="cv {theme}" style="width:{width}px;height:{height}px">
{body}
</div>
</body>
</html>
"""


PLACES = [("talk", "Talk"), ("tiles", "Phrases"), ("clock", "History"), ("sliders", "Settings")]


def rail(active, session_dot=False, urgent=True):
  """Floating place switcher on the leading edge. Urgent is apart, directly under it:
  it travels with the switcher and never depends on the bottom edge of the window."""
  items = ""
  for icon, name in PLACES:
    on = ' class="on" aria-current="page"' if name == active else ""
    dot = '<span class="dot"></span>' if (session_dot and name == "Talk" and active != "Talk") else ""
    items += f'<a{on}>{ic(icon, 28)}{name}{dot}</a>'
  urg = f'<div class="urg g">{ic("urgent", 28)}Urgent</div>' if urgent else ""
  return f'<div class="side"><nav class="rail g" aria-label="Places">{items}</nav>{urg}</div>'


def urgent_only():
  return (f'<div class="side"><div style="height:332px"></div>'
          f'<div class="urg g">{ic("urgent", 28)}Urgent</div></div>')


def zone_head(title, note="", right=""):
  """A visible title for a zone. It is also the VoiceOver heading of the zone."""
  n = f'<span class="s">· {note}</span>' if note else ""
  return f'<div class="zh"><div class="h2">{title}</div>{n}<span class="sp"></span>{right}</div>'


def tabs(active, style=""):
  """Compact place switcher: a floating capsule at the bottom."""
  items = ""
  for icon, name in PLACES:
    on = ' class="on" aria-current="page"' if name == active else ""
    items += f'<a{on}>{ic(icon, 26)}{name}</a>'
  return f'<nav class="tabs g" aria-label="Places" style="{style}">{items}</nav>'


def level(heights=(10, 22, 14, 26, 12)):
  return '<span class="lv" aria-hidden="true">' + "".join(
    f'<i style="height:{h}px"></i>' for h in heights) + '</span>'


NOTICE = "No audio is kept. A short summary is saved."


def convbar(state="listening", mode="Choose", mode_open=False, kind="talk", speaking=None,
            short=False, show_mode=True):
  """Top capsule of Talk: what the app hears, in words another person can read.

  Every control keeps its place in every state. While the app speaks, a second Stop takes
  the place of the level mark at the leading end; Pause stays where it is."""
  def status(title, sub):
    return (f'<div class="st"><div class="h2">{title}</div>'
            f'<div class="s" style="color:var(--tx)">{sub}</div></div>')
  if state == "listening":
    left = level() + status("Listening", NOTICE)
    ctl = f'<span class="b gl">{ic("pause")}Pause</span>'
  elif state == "paused":
    left = ic("pause", 28) + status("Paused", "Nothing is being heard.")
    ctl = f'<span class="b gl">{ic("play")}Resume</span>'
  elif state == "live":
    left = level((14, 26, 18, 28, 16)) + status("Live is on", "I listen all the time and speak when you stop.")
    ctl = f'<span class="b gl">{ic("pause")}Pause</span>'
  elif state == "chat":
    left = ic("paste", 28) + status("Chat", "The microphone is off. Nothing is sent anywhere.")
    ctl = ""
  else:
    left = ic("mic", 28) + status("Not listening", "The microphone is off.")
    ctl = ""
  cls = "bar g"
  if speaking:
    name = "Live is on. Speaking" if state == "live" else "Speaking"
    width = 200 if short else 330
    left = (f'<span class="b redf">{ic("stop")}Stop</span>'
            f'<div class="st"><div class="h2">{name}</div>'
            f'<div class="s" style="color:var(--tx);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;'
            f'max-width:{width}px">{speaking}</div></div>')
    cls += " spk"
  mode_cls = "b pri" if mode_open else "b gl"
  quiet = f'<span class="b gl">{ic("quiet")}Quiet</span>'
  right = ""
  if kind == "talk" and show_mode:
    right = (f'{quiet}<span class="{mode_cls}">{mode}{ic("chevd", 20)}</span>'
             f'<span class="b gl">End</span>')
  elif kind == "talk":
    # Narrower windows: what does not fit goes under More, the mode first.
    right = (f'{quiet}<span class="b gl">End</span>'
             f'<span class="b gl ico" title="More: How I reply">{ic("more")}</span>')
  elif kind == "chat":
    right = '<span class="b gl">Close chat</span>'
  elif kind == "idle":
    right = f'<span class="b gl">{mode}{ic("chevd", 20)}</span>'
  return f'<header class="{cls}">{left}<span class="sp"></span>{ctl}{right}</header>'


def reading(label, word, glyph, qual=""):
  q = f' <span class="s" style="font-weight:500">{qual}</span>' if qual else ""
  return (f'<div class="rd"><div class="pl">{ic(glyph, 32)}</div>'
          f'<div><div class="s">{label}</div><div class="word">{word}{q}</div></div></div>')


def band(items, extra=True, style="", why_open=False):
  """How it is going: a word and a shape per reading, on the open canvas."""
  why_cls = "b s44 pri" if why_open else "b s44 out"
  ctl = (f'<span class="sp"></span><span class="{why_cls}">Why?</span>'
         '<span class="b s44 lk">Hide</span>') if extra else ""
  return (f'<section class="band" aria-label="How it is going" style="{style}">'
          f'{"".join(items)}{ctl}</section>')


def reply(tag, note, text, best=False, vertical=False, speaking=False, compact=False,
          copy_first=False):
  """One reply card. Every card is the same size; only the suggested one is filled."""
  mark = f'<span style="color:var(--pr)">{ic("sparkle", 18)}</span>' if best else ""
  size = "s48" if compact else ""
  grow = "flex:1" if vertical else "min-width:112px"
  speak_cls = "b pri" if (best and not copy_first) else ("b out" if copy_first else "b")
  copy_cls = "b pri" if (best and copy_first) else "b out"
  speak = f'<span class="{speak_cls} {size}" style="{grow}">{ic("speak")}Speak</span>'
  if speaking:
    speak = f'<span class="b {size}" style="{grow}">{level((8, 18, 12, 20, 10))}Speaking</span>'
  copy = f'<span class="{copy_cls} {size}">{ic("copy")}Copy</span>'
  if copy_first:
    copy = f'<span class="{copy_cls} {size}" style="{grow}">{ic("copy")}Copy</span>'
    speak = f'<span class="{speak_cls} {size}">{ic("speak")}Speak</span>'
  first, second = (copy, speak) if copy_first else (speak, copy)
  acts = (f'<div class="row" style="gap:8px">{first}{second}'
          f'<span class="b out ico {size}" title="More">{ic("more")}</span></div>')
  cls = "c rp" + (" best" if best else "") + (" v" if vertical else "")
  return (f'<article class="{cls}"><div><div class="row s" style="gap:6px">{mark}'
          f'<b style="color:var(--tx)">{tag}</b><span>· {note}</span></div>'
          f'<div class="t" style="margin-top:3px">{text}</div></div>{acts}</article>')


def tip(title, text, action, compact=False):
  if compact:
    return (f'<section class="tip soft" aria-label="Tip" style="padding:12px 14px">'
            f'<span style="color:var(--pr)">{ic("bulb", 28)}</span>'
            f'<div class="gr"><div class="h3">{title}</div><div class="s">{text}</div></div>'
            f'{ic("chevr", 22)}</section>')
  return (f'<section class="tip soft" aria-label="Tip"><span style="color:var(--pr)">{ic("bulb", 30)}</span>'
          f'<div class="gr"><div class="h3">{title}</div><div class="s" style="color:var(--tx)">{text}</div></div>'
          f'<span class="b" style="background:var(--sf)">{action}</span>'
          f'<span class="b out">Why?</span><span class="b lk">Not now</span></section>')


def dock(state="ready", talk="Talk again", field=None, speaking=None, narrow=False,
         field_primary=True, field_width=500):
  """Bottom capsule: Ready phrases, Type, Talk, Stop. Stop never leaves it, in any state.
  When nothing is speaking Stop is plain, with its name at full text contrast."""
  stop_cls = "b redf s72" if speaking else "b gl s72 dim"
  stop = f'<span class="{stop_cls}">{ic("stop", 28)}Stop</span>'
  if field is not None:
    speak_cls = "b pri s72" if field_primary else "b gl s72"
    inner = (f'<span class="b gl s72 stk" style="width:84px">{ic("hand", 28)}Ready</span>'
             f'<div class="field" style="width:{field_width}px;flex:none">{field}</div>'
             f'<span class="b gl s72">Suggest</span>'
             f'<span class="{speak_cls}">{ic("speak", 28)}Speak as typed</span>{stop}')
    return f'<div class="dockw"><div class="dock g">{inner}</div></div>'
  width = 190 if narrow else 250
  talk_cls = "b pri s72" if state == "idle" else "b gl s72 talk"
  mid = f'<span class="{talk_cls}" style="min-width:{width}px">{ic("mic", 30)}<span>{talk}</span></span>'
  if state == "live":
    mid = f'<span class="b gl s72" style="min-width:{width}px">{ic("live", 30)}Turn off Live</span>'
  if state == "recording":
    mid = (f'<span class="b pri s72" style="min-width:{width}px">{level((12, 30, 20, 34, 16))}'
           f'I am listening to you. Tap when done</span>')
  ready = f'<span class="b gl s72">{ic("hand", 28)}Ready phrases</span>'
  if narrow:
    ready = f'<span class="b gl s72">{ic("hand", 28)}Ready</span>'
  if state == "ready-open":
    ready = f'<span class="b pri s72">{ic("hand", 28)}Ready phrases</span>'
  inner = f'{ready}<span class="b gl s72">{ic("keyboard", 28)}Type</span>{mid}{stop}'
  return f'<div class="dockw"><div class="dock g">{inner}</div></div>'


def nowspeaking(text):
  """Outside Talk the dock is only this capsule, and only while speech runs."""
  return (f'<div class="dockw"><div class="dock g" style="padding:8px 8px 8px 24px">'
          f'<div class="row" style="gap:12px;margin-right:12px">{level((10, 24, 16, 28, 12))}'
          f'<div><div class="xs">Speaking</div><div class="h3">{text}</div></div></div>'
          f'<span class="b gl s72">{ic("expand", 26)}Show large</span>'
          f'<span class="b redf s72">{ic("stop", 28)}Stop</span></div></div>')


def toggle(on=True):
  return f'<span class="tog {"on" if on else ""}"><b>{"I" if on else "O"}</b></span>'


def setting(title, text, on=True, control=None):
  ctl = control if control is not None else toggle(on)
  return (f'<div class="row" style="padding:12px 0;gap:16px"><div class="gr"><div class="h3">{title}</div>'
          f'<div class="s">{text}</div></div>{ctl}</div>')


def title_bar(title, right=""):
  """Top row of Phrases, History and Settings: a large title on the canvas, tools in glass."""
  return (f'<header class="row" style="height:64px;flex:none;padding-left:6px">'
          f'<div class="h0">{title}</div><span class="sp"></span>{right}</header>')


def searchfield(text="Search", width=300):
  return (f'<div class="g row" style="height:56px;border-radius:28px;padding:0 18px;width:{width}px;gap:10px">'
          f'{ic("search")}<span class="m">{text}</span></div>')
