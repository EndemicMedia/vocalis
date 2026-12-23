# Landing page photo briefs

The landing page (`index.html`) has four photo slots and one share image. Each slot currently shows an SVG placeholder from `assets/photos/`. This document says what each photo must show, at what size, and how to put the real file in.

Vocalis is not released. The photos are illustrative: they must never look like pictures of real Vocalis users, of a working product, or of a customer story. Every photo on the page keeps its "Illustrative image" caption after the swap.

## The set at a glance

| File (final) | Pixels | Ratio | Max size | Where |
| --- | --- | --- | --- | --- |
| `assets/photos/hero-conversation.jpg` | 1600 × 1200 | 4:3 | 250 KB | Hero, beside the headline |
| `assets/photos/who-communicating.jpg` | 1200 × 800 | 3:2 | 140 KB | "Who Vocalis is for", card 1 |
| `assets/photos/who-supporting.jpg` | 1200 × 800 | 3:2 | 140 KB | "Who Vocalis is for", card 2 |
| `assets/photos/who-professional.jpg` | 1200 × 800 | 3:2 | 140 KB | "Who Vocalis is for", card 3 |
| `assets/photos/og-share.jpg` | 1200 × 630 | 1.91:1 | 250 KB | Link previews (`og:image`), not on the page |

Only the hero photo loads with the page. The three card photos load lazily when the visitor scrolls near them.

The explanatory pictures stay as drawn art and are not part of this set: the planned-design example in "How it is meant to work" and `assets/today.svg`.

## File format

All five files are JPEG, named `.jpg`:

- sRGB, progressive, quality about 80. Lower the quality until the file is under the maximum size above.
- Exactly the pixel size in the table. Most generators cannot produce exact sizes: generate at the right aspect ratio and at least the target size, then crop and scale down.
- Remove location and device metadata.

JPEG is used because one file then works in every browser the page supports, and because link previews do not accept SVG and do not reliably accept WebP.

## How to swap a placeholder for the real photo

For each of the four page photos:

1. Save the photo as `assets/photos/<name>.jpg`.
2. In `index.html`, find the line `src="./assets/photos/<name>.svg"` and change `.svg` to `.jpg`. That is the only line to change.
3. Delete `assets/photos/<name>.svg`.

For the share image:

1. Save it as `assets/photos/og-share.jpg` and delete `assets/photos/og-share.svg`.
2. In the `<head>` of `index.html` there is a comment that starts "Share image". Move the five `<meta>` lines out of that comment and delete the line `<meta name="twitter:card" content="summary" />` below it.

Then run `npm test`. The tests fail if a `.jpg` in `assets/photos/` is not exactly the documented pixel size or is over the maximum size, if a referenced file is missing, or if the share image is announced before `og-share.jpg` exists.

Alt texts and captions are already in `translations.js` in all five languages, under the keys named in each brief. If the photo you accept differs from its brief (for example the person is standing, not sitting), update that key in every language.

## Shared style guide

Put this in front of every generation so the five images look like one set. Each prompt below already repeats the essentials and can be used alone.

**Look**

- Documentary, editorial photography. It should look like a photographer spent a quiet hour with these people, not like a stock shoot or an advert.
- Natural window light or open shade, soft and slightly warm. No flash, no studio lighting, no dramatic shadows.
- Full-frame camera look with a 35 mm to 50 mm lens at about f/2.8 to f/4: the people are sharp, the background is gently soft but still readable as a real place.
- Camera at the eye level of the person who is communicating. Never looking down on someone who is seated.
- Colours: warm neutrals that sit well on the page background (cream `#FAF7F1`): oat, wood, off-white, soft grey, muted green. One small indigo or deep blue item per photo (a mug, a sweater, a cushion) to echo the page accent `#4338CA`. No strong colour grading, no teal-and-orange, no HDR.
- Real skin texture, real hair, lived-in rooms. A little clutter is good.

**People**

- Adults only, shown as the adults they are. Ages from the twenties to the seventies across the set, a mix of genders, skin tones and backgrounds.
- A different person in every photo. No one appears twice, so that the set does not read as one person's story.
- Disability is neither hidden nor put on display. Some people in the set have a visible disability and some do not, which is true of people who use communication aids.
- The person using the iPad is in charge of it. Nobody else touches it, points at it or holds the person's hand on it.
- People look at each other or at what they are doing, not at the camera. Expressions are ordinary: attentive, amused, concentrating. No big posed smiles.
- Everyday clothes. Everyday moments: breakfast, a coffee, the sofa, a table at work or school.

**The iPad**

- A plain tablet in a plain case or on a plain stand. No brand logo visible.
- The screen is turned away from the camera, dark, or out of focus. Nothing readable on it: no interface, no text, no icons, no glow lighting a face.
- No invented accessories: no head pointers, eye trackers, speakers or mounts, unless the brief names one.

**Never**

- Hospital rooms, beds, gowns, white coats, scrubs, stethoscopes, medication, medical equipment in view.
- Pity or rescue: a lonely figure at a window, tears, a helper leaning over, a hand guiding a hand, a comforting pat.
- "Inspiration": arms raised, thumbs up, sunrise silhouettes.
- Graphics of any kind: speech bubbles, sound waves, floating icons, holograms, robots or other "AI" imagery.
- Any text in the picture: on screens, mugs, posters, books, clothing, signs.

**Before accepting an image, check**

- Hands: five fingers each, natural joints, a believable grip.
- The tablet: one of it, flat and rectangular, nothing legible on the screen, no logo.
- No letters or pseudo-letters anywhere in the frame.
- Faces, hands and the tablet are inside the safe area given in the brief.
- At the size shown on the page (about 350 px wide on a phone) it is still clear what is happening.

## 1. Hero: `hero-conversation`

| | |
| --- | --- |
| Placeholder now | `assets/photos/hero-conversation.svg` |
| Final file | `assets/photos/hero-conversation.jpg` |
| Pixel size | 1600 × 1200 |
| Aspect ratio | 4:3 |
| Format, max size | JPEG, 250 KB |
| Where it appears | Top of the page, in the hero. Right of the headline on wide screens, below the buttons on tablets and phones. Loads immediately. |
| Line to change | `src="./assets/photos/hero-conversation.svg"` in the `<img id="hero-image">` tag |
| Alt text key | `heroPhotoAlt` (caption: `heroPhotoCaption`) |

**Crops**

- Desktop (960 px and wider): a 4:5 portrait cut from the centre. Only x 320 to 1280 is visible, at full height. The left and right 320 px are cut off.
- Tablet and phone (below 960 px): the whole 4:3 frame.
- Safe area for both: faces, hands and the tablet inside x 380 to 1220, y 90 to 1110. The corners are rounded, so keep them unimportant. What sits outside x 320 to 1280 must be pleasant but dispensable (more table, more kitchen, a shoulder).

**Prompt**

> Documentary editorial photograph, natural and unposed. A Black woman in her late fifties with short grey-flecked natural hair, wearing an oat-coloured cardigan, sits at a wooden kitchen table in the centre of the frame, seen from the front at a slight angle. On the table in front of her a plain tablet stands in a simple stand, seen from behind so that its screen is not visible to the camera. One of her hands rests on the table next to the tablet. She has just looked up from it and is looking, with an amused, attentive expression, at a person sitting across the table from her. That second person is at the far left edge of the frame, seen from behind as a soft out-of-focus shoulder and the back of a head. Morning light from a window on the right, soft and slightly warm. On the table: two mugs, one of them deep indigo blue, a plate with toast, a bowl of fruit. Behind her a lived-in home kitchen, gently out of focus: shelves, a plant, a kettle. Camera at her eye level, 35 mm lens on a full-frame camera at f/3.2. Warm neutral colours, cream, wood and soft grey, true-to-life skin texture, no colour grading. The woman, her hands and the tablet all sit in the central 55 percent of the frame width, with calm space above her head. No text, letters, logos or readable screen anywhere in the picture. Landscape format, 4:3.

**Negative prompt**

> text, letters, numbers, captions, watermark, logo, brand mark, user interface, app screen, icons, readable or glowing screen, screen facing the camera, speech bubbles, sound waves, holograms, robots, hospital, clinic, medical equipment, white coat, scrubs, sad or pitying mood, tears, loneliness, someone leaning over her, hand guiding her hand, someone else touching the tablet, looking at the camera, posed stock-photo smile, thumbs up, children, extra fingers, deformed hands, two tablets, bent tablet, illustration, cartoon, 3D render, painting, HDR, oversaturated colours, teal and orange grading, lens flare, heavy vignette, flash lighting, studio backdrop

**Alt text**

> A woman sits at a kitchen table with an iPad on a stand in front of her and looks up at the person sitting across from her.

The other four languages are in `translations.js` under `heroPhotoAlt`.

## 2. Who it is for, card 1: `who-communicating`

| | |
| --- | --- |
| Placeholder now | `assets/photos/who-communicating.svg` |
| Final file | `assets/photos/who-communicating.jpg` |
| Pixel size | 1200 × 800 |
| Aspect ratio | 3:2 |
| Format, max size | JPEG, 140 KB |
| Where it appears | Section "Who Vocalis is for", card "If speaking is difficult for you". Top of the card on desktop and phone, a square beside the text on tablets. Loads lazily. |
| Line to change | `src="./assets/photos/who-communicating.svg"` |
| Alt text key | `whoUserPhotoAlt` (caption: `photoCaption`) |

**Crops** (the same for all three card photos)

- Desktop (960 px and wider) and phone (below 600 px): the whole 3:2 frame.
- Tablet (600 to 959 px): a square cut from the centre. Only x 200 to 1000 is visible.
- Safe area: faces, hands and the tablet inside x 250 to 950, y 60 to 600.
- The "Illustrative image" label sits on the photo in the lower left corner. In the longest language on a tablet it reaches about x 840 and starts about y 625. Keep the bottom quarter (below y 600) calm (table, floor, sofa).

**Prompt**

> Documentary editorial photograph, natural and unposed. A South Asian man in his mid-thirties with a short beard, wearing a denim jacket over a grey T-shirt, sits in a compact modern wheelchair at a small round table outside a neighbourhood café. He is in the centre of the frame, seen from the front at a slight angle. A plain tablet in a sturdy plain case is propped on the table in front of him, seen from the side and behind so that its screen is not visible to the camera. He is typing on it with one finger, relaxed and concentrating, with the hint of a smile, as if he is writing something he looks forward to saying. Next to the tablet a coffee cup with a deep indigo blue saucer. Behind him a quiet street with trees and a café window, gently out of focus. Open shade on a bright day, soft even light. Camera at his eye level, 50 mm lens on a full-frame camera at f/2.8. Warm neutral colours, true-to-life skin texture, no colour grading. He, his hands and the tablet sit in the central 55 percent of the frame width; the lower left corner shows only pavement and table edge. No face, hand or tablet in the bottom quarter of the frame. No text, letters, logos or readable screen anywhere in the picture. Landscape format, 3:2.

**Negative prompt**

> text, letters, numbers, signs with writing, menu boards, watermark, logo, brand mark, user interface, app screen, icons, readable or glowing screen, screen facing the camera, speech bubbles, sound waves, holograms, robots, hospital, clinic, medical equipment, hospital-style wheelchair, someone pushing the wheelchair, camera looking down on him, sad or pitying mood, loneliness, empty isolated setting, inspirational pose, arms raised, thumbs up, looking at the camera, posed stock-photo smile, children, extra fingers, deformed hands, two tablets, bent tablet, illustration, cartoon, 3D render, painting, HDR, oversaturated colours, teal and orange grading, lens flare, heavy vignette, flash lighting

**Alt text**

> A man who uses a wheelchair sits at a café table and types on an iPad.

The other four languages are in `translations.js` under `whoUserPhotoAlt`.

## 3. Who it is for, card 2: `who-supporting`

| | |
| --- | --- |
| Placeholder now | `assets/photos/who-supporting.svg` |
| Final file | `assets/photos/who-supporting.jpg` |
| Pixel size | 1200 × 800 |
| Aspect ratio | 3:2 |
| Format, max size | JPEG, 140 KB |
| Where it appears | Section "Who Vocalis is for", card "If you support someone". Top of the card on desktop and phone, a square beside the text on tablets. Loads lazily. |
| Line to change | `src="./assets/photos/who-supporting.svg"` |
| Alt text key | `whoSupporterPhotoAlt` (caption: `photoCaption`) |

**Crops**

Same as card 1: full 3:2 frame on desktop and phone, centre square (x 200 to 1000) on tablets, safe area x 250 to 950 and y 60 to 600, bottom quarter calm.

The card text says that the person using Vocalis decides what it says. The photo must show that: he holds the tablet, she listens.

**Prompt**

> Documentary editorial photograph, natural and unposed. Two people sit side by side on a comfortable sofa in a lived-in living room, close together in the centre of the frame. On the right, a Latino man in his seventies with grey hair and a grey moustache, wearing a checked shirt, holds a plain tablet in a plain case on his lap with both hands; the tablet is tilted toward him, so the camera sees only its back and edge, not the screen. He is looking at the woman beside him with a dry, humorous expression, as if he has just made his point. On the left, a woman in her thirties with dark curly hair, wearing a deep indigo blue sweater, is turned toward him with one arm resting on the back of the sofa. She is looking at his face, not at the tablet, listening and starting to laugh. She does not touch the tablet. Late afternoon window light from the left, soft and warm. Behind them a bookshelf with plants and framed pictures, gently out of focus. Camera at their seated eye level, 35 mm lens on a full-frame camera at f/3.2. Warm neutral colours, true-to-life skin texture, no colour grading. Both faces, his hands and the tablet sit in the central 55 percent of the frame width; the lower left corner shows only sofa fabric. No face, hand or tablet in the bottom quarter of the frame. No text, letters, logos or readable screen anywhere in the picture. Landscape format, 3:2.

**Negative prompt**

> text, letters, numbers, book titles, watermark, logo, brand mark, user interface, app screen, icons, readable or glowing screen, screen facing the camera, speech bubbles, sound waves, holograms, robots, hospital, care home, medical equipment, walking frame, blanket over knees, nurse, uniform, sad or pitying mood, tears, worried expression, comforting hand on shoulder, hand guiding his hand, woman holding or touching or pointing at the tablet, woman looking at the screen, him looking confused, looking at the camera, posed stock-photo smile, thumbs up, children, extra fingers, deformed hands, two tablets, bent tablet, illustration, cartoon, 3D render, painting, HDR, oversaturated colours, teal and orange grading, lens flare, heavy vignette, flash lighting

**Alt text**

> An older man with an iPad on his lap and a younger woman sit side by side on a sofa. She is looking at him and listening.

The other four languages are in `translations.js` under `whoSupporterPhotoAlt`.

## 4. Who it is for, card 3: `who-professional`

| | |
| --- | --- |
| Placeholder now | `assets/photos/who-professional.svg` |
| Final file | `assets/photos/who-professional.jpg` |
| Pixel size | 1200 × 800 |
| Aspect ratio | 3:2 |
| Format, max size | JPEG, 140 KB |
| Where it appears | Section "Who Vocalis is for", card "If you are a speech therapist or teacher". Top of the card on desktop and phone, a square beside the text on tablets. Loads lazily. |
| Line to change | `src="./assets/photos/who-professional.svg"` |
| Alt text key | `whoTherapistPhotoAlt` (caption: `photoCaption`) |

**Crops**

Same as card 1: full 3:2 frame on desktop and phone, centre square (x 200 to 1000) on tablets, safe area x 250 to 950 and y 60 to 600, bottom quarter calm.

The card text says there is no clinical evidence yet. The photo must not look like a treatment session with a result: two people at a table, one typing, one waiting.

**Prompt**

> Documentary editorial photograph, natural and unposed. Two women sit next to each other at the corner of a light wooden table in a bright, ordinary room at a school or community centre, close together in the centre of the frame. On the right, an East Asian woman in her early twenties with short hair, wearing a soft green hoodie, is typing with one hand on a plain tablet in a plain case that lies flat on the table between them. Seen from the camera, the flat tablet is at a very shallow angle, strongly foreshortened and slightly out of focus, so nothing on its screen can be made out. She is concentrating, unhurried. On the left, a woman in her forties wearing a deep indigo blue hijab and a casual beige blazer sits back a little with her hands resting on a closed notebook, waiting attentively and looking at the younger woman's face, not at the screen. She does not touch the tablet. Both are at the same eye level, as equals. Soft daylight from large windows. Behind them shelves with books and a few plants, gently out of focus. Camera at their seated eye level, 50 mm lens on a full-frame camera at f/2.8. Warm neutral colours, true-to-life skin texture, no colour grading. Both faces, the hands and the tablet sit in the central 55 percent of the frame width; the lower left corner shows only table surface. No face, hand or tablet in the bottom quarter of the frame. No text, letters, logos or readable screen anywhere in the picture. Landscape format, 3:2.

**Negative prompt**

> text, letters, numbers, book titles, posters with writing, whiteboard writing, flash cards, picture symbols, name badge, lanyard, watermark, logo, brand mark, user interface, app screen, icons, readable or glowing screen, speech bubbles, sound waves, holograms, robots, hospital, clinic, treatment room, medical equipment, white coat, scrubs, stethoscope, clipboard with form, sad or pitying mood, older woman pointing at or touching the tablet, hand guiding a hand, older woman leaning over, teacher standing above student, applause, high five, thumbs up, looking at the camera, posed stock-photo smile, children, extra fingers, deformed hands, two tablets, bent tablet, illustration, cartoon, 3D render, painting, HDR, oversaturated colours, teal and orange grading, lens flare, heavy vignette, flash lighting

**Alt text**

> Two women sit at a table with an iPad lying between them. One is typing while the other waits.

The other four languages are in `translations.js` under `whoTherapistPhotoAlt`.

## 5. Share image: `og-share`

| | |
| --- | --- |
| Placeholder now | `assets/photos/og-share.svg` (not referenced by the page) |
| Final file | `assets/photos/og-share.jpg` |
| Pixel size | 1200 × 630 |
| Aspect ratio | 1.91:1 |
| Format, max size | JPEG, 250 KB |
| Where it appears | Not on the page. Shown by messengers and social networks when someone shares the link (`og:image`, and the large Twitter/X card). |
| Lines to change | The "Share image" comment in the `<head>` of `index.html`, see "How to swap" above |
| Alt text | In the `og:image:alt` tag, English only, like the other share tags |

**Crops**

- Most services show the whole 1200 × 630 frame.
- Some show a centre square in small previews: only x 285 to 915 is visible.
- Safe area: the tablet and both pairs of hands inside x 325 to 875, y 40 to 590.
- The image goes out without a caption, so it shows no faces: nobody can be taken for a named user. Do not add a headline, logo or any text to it; the link preview adds the title itself.

**Prompt**

> Documentary editorial photograph, natural and unposed, a close view across a wooden kitchen table. In the centre of the frame a plain tablet stands in a simple stand, seen from behind and slightly from the side so that its screen is not visible. Behind it, the forearms and hands of an adult with brown skin in an oat-coloured sweater rest on the table, one hand next to the tablet. In the foreground on the opposite side, softly out of focus, the hands of a second adult with lighter skin are wrapped around a deep indigo blue mug. A second mug, a small plant and a folded cloth on the table. No faces in the frame: both people are cropped at the chest. Soft, slightly warm morning light from a window on one side. Camera just above table height, 50 mm lens on a full-frame camera at f/2.8. Warm neutral colours, cream, wood and soft grey, true-to-life skin texture, no colour grading. The tablet and all four hands sit in the central 45 percent of the frame width, with calm table and background to the left and right. No text, letters, logos or readable screen anywhere in the picture. Wide landscape format, 1.91:1.

**Negative prompt**

> text, letters, numbers, headline, caption, watermark, logo, brand mark, user interface, app screen, icons, readable or glowing screen, screen facing the camera, speech bubbles, sound waves, holograms, robots, faces, hospital, clinic, medical equipment, pills, wristband, holding hands, comforting gesture, hand guiding a hand, second person touching the tablet, children's hands, extra fingers, deformed hands, more than four hands, two tablets, bent tablet, illustration, cartoon, 3D render, painting, HDR, oversaturated colours, teal and orange grading, lens flare, heavy vignette, flash lighting

**Alt text**

> The hands of two people at a wooden table, with an iPad on a stand and two cups between them.

## Where photos were left out on purpose

- "How it is meant to work" and "In the development build today" explain the interface. They keep their drawn illustrations, each labelled as not being a screenshot. A photo of a screen there would suggest a working product.
- "Support the project" asks for donations. A photo of a person next to a donation button turns that person into an appeal.
- "Not a medical device", "Privacy", the roadmap and the questions are reference text and read better without pictures.
