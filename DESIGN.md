---
name: Konsou
description: A flat, square anime tracker, near black or white, where one garnet pop marks the chosen thing and everything else is ink.
colors:
  ground: "#111113"
  surface: "#18181B"
  panel-fill: "#1B1A1E"
  line: "#3A383B"
  ink: "#F6F4F5"
  ink-soft: "#CFC9CC"
  ink-muted: "#A59DA1"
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

One flat dark ground, square edges, and almost no color, so that the few marks that do carry color (garnet pop for the chosen thing, true red for remove) read at once. It is an Operate surface: the user is scanning hundreds of entries and changing a status in two keystrokes, so familiarity and speed outrank expression. Personality lives in details: the picture behind the title bar and the rail that turns with the seasons, the Nekomimi, the key caps, the live edge under a hovered control.

**Key Characteristics:**
- One ground, dark or light grey, with two fill steps above it. No gradients inside content. Corners are small: 3, 5 or 6, never a pill.
- Color is rare and carries meaning. Pop chooses, green marks done and live, red removes.
- Chakra Petch for labels, Plex Sans JP for words and Japanese names, Share Tech Mono for every number.
- Hairline separation through tone, not lines. Hover is a live edge, not a box.

## Colors

A neutral near-black ground with warm-white inks and one garnet pop. Black and garnet, picked by the owner on 2026-11-22 from a live rig; pop is lightened a notch from the pasted D83B55 to pass 4.5:1. Nothing glows (owner, 2026-12-22).

The values here and at the top are Dark's, which Konsou starts in. White has its own for each role, under "White".

### Primary
- **Pop Garnet** (#E0526A): garnet as text, icons and thin lines, such as your score. **Garnet Fill** (#C8324F): garnet as a solid fill, for a button that is on, the main button and badges, with white (**On Pop**, #FFFFFF) on it. The fill is stronger; as small text on the ground it would be too dark to read.

### Secondary
- **Live Green** (#3DD6A0): what is on the air now and what is done. A title on the air carries the airing tag, a pulsing green lamp with "AIRING" on a green wash (#3DD6A0 at 16%); a check that means Completed fills green with a near-black check (#09090B); Stats' Completed slice is green. Filter checks and every other choice stay pop. Added 2026-12-11; the value is to be matched to the console icon's live colour.

### Tertiary
- **Star Gold** (#F2B33D): the star beside MyAnimeList's score, so it reads as the ordinary rating star and apart from the user's own garnet one. It also marks a lost sync, in the cloud and in Settings, and the middle of the Support heart's flower.
- **Remove Red** (#FF453A): remove, exclude, sync lost. Never the only cue. A true red, the same one other apps use, whatever the app color. The orange-red tried on 2026-11-22 read as orange and was dropped.

### The cover's own colour (Detail page only)
- The top of the page stays Konsou's own ground. A trailer's picture stands at the right edge and falls into the ground at its left and its foot, fainter where the names lie. The title's cover stands whole in front of it at the left, smaller than its file, so it is never blurred. On a phone the picture runs across the top and the cover hangs out of its foot, centred, with the names under it. With no trailer picture there is only the cover's light; a cover that is a wide picture stands in the trailer's place. The page scrolls over the picture, which stays behind it faint and a little soft: at its own size on a PC, across the page and taller on a phone.
- **Art light:** beside the picture its own strong colours, height by height, fall off into the ground: never lighter than 0.35 nor stronger than 0.075 (OKLab), so white text reads on every cover. Nowhere else: never on keys, text, tags or rules. It is light from the art, not a second accent.

### Neutral
- **Night Ground** (#111113): every page.
- **Panel Slate** (#18181B): the rail, the title bar under its picture, settings frames, skeletons.
- **Panel Fill** (#1B1A1E) with a **Panel Edge** (#2A282D): menus and popovers, lifted a step above the bar. **Field Fill** (#1C1B1F), **Field Hover** (#242328): every text field and the top search.
- **Divider Slate** (#3A383B): the hairline on the page. Lines inside panels, menus and frames are Panel Edge. Decoration only.
- **Ink** (#F6F4F5), **Soft Ink** (#CFC9CC), **Muted Ink** (#A59DA1): main, secondary and meta text. Soft and Muted are Ink stepped toward the ground.
- **Grey Fill** (#3A383D): the status chip and Planned in Stats. **Cap Face** (#2C2B2E) and **Cap Slab** (#222124): the two steps of a key cap.

### White
The second palette (owner's pick D, 2026-12-27): a white bar and rail (#FFFFFF) round a light grey page (#F4F2F3), with cards, frames and panels white on it. Nearly black ink (#1B191C), a darker garnet for words (#B02A46), a darker green (#0A7151), gold (#A87000) and red (#C4261D), so each still reads at 4.5 to 1. The garnet fill with white on it is the same in both.
- The scenery behind the bar is drawn in light tones. The Nekomimi keeps his own green and lines.
- The art light is never darker than 0.90, so dark words read on every cover.
- The dim over a page stays dark, and Support is the same night in both.
- A row lifted over the dim gets the page's grey under it, since a row has no fill of its own.
- Settings, Appearance has Dark, White and Auto. Auto goes by two hours or by the device. A change shows at once, with the page, its scroll and typed words as they were.
- A color of the palette is read as it is drawn, never kept (`check` fails one that is).

### Named Rules
**The Rare Color Rule.** Pop and red together cover a small part of any screen. If a screen needs a second place to look, it is wrong.
**The No Color Alone Rule.** Every state has a shape, word or position as well as its color. The Completed check is a check mark as well as green.
**The Muted Ink Rule.** Muted Ink (#A59DA1) is 7.1:1 on the ground, 6.7:1 on Panel Slate and 6.5:1 on Panel Fill, so it passes 4.5:1 on every fill. Check any new fill before putting meta text on it.

## Typography

**Labels:** Chakra Petch 600 (headings, titles, tabs, buttons), 2% tracking, falling back to Plex Sans JP for kana and kanji. **Running text and Japanese names:** IBM Plex Sans JP, regular and bold. **Every number and key cap:** Share Tech Mono, one weight, the LED digits. Three families, one job each (owner, 2026-11-22).

**Character:** a console. Chakra Petch's squared letters label the controls; Share Tech Mono reads like an LED display; Plex Sans JP keeps long text and Japanese names calm and matched.

### Hierarchy
- **Heading** (Chakra Petch 600, 20px, 1.0): page and section heads.
- **Label** (Plex Sans JP 400 or Chakra Petch 600, 16px, 1.0): buttons, tabs, menu rows, titles.
- **Caption** (400, 12px, 1.0): meta lines under a title.
- **Figure** and **Count** (Mono 400, 12px or 16px): progress, counts, key caps.

### Named Rules
**The Five Sizes Rule.** 12, 16, 20, 24 and 32 are the only sizes, and 40 for one thing: a title's name at the top of its own page. The Support page has sizes of its own. Weights: Plex Sans JP regular and bold, Chakra Petch 600, Share Tech Mono regular.
**The Wrapping Text Rule.** Text that can wrap onto a second line (toast messages, long titles, notes) uses a line height of 1.4 (`lineHeightWrapped`, `AppText.paragraph`). Single-line labels stay at 1.0 inside their fixed control. No extra word or letter spacing anywhere; the text stays compact.

## Layout

A 4-point rhythm (4, 8, 12, 16, 24). The top bar is 44, with 36 keys; the Windows rail 48 with 36 square flat keys. Controls are 36 tall; on touch every pressable is hit over at least 48 by 48 while keeping its drawn size. The Library grid is auto-fill with a 168 minimum card on Auto (150 in a window under 400), or Display's Across count at any width (a wide card is never narrower than twice its cover; on a phone no card is narrower than 72, and one under 96 is its cover and bar alone); list rows are 72 (56 short, 96 tall) with an 8 gap under each. The top search sits on the window's centre line, not the page's. The Detail body is two columns on a wide window: the sections, each under its name with 48 between them and no line, and the title's facts in a 300 column at the right that stays in view as the page scrolls; on a phone width there is one column, with the facts after what the title is about. Responsive changes are structural (rail on desktop, bottom bar on phones), never fluid type.

**Discover:** a row of tabs, the chosen one on the pressed key's wash. For you leads with one title on a plate over a faint, blurred copy of its own cover (`leadPictureAlpha`, words still 4.5 to 1 on a white cover), then shelves. Cards are the cover, two lines of name and one of facts, with the plus in the cover's top right corner: three across a phone, as many as fit elsewhere. Top 10 is rows with a large number, the first one garnet, in two columns in a wide window.

**Watching:** Ready to watch leads with one title on the same plate as For you, with one garnet key for its next episode; the rest are rows of cover, name, count, bar and a plus with the episode's number. Coming up stands beside it (3 to 2) or under it, by day, the time left in green mono.

**Phone frame:** upright, a 56 heading (menu key, Nekomimi, Konsou, sync cloud, the old house behind it) and a 68 bar with labelled icons (Library, Watching, Discover), the page showing garnet; on its side the bar is an 80 rail and the page's own 52 row carries the heading. On Discover a white 60 search key with the Nekomimi over it floats at the foot, left or right by a setting. It goes under the page's edge as the page is scrolled down, comes back on the way up, and the page ends with room for it. The menu key opens a side menu for what is opened now and then: a panel under the heading, or beside the rail, over the dimmed page, in groups with quiet names. The system bars stay free and take the frame's color, and Back closes what is open first. A setting for the other device is greyed with "Mobile only" or "Desktop only". Desktop is never weakened by this.

## Elevation & Depth

Flat by default. Depth comes from tone steps (ground, surface, panel), not shadow. The only shadow is under popovers and the toast (blur 24, drop 8, 55% black). Text fields and the top search are filled boxes a step lighter than the page, lighter under the pointer, ringed in garnet while typing; a search field has a clear key once it holds text. Buttons have a faint face, see Buttons. Menus and Find open on a click, never on a hover.

### Named Rules
**The Flat At Rest Rule.** Only buttons and fields have a face at rest. Rows, menu entries, the rail and the window keys show nothing until hover, focus or selection.

## Shapes

Corners are 3 on covers and count wells, 5 on buttons, 6 on fields, wells and panels; key caps, bars and the page are square. No pills. Circles are only lamps, the stats ring and the mascot's own geometry. Icons are drawn on a 16-unit grid with only 90 and 45 degree lines; two are exceptions: the Nekomimi keeps its own painting, and the sync cloud is drawn round. Stars have sharp points.

## Components

### Buttons
- **One button** (`FlatKey`), 36 tall, 40 under a finger, corners 5: Ink at 10% with a 9% edge, 16% under the pointer, 21% pressed and shrunk to 0.95 (under a finger only a key without words shrinks: letters wobble as they change size). It is see-through, so it works on any ground; over a picture it stands on the panel fill. No slab, no cut corners, no glow.
- **On, and the main button:** solid Garnet Fill, white text or icon. A button that comes on lands like a stamp: 1.28 of its size and turned 3 degrees, down to 0.93, home in 300 ms. The main button does not stamp. At most one main button in view.
- **The Nekomimi** looks over the status a title has in the quick panel and ducks when another is chosen. It keeps its green and dark lines whatever the accent or theme. On buttons it is otherwise only on the phone's search key and hanging on the Donate key. In the logo it sits whole on the name's middle line, its paws in front of it; on the PC on the pole's beam.
- **The logo answers:** the Nekomimi opens its eyes for a mouse that comes near and follows it, a press gets one of six short acts in random order and a tip with its name, and about once a minute it does something small by itself. On a phone a tap on Konsou counts too. With reduced motion it keeps still and only the name shows.
- **Hover / Focus:** a button in a bar has no face until the pointer is on it, like minimize and close. In every list one grey mark glides from row to row under the pointer. It runs from edge to edge in a list or a frame, stands 4 in from the edge of a floating panel, and goes 12 past the words of rows that start at the page's own edge. It never cuts what is in the row or touches a line, and it stays on the whole row while the pointer is on a checkbox or a key in it. A key that shows only under the pointer is the usual button with its face, and More is ⋯ everywhere. Garnet only means on, so a red or garnet word turns to Ink under the pointer. Focus is a 2px Ink ring on every pressable, with the corners of the key it is on.

### Menus and popovers
- **Style:** Panel Fill with its edge, rows inset 4 and washed like the flat keys, status names left, counts or shortcut keys right, a divider between groups that starts and ends with the text, 4 clear of the rows, an optional footnote. One `AppMenu` serves every dropdown, including the sort and the status switcher.
- **One panel look:** every menu and panel opens flush with its key's left edge, grows out of the key, and has no arrow. Under a finger it fades in as it moves 8 away from the key, and a row or card is washed, never shrunk or grown. Nothing in it moves or changes size while it is used: Clear and Reset have a fixed place at the head and are dim until there is something to clear, and a question or a name to type lies over the foot.
- **Quick panel:** the title page made small, 400 wide on Panel Fill with the soft shadow, opened by right click, the ⋯ key or the Menu key, never by hover. On top, 190 tall, the title's cover at the right lighting what is beside it, with the name and one line of facts at the foot. Then the five statuses as keys with their words (the lit one is the only place that says it), the episode control, your score, a hairline, Open details, a hairline, and Remove from list (one click, with Undo).

- **Lit title:** after Undo or Redo the Library scrolls to the title it changed. A list row gets the faint pop wash with a 2px Pop edge at its left, a card the wash and a 2px Pop ring around the whole plate. It holds 1.2 s, then fades over 1 s; with reduced motion it goes out at once.
- **Card:** one plate on Surface: the cover with nothing on it, then parts that each keep one place whatever the status: the episode bar (6 tall; garnet while watching, green and full when completed, grey otherwise, empty when not started), the name at 16 on two held lines, type and year with MAL's score at the right, "Episodes" with "4 / 12" at the right and a franchise's season tag before it, and last the checkbox with the status beside it and your score (pop star and number) at the right. A detail turned off takes its line with it; with the status off the checkbox says "Mark completed". Under the pointer the plate goes a step lighter and a plus for one more episode takes your score's place, only on what you watch. It does not lift and has no ring.
- **Wide card:** the whole cover at the left, one height whatever shows. The name (20 from 456 across, 16 below), type and year, then the checkbox with the status and the bar at the foot. At the right a column of three numbers under their names: MAL, Your score, Episodes. Under 360 across it has the card's lines instead.
- **Rows of cards:** 12 between two cards, 24 between two rows, so each row reads as one line.
- **Star:** gold is MAL's score, garnet is yours. Resting on one says which.
- **Season tag:** a light block (Soft Ink) with dark bold letters, "S2", corners 3. The one light thing on a card. It is not a key and not a button.
- **Checkbox:** beside the status in every view. It completes the title; on a completed one it is green.
- **Display panel:** 290 wide on Panel Fill, opened by the Display key or Shift V, never by hover. Head: Display, and Reset. View picks Cards, Wide or List (V goes to the next). Show holds the chips for what a title shows in that view. Across is an Auto key beside a slider of titles across, fewer at the left; the list has Row height there. Each view keeps its own. While Auto is on the slider is grey and stays on its count whatever the window; a set count holds at every window size.
- **Sliders:** the switch's track with a square handle on it. While a handle is held the Nekomimi looks over it, one at a time on a slider with two.
- **Filters:** a panel 360 wide beside the page, opened with the Filter key or Shift F. The page takes the width that is left and the filters stay while titles are opened. Head: Filters, and Clear all. Then framed parts as in Settings: Presets, When, Kind, Length, Score, More. A small choice is chips with a count; one that no title would show for is muted and off. A range is a number, a slider and a number on one line. Genre and Studio are a row with what is set at its right; it slides a page of its own over the panel, with a back key, Clear, a search and one full-height list. There is one scroll at a time, never one inside another. A field's Clear shows once it is set, in a place kept for it. The foot: how many match, and Save preset. In a window under 800 it is a sheet from the foot with Done in its head. With the panel shut, the filters that are on are pop chips with an X on one line under the heading; pressing a chip's name opens the filters there.

### Inputs / Fields
- **Style:** one look for every field and search: Field Fill, 36 tall, corners 6, Soft Ink icon and hint, a garnet caret, lighter under the pointer and a garnet ring while typed in. The top search is the same box, centred in the bar; open it grows into the head of its results panel, with an Esc cap and no ring. On a phone the Library's Find takes the whole heading row while it is open.

### Settings
- **Layout:** one page, each part in a frame of its own, 24 between them. On a wide window the search and a list of the parts, 200 wide with 44 tall items, stay in view at the left; the list goes to a part and follows the scroll, the one in view solid garnet with white. The frames beside it are at most 680 wide. A narrow window has the search over the frames and no list. A phone has the search over the parts as rows at least 60 tall (icon, name, a chevron, and how Sync stands), and each part opens as a page of its own with its name in the heading.
- **Frame:** a Surface box, corners 6, a faint edge at rest, the part's icon and name on top, then rows at least 60 tall with a line over each. A row is a bold name, what it does under it in a small Ink Muted line, and its button at the right; on a phone a wide button goes under the words. What a row opens sits under it on Field Fill.
- **Search:** while something is typed only the rows it finds are left, with the words marked in a garnet wash. It also knows the usual words, such as import or language.
- **Switch:** 46 by 26. Off is a Well Fill track with a ring and an Ink Muted knob; on, the track is live green and the knob stands at the other end. The whole row takes the tap.
- **Confirm sheet:** only before something that changes the whole library. It stands centred over the dimmed page: the question, what will happen, Cancel, and the action in its own words. One that deletes has its action in red, not garnet, and may ask one thing more with a checkbox.

### Key caps
- **Style:** a Cap Face over a 4px Cap Slab, mono 12, joined by a muted plus. They size to whatever keys the user sets.

### Navigation
- **Style:** the Windows rail is a flat strip (Rail Fill). It holds icons only; the page showing is a button that is on. The title bar above shares one picture with it. Each icon shows its name in a hover tip beside it (a Raised Slate panel, Ink text, no click taken). Android gets labels on the bottom bar.
- **The picture:** a quiet scene behind the title bar and the rail. The Nekomimi sits on the beam of a pole with a street lamp under Watching; one wire runs past the search to a second pole and an old house; a short cherry branch with four blossoms hangs beside the wordmark. The ground is plain Rail Fill and everything on it is grey, except what the branch carries and one warm light shared by the lamp and the house's window. Its colours are mixed half and half with Rail Fill, the light 60 to 40, so every key and word stands out before it. It turns with the anime seasons: blossoms, green leaves, red maple, then snow on a bare branch, and the greys lean the same way. The drawing stands still; only a few petals, fireflies, leaves or flakes drift through the bar, and they stop when the window is not in front. The lights go dark while sync has lost its connection. It is decoration: nothing is said by it alone.
- **Sync cloud:** right beside the wordmark, the state of the Google Drive sync. A plain green cloud is in step; two arrows turn in it while it syncs; an exclamation mark is a lost connection in gold, or a sync that has stopped in red; a grey cloud struck through has no account. Lost breathes three times and then stands still. The tip says the state in one sentence, a press syncs now, or opens Settings at Sync when that is where the trouble is, and it never moves or changes size.
- **Support:** the heart opens into a flower of five hearts under the pointer or the focus, on a spring, and closes the same way. With reduced motion it changes at once. A press opens the Support page; on a phone the menu's Support row does.

### Support page
- **Layout:** on Windows a page in the shell, with the message and the keys down the left of the picture. On a phone a panel from the foot over the dimmed page, with the keys staying at its foot. The close key, Back, Escape, a tap on the dim or a pull down closes it.
- **Picture:** the old house from the title bar, large and at night: stars, moon, hills, a cherry branch with falling petals, and its lights coming on. Its night colors are used nowhere else.
- **Keys:** the main one says "Donate on" with Ko-fi's own logo, unchanged, over a soft garnet shadow. Its address is written under it. Share with friends and Star are plain keys beside each other.
- **Nekomimi:** a small one hangs on the Donate key and does something when the page opens and now and then after that. Left alone for a minute he plays one long scene that ends with only the key and its address; any touch brings the page back. The acts come in random order from three sets, never the same one twice in a row. When the page is left he waves from the foot of the screen.
- **Reduced motion:** he smiles, and everything is still. A screen reader hears the words and the keys, not him.

### Toast
- **Style:** at the foot, 480 wide whatever it says, so every message sits in one place. What happened in bold; under it, small and muted, the title it is about or what follows from it. A failure is red and says so in words. Undo and Redo are grey keys; garnet is for the one thing still to do (Review, Open Settings). Earlier titles are a line of their own under a divider. The time left is a 2px grey line on the bottom edge. It holds under the pointer, while the keyboard is in it and while the review is open.

### Wordmark while loading
- **Style:** while details or covers load in the background, the Konsou wordmark takes turns with the percent that is in (4 s each), turning over as a split flap in 360 ms with a small bounce and a shade on the turning half; its digits are garnet and each flaps on its own as it ticks (240 ms). Waiting on MAL turns it Ink with a pause mark. When all is in it reads "Loaded" for 2 s, then rests on Konsou. Nothing it says is wider than Konsou, so the cloud stays put. A click while it loads lists each job with a lamp and its full count. Reduce motion swaps the faces in place.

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
