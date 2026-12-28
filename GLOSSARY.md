# Konsou

An offline-first anime tracker for your own record. The user's list is theirs; titles, covers and scores come from MyAnimeList.

## Language

**Entry**:
One anime on the user's list, with the user's own status, progress, score and notes.
_Avoid_: Item, show, row

**Shown entry**:
An entry's status, episode count and score as every screen shows them: a press not saved yet over the saved values, and absent while its removal waits on its toast. One for each entry, read by every list; never a word on screen.
_Avoid_: Override, entry source

**Record**:
The user's own data in `konsou.db`: entries, finished watches, alerts, deletions and settings. Only the record is backed up to Drive, and only not-linked entries take their names with them.
_Avoid_: User data, save file

**Details**:
What was fetched from MyAnimeList, or worked out from it, in `details.db`. Never backed up, safe to delete, fetched again when needed.
_Avoid_: Cache, metadata

**Provider**:
The outside service a title's facts come from. MyAnimeList today.
_Avoid_: Source, API

**Fetch**:
Getting a title's facts from the provider into the details.
_Avoid_: Sync, load, download

**Sync**:
Moving the record to and from the user's Drive. Never used for the provider.
_Avoid_: Backup (for the act), upload

**Sync stopped**:
Sync has paused until the user acts: Konsou needs updating to read the Drive copy, Google sign-in has to be done again, or the Google storage is full. Nothing on either side is overwritten while stopped.
_Avoid_: List conflict, sync error

**Duplicate**:
The same title on the list twice, which sync merges into one entry. Two different titles that share one provider page are not duplicates.
_Avoid_: Conflict, double

**Removal mark**:
A row kept after something is removed so sync can tell the other devices: the deletion of an entry, or a finished watch or alert taken back. Marks are part of the record and never undone.
_Avoid_: Tombstone

**Trickle**:
Fetching details in the background, one title at a time, after whatever is on screen.
_Avoid_: Crawl, bulk fetch, prefetch

**Franchise**:
A story plus the extras that belong to it. One Library card.
_Avoid_: Series, collection, group

**Story**:
Titles joined by sequel or prequel links, in any format.
_Avoid_: Main chain, backbone, seasons (for the set)

**Extra**:
A title with no sequel or prequel of its own that belongs to exactly one franchise, such as an OVA, movie, recap or special.
_Avoid_: Side story (MAL's narrower word), bonus

**Current season**:
The title in a franchise the user is on: the earliest one being watched, else the earliest planned, else the earliest on hold, else the latest of the rest. A franchise's Library row and Watching row stand for it.
_Avoid_: Active season, latest season

**Cover**:
A title's picture from the provider, kept on the device so it shows offline.
_Avoid_: Poster, artwork, thumbnail

**Relation**:
One of the provider's connections between two titles, such as sequel, prequel or side story.
_Avoid_: Link (taken by not linked), edge

**Not linked**:
An entry with no working provider page, whether it was never matched or its page is gone.
_Avoid_: Orphan, unmatched, broken link

**Match**:
Konsou pairing a not-linked entry with a provider page by itself. When it is not sure, the user picks from what it found.
_Avoid_: Find on MAL, link manually, re-link

**Search row**:
A title saved from a MAL search answer: its names, scores, facts and synopsis, but not its related titles. It joins a franchise only once those are fetched.
_Avoid_: Stub, partial row

**Suggestion**:
A provider page Konsou offers for a not-linked entry when it is not sure of a match. The user picks one or declines them.
_Avoid_: Candidate, result

**Loading details**:
An entry whose details have not been fetched yet.
_Avoid_: Placeholder, skeleton (for the state)

**Library**:
The screen that lists every entry. Its top row is the title, then the status word as a switcher (All, Watching, Planned, Completed, On hold, Dropped, each with its count), Find, the Sort key, the Filter key and the Display key.
_Avoid_: My List, Collection

**Sort**:
The order the Library's rows are in, by Recent, Name, Episodes, MAL score or Your score, each one way or flipped. The Sort key in the heading sets it in both layouts; the list's header bar sets the same sort. Each status keeps its own, and one that was never sorted follows All.
_Avoid_: Sort menu

**Display**:
The panel the Library's Display key opens: the View, what each title shows in it, and its size (Across for Cards and Wide: Auto, or how many go across, kept at every window size; Row height for the List). Each view keeps its own.
_Avoid_: View options, settings

**View**:
How the Library lays its titles out: Cards, Wide (the cover beside the words) or List.
_Avoid_: Layout, mode, grid (for the choice)

**Properties**:
What a row or card shows besides its cover and name (status, episodes, MAL, your score, type, year), turned on and off as chips under Show in Display.
_Avoid_: Fields, columns (for the choice)

**Chip**:
A small choice that is on or off, as Properties' are.
_Avoid_: Pill, tag (for this), toggle

**Filter panel**:
What the Library's Filter key opens, beside the page: the presets, then the fields in frames (Airing, Season, Year, Type, Genre, Studio, Episodes, Watched, MAL score, Your score and Other), each with its own Clear once it is set, and a foot with how many match and Save preset. Genre and Studio open on a page of their own inside it. A sheet in a narrow window. In list view a column that shows can also be filtered from a funnel on its caption. With the panel shut the filters that are on show as a line under the heading. Not saved between runs.
_Avoid_: Filter bar, filter menu, filter builder, query

**Season tag**:
The light block with "S2" on a franchise's card or row: which season you are on.
_Avoid_: Season cap, season badge

**Version**:
The whole library as it was at one moment, saved each day it is used and before every large change. Restore an earlier version in Settings puts one back.
_Avoid_: Copy, snapshot, save point, earlier day (in words on screen)

**Behind on episodes**:
A Watching or Rewatching title with fewer episodes seen than are out so far. A title that still airs says by how many, as "2 behind", when its total is known.
_Avoid_: Catching up

**Find**:
The Library's box that narrows the list to entries with a typed title. It is not a Filter.
_Avoid_: Filter, search (for this box)

**Skeleton**:
The stand-in drawn where something is still loading. It breathes: it dims and brightens in place. Text loads as bars of three lengths only: long, short and full (a paragraph's lines).
_Avoid_: Placeholder, shimmer (for the component)

**Card**:
One title drawn small: cover, name, facts line, your state, scores, always in that order. Laid out as a card, a wide card, a row or a strip card.
_Avoid_: Tile, item, result

**Count display**:
A card's or row's episodes in one small sunk display, "4 / 12", the slash muted.
_Avoid_: Chip, badge, count wells

**Key count**:
The small pop number on a key: how many of its choices are on.
_Avoid_: Badge

**Quick panel**:
What right click, the three dots, the Menu key or a long press opens on a title: its picture and name, the status keys, the episode, your score, Open details and Remove. The PC has five status keys. A phone has six, with Rewatching, and also says where you are and has an X.
_Avoid_: Context menu, popover, hover card

**Header bar**:
The bar over the Library list that names its columns once and sorts by them.
_Avoid_: Table head, column labels

**Key cap**:
A key drawn like a keyboard key, wherever a shortcut is shown.
_Avoid_: Shortcut hint, badge

**Watching**:
Both a status an entry can have and a screen. The screen shows what is ready to watch, the newest episode first, what is coming up by day, and what is all watched.
_Avoid_: Currently airing

**Ready to watch**:
A Watching entry whose next episode has already aired.
_Avoid_: Up next, queue

**Waiting for next episode**:
A Watching entry whose next episode has not aired yet, shown with a countdown.
_Avoid_: Airing soon

**Discover**:
The screen for finding anime the user does not have yet, in tabs: For you, This season, Top 10 and Search. A phone has no Search tab, its search key does that. Schedule is its own screen.
_Avoid_: Explore, Catalog

**For you**:
The first tab of Discover: one title that leads with the reason it is there, then shelves. A shelf is a row of titles to run through sideways that go by one thing: a title the user likes, the studios they rate high, or what most people watch.
_Avoid_: Advanced search

**Quick search**:
The always-available search at the top of the app (Ctrl K), on a phone a page of its own behind Discover's search key. It looks up a title by name. On the PC it has no filters and leads on to Discover.
_Avoid_: Global search

**Filter**:
A condition the Library's rows must meet, set in the Filter panel or a caption's funnel.
_Avoid_: Facet, refinement

**Scope**:
The set of titles Discover's Search has loaded, such as the most popular or a year. Filters narrow the scope; they never fetch more.
_Avoid_: Result set, feed

**Token**:
A named color, size, radius or font size defined once. Added only when the owner says so.
_Avoid_: Variable, theme value

**Component**:
A reusable piece of interface with fixed spacing, size and type. A new need gets a new component; an existing one is not bent to fit.
_Avoid_: Widget, element

**Nekomimi**:
The mascot, a square cat head. It sits beside the Konsou wordmark with its paws in front of it, and a small one hangs on the Donate key of the Support page.
_Avoid_: Logo cat, cat icon

**Sync cloud**:
The cloud beside the wordmark that says how sync stands: in step, syncing, connection lost, stopped or no account. It says so in words when hovered. A press syncs now, or opens Settings at Sync when there is no account or sync has stopped.
_Avoid_: Status section, status bar, banners

**Loading list**:
What a click on the wordmark opens while details or covers load: each job with its count.
_Avoid_: Wordmark menu, logo menu

**Detail page**:
The full page for one title: its top with the entry controls, the jump bar to its sections (About, Watch order, Trailers, Pictures, Music, What people think, If you liked this, Manga, each shown when it has something; the empty ones are named in one missing panel). For a not-linked entry it shows the page picker instead of the sections.
_Avoid_: Anime page, details view

**Your entry**:
The sheet that Edit entry in the Detail page's ⋯ menu opens, for a title on the list: started date, note and finished watches, then Rewatch, Wrong title and Remove from list.
_Avoid_: My entry, My list, Edit

**Franchise list**:
The Detail page section, headed Watch order, listing every title of the franchise in that order, each with the user's status and progress.
_Avoid_: Watch order tab, related, series order, timeline

**Page picker**:
Where the user picks a provider page for a not-linked entry: the suggestions, "None of these", and a search.
_Avoid_: Link dialog, match screen

**Entry controls**:
The row of keys at the top of the Detail page: the status, the episode count, your score and ⋯. For a title not on the list it is Add to list alone. The status stays in the jump bar as the page scrolls.
_Avoid_: Entry bar, footer, mini player

**Streamer mode**:
A setting, off by default, that hides the covers and descriptions of adult titles everywhere. Their names stay.
_Avoid_: Safe mode, adult filter

**Rewatch**:
Watching a Completed entry again. It sets the status to Rewatching and restarts the episode count, and the earlier completion stays on record.
_Avoid_: Repeat

**Bell**:
The title bar button that lists alerts: new seasons and extras found by the franchise scan, and earlier titles left unmarked.
_Avoid_: Notifications, inbox

**Review**:
The small window from a toast that lists the earlier titles of a franchise to give a status, Completed by default, after a later one is finished.
_Avoid_: Catch-up, backfill

**Reminder**:
The line on a finished title's page for the earlier titles whose review was put off and which are still not on the list. Review opens them again.
_Avoid_: Banner, alert

**Message**:
A line where content would be, such as "Nothing here." or "Can't reach MyAnimeList.", with its action, such as Retry, under it.
_Avoid_: Empty state, notice, note

**Group heading**:
The small muted heading over a group of rows, with a hairline out to the edge and the group's count when it has one.
_Avoid_: Section label, divider

**Well**:
A box sunk into the console: near black, shaded at its top, a faint lit lip under it. The title bar's search and every text field are wells.
_Avoid_: Input box, text box

**Toast**:
A short message at the bottom of the screen with an optional action, such as Undo. It never closes while the pointer is on it or while a review is open.
_Avoid_: Snackbar, notification

**Appearance**:
The part of Settings where the app's colors are chosen: Dark, White or Auto. It is kept on the device and does not sync.
_Avoid_: Display (the Library's own panel), skin

**Palette**:
One full set of the app's colors, Dark or White. The tokens read the one the app is in.
_Avoid_: Color scheme, skin

**Auto**:
The choice that goes from Dark to White and back by itself, at two hours of the day or with the device.
_Avoid_: System theme, night mode

**Support page**:
Where the heart in the title bar and the menu's Support row lead: a message from the developer, the Donate key to Ko-fi, Share with friends and Star. A page on Windows, a panel from the foot on a phone.
_Avoid_: Donate page, tip jar, about

**Once-off donation**:
Money given one time, any amount, on Ko-fi's own page. Konsou never sees it and nothing is unlocked by it.
_Avoid_: Tip, one-off, monthly support

**Sweep button**:
A button that is only its text at rest. Every so often one live-color sweep crosses it to say it can be clicked, and on hover its button shape appears. For Surprise me in Discover, and later Screenshot in Quick search.
_Avoid_: Ghost button, shimmer button

**Own layer**:
A modal panel (the Library's quick panel, the sheet) shown as an entry of the page's Overlay instead of through an OverlayPortal, so its dim can hide the page from a screen reader and keep the panel. Popovers without a dim keep the portal.
_Avoid_: Modal portal, root portal
