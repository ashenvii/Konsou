---
name: Konsou
description: A flat, square, near-black anime tracker where one garnet pop marks the chosen thing and everything else is ink.
colors:
  ground: "#111113"
  surface: "#18181B"
  panel-fill: "#1B1A1E"
  line: "#3A383B"
  ink: "#F6F4F5"
  ink-soft: "#CFC9CC"
  ink-muted: "#9A9296"
  pop: "#E0526A"
  pop-fill: "#C8324F"
  on-pop: "#FFFFFF"
  star: "#F2B33D"
  red: "#FF453A"
  live: "#3DD6A0"
  field-fill: "#1C1B1F"
  grey-fill: "#3A383D"
  key-cap-face: "#2C2B2E"
  key-cap-slab: "#222124"
  well-edge: "#151517"
typography:
  heading:
    fontFamily: "Chakra Petch, IBM Plex Sans JP, sans-serif"
    fontSize: "20px"
    fontWeight: 600
    lineHeight: 1
  label:
    fontFamily: "IBM Plex Sans JP, system-ui, sans-serif"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1
  caption:
    fontFamily: "IBM Plex Sans JP, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1
  figure:
    fontFamily: "Share Tech Mono, ui-monospace, monospace"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1
  count:
    fontFamily: "Share Tech Mono, ui-monospace, monospace"
    fontSize: "12px"
    fontWeight: 400
    lineHeight: 1
rounded:
  square: "0px"
  cover: "3px"
  key: "5px"
  well: "6px"
spacing:
  space-1: "4px"
  space-2: "8px"
  space-3: "12px"
  space-4: "16px"
  space-5: "24px"
components:
  button-primary:
    backgroundColor: "{colors.pop-fill}"
    textColor: "{colors.on-pop}"
    rounded: "{rounded.key}"
    height: "36px"
  button-secondary:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.key}"
    height: "36px"
  field:
    backgroundColor: "{colors.field-fill}"
    textColor: "{colors.ink}"
    rounded: "{rounded.well}"
    height: "36px"
  popover:
    backgroundColor: "{colors.panel-fill}"
    textColor: "{colors.ink-soft}"
    rounded: "{rounded.well}"
  key-cap:
    backgroundColor: "{colors.key-cap-face}"
    textColor: "{colors.ink-soft}"
    rounded: "{rounded.square}"
---

<!-- Generated from lib/design/tokens.dart and the shipped components, 2026-11-13; colours and fonts updated 2026-11-22 for the garnet console, see notes/DECISIONS.md "Garnet console". Tokens in the frontmatter are normative; change them in tokens.dart and notes/design/tokens.md first. -->

# Design System: Konsou

## Overview

One flat dark ground, square edges, and almost no color, so that the few marks that do carry color (garnet pop for the chosen thing, true red for remove) read at once. It is an Operate surface: the user is scanning hundreds of entries and changing a status in two keystrokes, so familiarity and speed outrank expression. Personality lives in details: the Nekomimi, the key caps, the live edge under a hovered control.

**Key Characteristics:**
- One dark ground with two fill steps above it. No gradients inside content. Corners are small: 3, 5 or 6, never a pill.
- Color is rare and carries meaning. Pop chooses, green marks done and live, red removes.
- Chakra Petch for labels, Plex Sans JP for words and Japanese names, Share Tech Mono for every number.
- Hairline separation through tone, not lines. Hover is a live edge, not a box.

## Colors

A neutral near-black ground with warm-white inks and one garnet pop. Black and garnet, picked by the owner on 2026-11-22 from a live rig; pop is lightened a notch from the pasted D83B55 to pass 4.5:1. Nothing glows (owner, 2026-12-22).

### Primary
- **Pop Garnet** (#E0526A): garnet as text, icons and thin lines, such as your score. **Garnet Fill** (#C8324F): garnet as a solid fill, for a button that is on, the main button and badges, with white (**On Pop**, #FFFFFF) on it. The fill is stronger; as small text on the ground it would be too dark to read.

### Secondary
- **Live Green** (#3DD6A0): what is on the air now and what is done. A title on the air carries the airing tag, a pulsing green lamp with "AIRING" on a green wash (#3DD6A0 at 16%); a check that means Completed fills green with a near-black check (#09090B); Stats' Completed slice is green. Filter checks and every other choice stay pop. Added 2026-12-11; the value is to be matched to the console icon's live colour.

### Tertiary
- **Star Gold** (#F2B33D): the star beside MyAnimeList's score, so it reads as the ordinary rating star and apart from the user's own garnet one. Nothing else uses it.
- **Remove Red** (#FF453A): remove, exclude, sync lost. Never the only cue. A true red, the same one other apps use, whatever the app color. The orange-red tried on 2026-11-22 read as orange and was dropped.

### The cover's own colour (Detail page only)
- The Detail top is lit by the title's cover: the cover blurred 60 at 0.5 brightness, and one of MyAnimeList's pictures over it as a band 270 tall, blurred 40 at 0.85, fading out down its height. Both are saturated by 1.4 so the cover's colours come through.
- **Cover tone:** the cover's most common hue, drawn at OKLCH lightness 0.62 and chroma at most 0.09, as a glow behind the cover (0.16 at its middle) and a wash at the top of the facts band (0.06, gone by half its height). Nowhere else: never on keys, text, tags or rules. A grey cover gets none; a tone near garnet's hue is drawn at half. It is light from the art, not a second accent.

### Neutral
- **Night Ground** (#111113): every page.
- **Panel Slate** (#18181B): the rail, the title bar, settings frames, skeletons.
- **Panel Fill** (#1B1A1E) with a **Panel Edge** (#2A282D): menus and popovers, lifted a step above the bar. **Field Fill** (#1C1B1F), **Field Hover** (#242328): every text field and the top search.
- **Divider Slate** (#3A383B): the hairline inside menus. Decoration only.
- **Ink** (#F6F4F5), **Soft Ink** (#CFC9CC), **Muted Ink** (#9A9296): main, secondary and meta text. Soft and Muted are Ink stepped toward the ground.
- **Grey Fill** (#3A383D): the status chip and Planned in Stats. **Cap Face** (#2C2B2E) and **Cap Slab** (#222124): the two steps of a key cap. **Well Edge** (#151517): the top cut of a sunk well.

### Named Rules
**The Rare Color Rule.** Pop and red together cover a small part of any screen. If a screen needs a second place to look, it is wrong.
**The No Color Alone Rule.** Every state has a shape, word or position as well as its color. The Completed check is a check mark as well as green.
**The Muted Ink Rule.** Muted Ink (#9A9296) is 6.6:1 on the ground, 6.1:1 on Panel Slate and 5.7:1 on Panel Fill, so it passes 4.5:1 on every fill. Check any new fill before putting meta text on it.

## Typography

**Labels:** Chakra Petch 600 (headings, titles, tabs, buttons), 2% tracking, falling back to Plex Sans JP for kana and kanji. **Running text and Japanese names:** IBM Plex Sans JP, regular and bold. **Every number and key cap:** Share Tech Mono, one weight, the LED digits. Three families, one job each (owner, 2026-11-22).

**Character:** a console. Chakra Petch's squared letters label the controls; Share Tech Mono reads like an LED display; Plex Sans JP keeps long text and Japanese names calm and matched.

### Hierarchy
- **Heading** (Chakra Petch 600, 20px, 1.0): page and section heads.
- **Label** (Plex Sans JP 400 or Chakra Petch 600, 16px, 1.0): buttons, tabs, menu rows, titles.
- **Caption** (400, 12px, 1.0): meta lines under a title.
- **Figure** and **Count** (Mono 400, 12px or 16px): progress, counts, key caps.

### Named Rules
**The Five Sizes Rule.** 12, 16, 20, 24 and 32 are the only sizes. Weights: Plex Sans JP regular and bold, Chakra Petch 600, Share Tech Mono regular.
**The Wrapping Text Rule.** Text that can wrap onto a second line (toast messages, long titles, notes) uses a line height of 1.4 (`lineHeightWrapped`, `AppText.paragraph`). Single-line labels stay at 1.0 inside their fixed control. No extra word or letter spacing anywhere; the text stays compact.

## Layout

A 4-point rhythm (4, 8, 12, 16, 24). The top bar is 44, with 36 keys; the Windows rail 48 with 36 square flat keys. Controls are 36 tall; on touch every pressable is hit over at least 48 by 48 while keeping its drawn size. The Library grid is auto-fill with a 168 minimum card on Auto (150 in a window under 400), or Card size's count across at any width; list rows are 72 (56 short, 96 tall) with an 8 gap under each. The Library header's grid and list switch and the top search sit on the window's centre line, not the page's. The Detail body is two columns on a wide window: the title's facts in a 260 column at the left that stays in view as the page scrolls, and the sections beside it, each under its name and a hairline, 28 apart; on a phone width the facts come first in the one column. Responsive changes are structural (rail on desktop, bottom bar on phones), never fluid type.

**Android target (parked until the desktop app is complete, owner 2026-11-13; desktop components and icons are built to be reused on it):** a bottom navigation bar with labels on compact width, a rail on expanded width, edge-to-edge with window insets, system Back always honored, snackbars for transient feedback. Desktop is never weakened by this.

## Elevation & Depth

Flat by default. Depth comes from tone steps (ground, surface, panel), not shadow. The only shadow is under popovers and the toast (blur 24, drop 8, 55% black). Text fields and the top search are filled boxes a step lighter than the page, lighter under the pointer, ringed in garnet while typing; a search field has a clear key once it holds text. Buttons have a faint face, see Buttons. Menus and Find open on a click, never on a hover.

### Named Rules
**The Flat At Rest Rule.** Only buttons and fields have a face at rest. Rows, menu entries, the rail and the window keys show nothing until hover, focus or selection.

## Shapes

Corners are 3 on covers and count wells, 5 on buttons, 6 on fields, wells and panels; key caps, bars and the page are square. No pills. Circles are only lamps, the stats ring and the mascot's own geometry. Icons are drawn on a 16-unit grid with only 90 and 45 degree lines; the Nekomimi is the one exception and keeps its own painting. Stars have sharp points.

## Components

### Buttons
- **One button** (`FlatKey`), 36 tall, corners 5: Ink at 10% with a 9% edge, 16% under the pointer, 21% pressed and shrunk to 0.95. It is see-through, so it works on any ground; over a picture it stands on the panel fill. No slab, no cut corners, no glow.
- **On, and the main button:** solid Garnet Fill, white text or icon. A button that comes on lands like a stamp: 1.28 of its size and turned 3 degrees, down to 0.93, home in 300 ms. The main button does not stamp. At most one main button in view.
- **The Nekomimi** looks over the status a title has in the quick panel and ducks when another is chosen. It keeps its green and dark lines whatever the accent or theme. It shows nowhere else on buttons.
- **Hover / Focus:** hover is the live edge (faint pop wash and a 2px pop line underneath) and brighter text; focus is a 2px Ink ring on every pressable.

### Menus and popovers
- **Style:** Panel Fill with its edge, rows inset 4 and washed like the flat keys, status names left, counts or shortcut keys right, a divider between groups, an optional footnote. One `AppMenu` serves every dropdown, including the sort and the status switcher.
- **Arrow:** a popover of controls (the Filter panel, a caption's funnel, Display, a date, Your score) opens flush with its key's left edge and points at the key with an arrow 12 wide and 6 tall in Panel Fill, edged like the panel, 4 clear of the key. A menu of choices (Sort, status, a row's menu, a preset's right click) opens flush under its key with no arrow. Both grow out of the key.
- **Quick panel:** 290 wide on Panel Fill with the soft shadow, opened by right click, the three dots or the Menu key, never by hover. The title's details on top, a hairline, the statuses as keys (the current one primary), progress with a +1 key while watching, a hairline, Open details and Remove from list (one click, with Undo).

- **Lit title:** after Undo or Redo the Library scrolls to the title it changed. A list row gets the faint pop wash with a 2px Pop edge at its left, a card the wash and a 2px Pop ring on its cover. It holds 1.2 s, then fades over 1 s; with reduced motion it goes out at once.
- **Grid card:** the cover, one 28 row under it, then the name at 16 on two held lines. Type is a key cap at the cover's top left; status over your score (pop LED, 12) in one stack at its top right, each cap 28 wide. The row holds the year and MAL's score at the left, a franchise's season cap ("s2", ringed in the checkbox edge) and the count at the right; the count is 12, fills in pop at 0.18 by episodes watched on a key-cap-slab base, and spans the row when the facts are off. A crowded row drops the year, then MAL's score, never the count.
- **Display panel:** 290 wide on Panel Fill, opened by the Display half of the Library's split view key or Shift V, never by hover. Groups under small muted headings; choices are the one button, garnet when on, and so are the three of Row height. Card size is an Auto key beside a slider of cards across, fewer at the left: a 4 tall Line track, Pop up to the thumb, a 16 square Ink thumb edged in Pop; while Auto is on the fill and thumb go Ink Muted, the thumb edged in Line, and it takes nothing; it stays on its count whatever the window. A set count holds at every window size. How many cards go across sits right of the heading.
- **Filter panel:** 290 wide, opened under the Filter key with an arrow (or Shift F), as tall as the room under it, scrolling past that. It stays open while filters are set; a click outside, Escape or the key closes it. Presets on top under a group heading: the name in Soft Ink (Ink and bold with a pop check while on), a pencil and an X in muted ink; a right click or a long press gives Rename, then Delete in red. Rename and Save preset share one name field with a quiet Cancel and a secondary key; Delete asks in place. Then the Filters heading and a row per field: the name, what is set at the right (Ink Muted Any, else Pop) and a chevron, down while the field's controls are open under it, set in 12; one field open at a time. Each field is check-marked menu rows with counts, From and To wells over a two-handled slider, or for Your score two steppers and Unrated only. The foot: how many match of how many, then Clear all (quiet) and Save preset (Pop), both text actions, Ink Muted while they cannot be used. On a phone it is a sheet from the foot with Clear all, Filter and Done along its head; a field's row slides its controls in with Back. With the panel shut, the filters that are on are pop chips with an X on one line under the heading.

### Inputs / Fields
- **Style:** Panel Slate, 36 tall, Soft Ink icon, an Esc hint. The top search is a sunk well: Well Fill, rounded 5, shaded at the top, a faint lit lip below, centred, with key caps.

### Settings
- **Layout:** one page. On a wide window a list of its parts, 200 wide with 44 tall items, stays in view at the left; it goes to a part and follows the scroll, the one in view on Field Fill with its icon in Pop. The content beside it is at most 680 wide. A phone has the page alone, without Shortcuts.
- **Group:** rows 60 tall in one Surface box, corners 6, a hairline between them, and what they do in a caption under the box. What a row opens sits under it on Field Fill.
- **Switch:** 46 by 26. Off is a Well Fill track with a ring and an Ink Muted knob; on, the track is live green and the knob stands at the other end. The whole row takes the tap.
- **Confirm sheet:** only before something that changes the whole library. It stands centred over the dimmed page: the question, what will happen, Cancel, and the action in its own words.

### Key caps
- **Style:** a Cap Face over a 4px Cap Slab, mono 12, joined by a muted plus. They size to whatever keys the user sets.

### Navigation
- **Style:** the Windows rail is the faceplate: a flat strip (Rail Fill) with a dark cut and a faint lit lip on its edge. It holds icons only; the page showing is a button that is on. Garnet count badge on Watching. The title bar above has the same fill. Each icon shows its name in a hover tip beside it (a Raised Slate panel, Ink text, no click taken). Android gets labels on the bottom bar.

### Toast
- **Style:** bottom, max 480 wide, an optional 2px timer bar, actions and a star rating. Pauses on hover.

### Wordmark while loading
- **Style:** while details or covers load in the background, the Konsou wordmark takes turns with the count (4 s each), turning over as a split flap in 360 ms with a small bounce and a shade on the turning half; the count's digits are garnet and each flaps on its own as it ticks (240 ms). Waiting on MAL turns the count Ink with a pause mark. When all is in it reads "All loaded" for 2 s, then rests on Konsou. A click while it loads lists each job with a lamp. Reduce motion swaps the faces in place.

## Do's and Don'ts

### Do:
- **Do** take every color, size and space from `tokens.dart`. `check` fails otherwise.
- **Do** give every state a shape or word as well as a color.
- **Do** keep text at 4.5:1 or better on its own fill, and test at font scale 1.3.
- **Do** build a look once and reuse it; extract before copying.
- **Do** respect reduce motion: change the state, skip the animation.

### Don't:
- **Don't** use a corner that is not a token, or add a border, box or shadow at rest.
- **Don't** let an icon pass redraw the Nekomimi.
- **Don't** add a modal where an inline or popover answer exists.
- **Don't** add a token or color without the owner's approval.
