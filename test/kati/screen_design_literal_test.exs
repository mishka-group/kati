Code.require_file("../support/show_boards.exs", __DIR__)
Code.require_file("../support/drawn_boards.exs", __DIR__)
Code.require_file("../support/screen_sweep.exs", __DIR__)
Code.require_file("../support/design_literals.exs", __DIR__)
Code.require_file("../support/heavy_day.exs", __DIR__)

defmodule Kati.ScreenDesignLiteralTest do
  @moduledoc """
  Every word and every icon each drawing contains, found in the screen's
  rendered tree.

  ## The blind spot this closes

  A screen used to be verified by photographing a device frame and comparing it
  with `test/design/screens/NN.html`. A captured frame shows **only what fits on
  the screen**, so the bottom of a long screen was never compared with
  anything. Ten screens are long enough for that to matter — 25, 36, 37, 38, 39,
  40, 47, 48, 49, 50 — and the failure mode is quiet: a section the drawing
  shows is simply not built, every frame looks right, and nothing says so.

  This asks the question a screenshot cannot: is each literal the drawing draws
  **anywhere in the tree**, visible or not. Scroll position is irrelevant to a
  tree, so the last card of screen 48 is checked exactly as closely as the first.
  The capture tooling has since been deleted — `docs/DESIGN-ASSETS.md` carries
  that argument — which does not change what this file checks, only how much of
  the comparison rests on it.

  ## Why the tree and not the source file

  The cheap version of this check greps the screen's SOURCE for the drawing's
  literals — a Python script under `bin/` did exactly that until this file
  replaced it, and `docs/DESIGN-ASSETS.md` records the swap. Grepping the source
  is a weaker question in two directions:

    * it fails on a refactor that is not a defect — moving a card into
      `Kati.UI` or a Mishka component takes the string out of the file the
      grep was pointed at, and

    * it passes on a defect — a `defp` that builds the copy and is never called
      from `render/1` still contains the string. So does a comment quoting it.
      The tree contains only what was actually mounted.

  ## Six screens have two drawings, and this file owns one of them

  A screen used to reach its drawing's state just by being mounted: every
  screen that could come up empty answered an empty store with its Sample
  module, so a bare mount drew the board whatever the database held.

  #91 ended that for the four roots. On a fresh install `Kati.Screens.Library`
  now draws screen 27's *No titles yet* card, `Kati.Screens.Home` draws screen
  139 whole, and `Kati.Screens.Stats` and `Kati.Screens.Calendar` each draw a
  card built from the boards that word their emptiness — because nine invented
  films on a phone that has tracked nothing is the app lying about the one thing
  it exists to hold. Each screen's moduledoc carries that argument.

  Screens 28 and 55 joined them on the round after. They are screen 01 in dark
  and screen 01 in Persian, and their whole reason to exist is to be the same
  page as 01 in another colourway and another script — so the moment 01's bands
  became reads, a dark Home still announcing *3 new episodes are waiting* and a
  Persian Home still drawing ۳ قسمت تازه were the two pages disagreeing with the
  page they mirror about which half of themselves is real. 55 is the sharper of
  the two: `Kati.Onboarding.shell_root/1` answers it for `:fa`, so it is the
  page a Persian user lands on after their first run.

  So those six have **two** drawings, and the one this file is named after is
  the one they draw *once there is something to draw*. `drawn_state/0` is how
  they are put in it; the empty half belongs to `Kati.ScreenEmptyDatabaseTest`,
  which is the only file here that can make the database empty for certain.

  ## What it does not check

  Presence, not placement. A literal drawn in the wrong card, at the wrong
  size, in the wrong order or in the wrong colour passes here. That was the
  frame diff's half, and this is deliberately the half of the comparison a
  frame cannot do. With the diffing scripts gone, the only placement claim
  anything still makes against a drawing is `Kati.ScreenTitleSubtitleTest`'s —
  the size, family and gap of the line under a 28pt title, on the screens that
  head themselves that way — so the rest of layout is read by eye or not at
  all, which is an argument for widening that test rather than for loosening
  this one. `Kati.ScreenRenderSweepTest` owns "does it render at all";
  `Kati.ScreenTapSweepTest` owns "does every control do something".

  ## The allow-list

  Nine literals cannot be asserted directly, because the drawing froze a value
  the screen reads at runtime: seven from the device clock, and two — screens 24
  and 62's `Last backup` line — from the backup ledger
  `Kati.Screens.Settings.last_backup/0` keeps, which is empty in every test here.
  They are listed in `device_values/0` with the pattern that must stand in for
  each, and there is deliberately no way to add a bare exemption — an entry with
  no stand-in pattern would be an excuse, and `test/support/design_literals.exs`
  has no shape for one.

  That last point is why "just stop drawing the line" is not the cheap way out
  of a frozen value: a line the screen no longer renders can be exempted by
  nothing here, so deleting copy the drawing contains is a change this sweep
  refuses outright rather than one it merely records.

  Two staleness checks keep that list from rotting, and one that would be
  unsound is left out on purpose:

    * **dead entry** — the literal must still be one the drawing contains. If a
      drawing is re-exported, or the extractor changes, an entry for a line
      nobody draws any more fails.
    * **empty slot** — the stand-in pattern must still match something the
      screen renders. If Home stopped drawing a date line, the exemption would
      otherwise hide it.
    * **not asserted: "the literal now appears, so drop the entry".** For a
      clock-driven value that is unsound — Home really does render
      `Good evening` every evening, and `Sunday · 16 August` on the years 16
      August falls on a Sunday. Asserting it would make the suite fail by the
      hour. What replaces it is that each date pattern carries **today's**
      day-of-month, so a screen that hardcoded the drawing's frozen date would
      fail on every day but that one.
  """
  # `Mob.ScreenCase` for the same reason the other two sweeps use it: it opens
  # the DETS-backed `Mob.State` against a throwaway data dir, without which every
  # screen that reads a setting in `mount/3` crashes. `async: false` because the
  # locale these renders switch is global.
  use Mob.ScreenCase, async: false

  alias Kati.DesignLiterals
  alias Kati.ScreenSweep

  # `Kati.Screens.Gallery` is the app's own number → module registry, the list
  # the owner navigates by and the one `test/design/screens/NN.html` is named
  # after. Reading it here rather than keeping a second copy means a screen
  # cannot be renumbered in one place and checked in another.
  @registry Kati.Screens.Gallery.screens()

  # The three screens this sweep cannot cover, because no drawing exists to
  # compare them against. Sorted, because the assertion below subtracts one
  # sorted list from another and compares the remainder to this one.
  #
  #   * `Kati.Screens.Gallery` is scaffolding — "every screen in the app, in one
  #     list" — and was never drawn.
  #   * `Kati.Screens.Backup` and `Kati.Screens.Sync` are the two halves of #54.
  #     `test/design/screens/` stops at 62 and none of the 62 is either of
  #     them; issue #25 asks for the drawings and they do not exist. Both are
  #     built in screen 24's idiom instead — every container is
  #     `Kati.UI.SettingsList`'s and every colour a `Kati.Theme.Palette` token —
  #     and each says so in its own moduledoc.
  #
  # An entry here buys **only** exemption from the literal comparison. Both
  # screens are still mounted and rendered by `Kati.ScreenRenderSweepTest`,
  # still tapped by `Kati.ScreenTapSweepTest`, and each has its own suite
  # (`Kati.ScreenSyncTest` and the backup screen's) asserting the copy this file
  # would otherwise have checked. Delete an entry the moment a drawing lands.
  # Sorted, because the assertion below subtracts one sorted list from another.
  #
  # The two notification screens joined for the reason `Kati.Screens.Gallery`'s
  # undrawn list gives: the 127 drawings hold the lock screen showing a Kati
  # notification and the release watcher's loudness settings and nothing
  # between them, and #26 is a design ticket that names components rather than
  # supplying a frame. Both are built from those components and each says so.
  #
  # `ListDetail` joined for a third reason, and it is the one this list is for:
  # board 12 draws a `chevron_right` on every list row and never drew what it
  # opens. The gap was first closed by removing the chevrons and
  # filing the gap ([#99](https://github.com/mishka-group/kati/issues/99)); the
  # owner asked for the feature instead. The screen borrows every object it
  # draws from a board that does exist — 12's header, the library's poster row,
  # 146's destructive pill — and its own moduledoc lists which, so the day 12's
  # detail board lands there is one file to change and no resource to move.
  @undesigned [
    # The two screens the Meals section gained when a plan became something a
    # reader can start: a plan form and a manual meal log. The drawings have an
    # importer and a plan's *Mark eaten*, not either of these, so there is no
    # board to compare them with — their own suites carry the assertions.
    # Boards 330-333 and 335 draw the two Lists screens, but each is a STATE
    # CATALOGUE — 330 stacks four states in one frame, 333 is 1249pt of them in
    # an 806pt sheet — so neither can be compared literal-for-literal against a
    # render until a specimen screen per board exists, the way 155 is 154's.
    Kati.Screens.AddToList,
    # Board 301, the Persian country sheet. Its frame is drawn beside three
    # notes about what screens 94 and 97 got wrong rather than as a numbered
    # artboard, so it stays in `test/design/incoming/` and the screen is not
    # compared against a file.
    # Board 267 draws the page AND its confirmation in one frame, plus an edit
    # to screen 24's row and a note about what unticks. Same treatment as 330
    # and 333: a state catalogue needs a specimen screen before the literal
    # sweep can hold it. `Kati.ScreenClearHistoryTest` carries the copy, both
    # states, the four counts and the promise about what stays.
    Kati.Screens.ClearHistory,
    # Board 169 draws eleven controls; six of them cannot be answered by any
    # field TMDB has — a leaving date, an "unscored" set, two service chips
    # needing JustWatch ids Kati throws away, and a follow list there is no
    # people table for — and its eight count badges are one HTTP request each.
    # `Kati.Discover.Filters` names all six with the reason. Registering the
    # board would make `Best match`, `90% and up`, `Unscored`, `Lumen+`,
    # `Orbit` and `showing 4 of 8` compulsory literals, which is to say it
    # would force back exactly the invented figures the page exists to remove.
    # `Kati.DiscoverFiltersTest` holds what it does draw.
    Kati.Screens.DiscoverFilters,
    Kati.Screens.Gallery,
    Kati.Screens.InboxNotifications,
    # #114's drawer has no board: it is screen 03's chips and grid, reused
    # inside the sheet recipe, so there is no frame of its own to compare.
    Kati.Screens.ListAddTitles,
    Kati.Screens.ListDetail,
    # Board 328 draws it, and 328 is a state catalogue too: the summary row in
    # both locales, the screen behind it, and the defect it replaces, all in one
    # frame. Same treatment as 330 and 333.
    Kati.Screens.LogMeal,
    Kati.Screens.MoreSources,
    Kati.Screens.NewPlan,
    # The Notes section's page, and no board in the 152 draws it: the section
    # was offered by the first run and had no page at all until 24 November
    # 2026. `Kati.ScreenNotesTest` holds what it draws.
    Kati.Screens.Notes,
    Kati.Screens.NotificationsHelp,
    # No board draws it. Board 24 draws a Privacy row that opened
    # nothing; this is the page behind it, and every sentence on it is a claim
    # about the code. `Kati.SettingsPrivacyTest` holds what it draws, including
    # the list of HTTP callers its network sentence depends on.
    Kati.Screens.Privacy,
    # Board 114 is a states board like the rest of this wave, and this screen is
    # what finally sits behind three surfaces that have drawn *tap to see why*
    # with nothing under it since they were written.
    Kati.Screens.RetiredReason,
    # Boards 252 and 302 are two takes on one service, and both draw sections
    # this device cannot answer — a cost per watched hour, hours watched, and a
    # person the cost is split with. Board 252 argues the first two against
    # itself ("a watch records that an episode was watched, not for how long"),
    # and Kati has no people table for the third. The page drops those groups
    # rather than drawing them dead, so it renders less than either board and
    # cannot be compared literal-for-literal against one.
    # `Kati.ScreenServiceTest` holds what it does draw.
    Kati.Screens.Service,
    Kati.Screens.Sleep,
    Kati.Screens.Sync,
    Kati.Screens.Workouts
  ]

  # Screens 55-62 are the Persian mirrors and hold their Persian copy literally,
  # so only the writing direction actually changes with the locale. Each screen
  # is still rendered in the locale its drawing is written in, because a screen
  # that starts reading `Kati.Locale` should be read the way a user reads it.
  @fa_screens ~w(55 56 57 58 59 60 61 62 69 72 76 79 82 85 90 97 103 108 115 127 132 137 156 158 159 160 164 165 166 176)

  # How many of the drawings' literals may rest on `:squashed`, the loosest
  # tier. Today: 21, and twenty of them are rating rows the drawing writes as
  # one run of `★` and the app draws as separate glyph nodes. Raising this
  # bound admits more copy that is only checked with its spacing thrown away,
  # which is a decision rather than a fix.
  #
  # 20 → 21 on 5 September for board 180's `5★`, which is board 33's `5★` on a
  # different noun: the album rating sheet is screen 33's film sheet with an
  # album behind it, and its star run is drawn the same way and read the same
  # way. The failure names its offenders now (see the test below), so the next
  # rise can be judged on the line rather than on the arithmetic.
  @squashed_budget 21

  # The floor above is 5 because a frame that yields fewer than five strings is
  # almost always the extractor having matched nothing. One drawing genuinely
  # holds fewer, and it is the one screen in the app that is *supposed* to be
  # nearly wordless: 65, the launch screen, which is a mark, a wordmark in two
  # scripts and a byline. Its floor is its exact count, so a literal going
  # missing from it still fails here — the exemption lowers the bar to what the
  # frame has, it does not remove it.
  @sparse %{"65" => 4}

  # The same screen, for the same reason, against the symbol assertion below.
  # 65 is a mark, a wordmark and a byline on a paper ground; it draws no
  # Material Symbol because a launch screen has no controls to put one on. It
  # is listed rather than the assertion softened, so every other drawing still
  # has to yield at least one.
  @symbolless ["65"]

  # Symbols a screen deliberately does not draw, because the row that carried
  # them is gone and its absence is the decision.
  #
  # `auto_mode` is screen 49's Auto-switch row, retired under #71: it promised
  # *Travel week when a trip is on the calendar* and there is no trip in Kati —
  # no travel entity, no location state. `Kati.Meals.MealPlan`'s moduledoc has
  # the argument. The row is replaced by a scheduled switch, which is the same
  # intent expressed in a date the schema actually holds.
  #
  # `bookmark` and `inventory_2` are board 12's *Wishlist* and *Owned on disc*
  # rows, retired under #106 with the two lines they carried: both are
  # assertions a reader makes about a title and no column holds, and they were
  # drawn frozen beside two rows that CAN be counted. See
  # `Kati.DesignLiterals.retired_lines/0`, which holds the words.
  @retired_symbols [
    # Your year is a dashboard with nothing to add, so the dock draws no `+`
    # on it (5 October).
    {"07", "add"},
    {"61", "add"},
    # N52-B: board 13's and board 36's overflow discs had no tap and nothing
    # behind them. Board 36's `cast`, `computer`, `tv`, `help` and
    # `do_not_disturb_on` are the Chromecast, browser-extension, Apple TV,
    # *Ask before ticking* and *Ignore* rows — see `retired_lines/0`.
    {"13", "more_horiz"},
    {"36", "more_horiz"},
    {"36", "cast"},
    {"36", "computer"},
    {"36", "tv"},
    {"36", "help"},
    {"36", "do_not_disturb_on"},
    # N52-A — see `DesignLiterals.retired_lines/0`: board 14's Trailer button
    # and its two discs, board 35's rows with nothing behind them, and board
    # 143's specimen notes and hint card.
    {"14", "bookmark"},
    {"14", "label"},
    {"14", "play_arrow"},
    {"35", "archive"},
    {"35", "delete"},
    {"35", "event"},
    {"35", "featured_seasonal_and_gifts"},
    {"35", "hd"},
    {"35", "replay"},
    {"35", "sell"},
    {"143", "call_split"},
    {"143", "info"},
    {"143", "touch_app"},
    # N52-D: board 139's footnote — see `DesignLiterals.retired_lines/0`.
    {"139", "info"},
    {"158", "info"},
    {"159", "info"},
    # N52-E — see `DesignLiterals.retired_lines/0`: board 31's Invitees card
    # (its `add` ring and the accepted guest's `check_circle`) is not drawn,
    # and its Repeats, Alerts and Location rows lost their `chevron_right`:
    # no screen exists for any of them to open.
    {"31", "add"},
    {"31", "check_circle"},
    {"31", "chevron_right"},
    # N51: the Agenda's filter disc had no tap and there is nothing on the
    # agenda to filter; its search disc now opens Search.
    {"30", "tune"},
    # N49 — see `DesignLiterals.retired_lines/0`: the notes' `info` glyphs,
    # the Weekly digest's `mail`, and board 136's redrawn question.
    {"136", "check"},
    {"136", "check_circle"},
    {"136", "inbox"},
    {"136", "mail"},
    {"136", "notifications"},
    {"161", "info"},
    {"162", "info"},
    {"162", "mail"},
    {"163", "info"},
    {"164", "info"},
    {"165", "info"},
    {"165", "mail"},
    {"166", "info"},
    # Board 141's expanded mapping frame, which the screen no longer draws —
    # see `DesignLiterals.retired_lines/0`'s N43 entry. The arrow and the
    # `block` glyph are its rows' own; screen 37 draws the same rows.
    {"141", "arrow_forward"},
    {"141", "block"},
    {"49", "auto_mode"},
    # Board 11's person row's `check` and board 25's leaving-soon, people,
    # price-drop, renewal and weekly-digest rows — see `retired_lines/0`.
    {"11", "check"},
    {"25", "mail"},
    {"25", "payments"},
    {"25", "person"},
    {"25", "sell"},
    {"25", "timer"},
    # Board 33's bold, italic and link glyphs under the review. The review is
    # one plain string and nothing formats it, so the three were pictures of
    # buttons with no tap behind them; `Kati.Screens.Rating.review_card/1`
    # carries the argument.
    {"33", "format_bold"},
    {"33", "format_italic"},
    {"33", "link"},
    # Board 41's specimen card's Resume button and the Increase contrast row —
    # see `retired_lines/0`'s board-41 entry (A5).
    {"41", "play_arrow"},
    {"41", "contrast"},
    # #119: the `⋯` disc opened nothing, the note's `info` glyph went with the
    # note, and `format_size` belonged to the Dynamic Type tick row.
    {"41", "more_horiz"},
    {"41", "info"},
    {"41", "format_size"},
    # #122: screen 25's ⋯ disc opened nothing; it is not drawn.
    {"25", "more_horiz"},
    # #127: 92's and 97's Show all row, and its glyph, are gone.
    {"92", "more_horiz"},
    {"97", "more_horiz"},
    # 92's add card replaced the search field and the *Something else* row,
    # and with them the search and add glyphs.
    {"92", "search"},
    {"92", "add"},
    {"97", "search"},
    {"97", "add"},
    # 23's overflow disc opened nothing and is not drawn.
    {"23", "more_horiz"},
    # #120: board 146's stills — the resting header's search disc, the notes'
    # info and call_split glyphs, the frozen undo pill — are not drawn.
    {"146", "call_split"},
    {"146", "info"},
    {"146", "search"},
    {"146", "undo"},
    # Board 39's deleted tiles and shortcut rows — see `retired_lines/0`.
    {"39", "add"},
    {"39", "bolt"},
    {"39", "calendar_month"},
    {"39", "chevron_right"},
    {"39", "mic"},
    {"39", "play_arrow"},
    # 144's rewatch swatch went with the invented verdict it drew — see
    # `DesignLiterals.retired_lines/0`. The chevron was the swatch's own
    # expand disc; `rewatch_block/2` draws its own on a real rewatch.
    {"144", "expand_more"},
    {"12", "bookmark"},
    {"12", "inventory_2"},
    # Board 153's MyAnimeList tile — see `DesignLiterals.retired_lines/0`.
    {"153", "block"},
    {"153", "check"},
    # Board 115's medication half — see `DesignLiterals.retired_lines/0`. The
    # two glyphs are the dose card's Taken and Skip discs, which screen 112
    # draws and screen 109 does not.
    {"115", "check"},
    {"115", "close"},
    # Board 62's four rows that screen 53 owns, and its Meals section. The tiles
    # go with the rows — see `DesignLiterals.retired_lines/0`, which holds the
    # words and the argument. `calendar_month` is not here: screen 24's Sources
    # group draws it on its own **Calendars** row.
    # Board 176's annotation aside — see `DesignLiterals.retired_lines/0`,
    # which holds its seven runs and the argument. The glyph is the aside's own
    # `info`.
    {"176", "info"},
    # Board 90's two annotation asides — see `DesignLiterals.retired_lines/0`,
    # which holds their runs and the argument. The glyph is the asides' own
    # `info`, 176's entry one board along.
    {"90", "info"},
    # Board 61's annotation aside — see `DesignLiterals.retired_lines/0`, which
    # holds its sentence and the argument. The glyph is the aside's own `info`,
    # one board along from 90's pair and 176's.
    {"61", "info"},
    # Board 56's annotation aside — see `DesignLiterals.retired_lines/0`, which
    # holds its sentence and the argument. The glyph is the aside's own `info`,
    # the fourth board in this ticket to carry one.
    {"56", "info"},
    {"62", "event"},
    {"62", "pin"},
    {"62", "restaurant"},
    # Board 129's conflict card led with a `star` tile over a film nobody had
    # logged — see `DesignLiterals.retired_lines/0`, which holds its words and
    # the argument. 132 is the same card in Persian.
    {"129", "star"},
    {"132", "star"},
    # Board 24's *Reorder sections* row — see `DesignLiterals.retired_lines/0`,
    # which holds its words and the argument. The glyph is the row's own tile.
    {"24", "drag_indicator"},
    # Board 151's four stacked states — see `DesignLiterals.retired_lines/0`,
    # which holds the words and the argument. `info` was the design-record
    # footnote's own glyph and is gone; `settings` and `lock` are the
    # not-granted card's button and cream card, and `notifications_off` the
    # turned-off card's, drawn only in states a host cannot be in.
    {"151", "info"},
    {"151", "settings"},
    {"151", "lock"},
    {"151", "notifications_off"},
    # Board 80's *Working out of the box* and *Connect an account* groups,
    # which Kati never calls (N41) — see `DesignLiterals.retired_lines/0`,
    # which holds their words and the argument. The glyphs are those rows'
    # tiles and the expanded row's chevron; `movie` stays, on TMDB's row. 82 is
    # 80 in Persian.
    {"80", "expand_more"},
    {"80", "graphic_eq"},
    {"80", "menu_book"},
    {"80", "tv"},
    {"82", "expand_more"},
    {"82", "graphic_eq"},
    {"82", "menu_book"},
    # N51 — see `DesignLiterals.retired_lines/0`: board 09's merged renewals
    # row carried `payments`, and board 16's month title an `unfold_more`
    # that opened nothing.
    {"09", "payments"},
    {"16", "unfold_more"}
  ]

  # Lines a screen deliberately does not draw, because what carried them is
  # gone and its absence is the decision. `@retired_symbols`' twin, and the
  # first entries are the reason it exists.
  #
  # Screen 80's pairing card printed a six-character code, the address
  # `listenbrainz.org/link`, and `Expires in 9:48`. All three were invented.
  # Kati talks to none of the three providers it
  # offers, so `pairing_code/1` derived the code from the provider id; the
  # address was ListenBrainz's under every one of them, so a Hardcover reader
  # was sent to somebody else's site; and the clock never started, because
  # nothing had. A reader who took the card at face value went to a URL that
  # was not theirs and typed a code nobody had issued.
  #
  # The card now names the site the token actually comes from — `:site` on
  # `Kati.Sources`, one per provider — says what connecting would bring, and
  # says Kati cannot complete it yet. The slot is still there:
  # `Kati.Screens.DataSources.ready?/1` answers `false` for all three today
  # and the code comes back from the provider the day one answers `true`.
  #
  # 82 is 80 in Persian and lost the same three lines for the same reason. en
  # and fa are one app.

  # Symbols a screen draws on a branch no test can reach. Different from
  # `@retired_symbols` in the way that matters: the row is not gone, it is
  # simply not the branch an empty install takes, so the entry is a statement
  # that the symbol is asserted SOMEWHERE ELSE rather than that it is unused.
  #
  # `cloud_done` is screen 128's status card in its has-been-backed-up state.
  # `Kati.Screens.Backup.status_card/0` reads
  # `Kati.Screens.Settings.last_backup/0`, which is `nil` until a Save As
  # completes, and `Mob.State` is empty in every render this file takes — so
  # every render here draws `cloud_off` and the word `Never`. The moduledoc on
  # `Kati.Screens.Backup` argues at length that this is the correct resting
  # state of a fresh install and not a gap to be filled with the board's frozen
  # date.
  #
  # The branch is covered by `Kati.ScreenBackupTest`'s "the status card once a
  # backup exists", which seeds the ledger, renders the real screen and asserts
  # `cloud_done`, the date and the size are all on the tree — and that
  # `cloud_off` and `Never` are not. Delete this entry if that test goes.
  #
  # `check` is boards 163 and 166's ticked tile, in both scripts. Step 5 of the
  # first run opened with `The Long Hollow` — one of the board's four INVENTED
  # titles — already selected, because the board draws that tile ticked and the
  # tick was read as a default rather than as the drawing showing what a chosen
  # tile looks like. A reader who pressed **Finish setup** without choosing was
  # handed a film they had never heard of, and screen 139 — the state the app is
  # in when it holds nothing — was unreachable by the path most people walk.
  # That is the audit's own sentence, and
  # `FirstRunTest.assertNothingInvented/1` on the device is the assertion
  # written for it.
  #
  # The poster wall is gone since (N46): step 5 is screen 06's TMDB search, and
  # the glyph is drawn by a result's add disc once that title is on the shelf —
  # which a bare mount, with no query and no results, never is.
  # `Kati.OnboardingFirstTitleTest`'s "is added with TMDB's own poster path"
  # adds one and asserts the disc turns — delete these two entries if that test
  # goes.
  #
  # 131 and 133 draw 128's status card in the dark colourway and at 235%, and
  # read the same ledger since 25 September, so their `cloud_done` is 128's
  # branch too. `Kati.BackupRestoreRealTest` seeds the ledger and asserts it on
  # both — delete these two entries if that test goes.
  #
  # `expand_more` is board 30's footer, which an agenda draws under its groups
  # and an empty one does not (N51). `Kati.CalendarViewsRealTest` stores an
  # event and asserts the footer — delete this entry if that test goes.
  @unreachable_symbols [
    {"30", "expand_more"},
    {"128", "cloud_done"},
    {"131", "cloud_done"},
    {"133", "cloud_done"},
    {"163", "check"},
    {"166", "check"}
  ]

  describe "the registry" do
    test "every drawing has a screen, and every screen but the gallery has a drawing" do
      # Rebuilt from three independent sources — the files on disk, the app's
      # registry, and the module list the other two sweeps discover — because
      # each has a silent empty answer, and a sweep over nothing passes.
      on_disk = DesignLiterals.numbers_on_disk()
      numbered = Enum.map(@registry, &elem(&1, 0))
      registered = Enum.map(@registry, &elem(&1, 2))

      # 165 until 5 September, when the first of the 5-September export's
      # ninety-five boards were built. `test/design/incoming/README.md` states
      # the rule this number follows: a board moves into `screens/` in the same
      # commit that builds its screen and registers it here, and this count
      # moves with it.
      #
      # 172 until 8 September, when board 167 moved in: screen 10's tune disc
      # had been pushing board 145's sheet, which sorts by five keys none of
      # which is an ordering of a queue.
      #
      # 173 until 7 September, when board 102 moved OUT — the other direction,
      # and `test/design/retired/README.md` is where it went. It was read as a
      # dark colourway of 98 and built as a second screen, and it is not one:
      # `Kati.Theme.Palette.mode/0` already draws 98 dark on a dark device.
      # What it held was two card faces 98 never previewed, which is what made
      # them unreachable in light. Both are on 98 now.
      #
      # 170 since 25 September, when boards 29, 63 and 64 moved OUT the same
      # way: the lock screen and two launchers, which no app can navigate to.
      # Their screens are deleted and the retired README says why.
      #
      # 168 since 5 October: boards 06 and 179, the add-a-title page and its
      # music state, moved OUT when the `+` started opening the search.
      assert length(on_disk) == 168,
             "expected 168 drawings under test/design/screens, found #{length(on_disk)} — " <>
               "the directory is tracked, so an empty or short answer is a broken checkout, " <>
               "not a reason to check less"

      assert Enum.sort(numbered) == on_disk

      assert length(Enum.uniq(numbered)) == length(numbered),
             "a screen number is registered twice"

      assert Enum.all?(registered, &ScreenSweep.screen?/1),
             "the registry names modules that are not screens: " <>
               inspect(Enum.reject(registered, &ScreenSweep.screen?/1))

      assert Enum.sort(ScreenSweep.screens()) -- Enum.sort(registered) == @undesigned,
             "a screen exists that no drawing is checked against:\n" <>
               inspect((ScreenSweep.screens() -- registered) -- @undesigned)
    end

    test "an undrawn screen is still openable from the gallery" do
      # `@undesigned` buys exemption from the literal comparison. It must not
      # also buy invisibility.
      #
      # A screen with no drawing cannot go in `Kati.Screens.Gallery`'s numbered
      # registry — the assertion above is exactly what would fail, and
      # `DesignLiterals.read!/1` would then raise on a frame that is not there,
      # here in the drawings sweep below and again in
      # `Kati.ScreenEmptyDatabaseTest`, which reads the same files —
      # so the gallery keeps a second, unnumbered list for them. Without this
      # pin, "it has no drawing" would quietly become "it is on no page", which
      # is how `Kati.Screens.Backup` and `Kati.Screens.Sync` arrived: two
      # finished engines behind two screens, and nothing that opened either.
      #
      # The gallery itself is the one exemption, for the obvious reason.
      openable = MapSet.new(Kati.Screens.Gallery.undrawn(), &elem(&1, 2))
      expected = MapSet.delete(MapSet.new(@undesigned), Kati.Screens.Gallery)

      assert openable == expected,
             "the gallery's undrawn list and this file's @undesigned disagree about which " <>
               "screens have no drawing. Missing from the gallery: " <>
               inspect(MapSet.to_list(MapSet.difference(expected, openable))) <>
               "; listed there and not here: " <>
               inspect(MapSet.to_list(MapSet.difference(openable, expected)))

      assert Enum.all?(Kati.Screens.Gallery.undrawn(), fn {tag, _name, _module} ->
               is_atom(tag) and Atom.to_string(tag) =~ ~r/^[a-z_]+$/
             end),
             "a gallery tag is not lowercase ASCII; every tag in this app crosses into " <>
               "Kotlin and back and has to be readable in a log"
    end
  end

  describe "the drawings" do
    test "each one yields the copy and the symbols it visibly contains" do
      # The extraction is regex over HTML, and the way regex over HTML fails is
      # by matching nothing at all. A screen whose literals came back empty
      # would pass every other test in this file, so the counts are asserted
      # before anything is compared against them.
      counts =
        for {number, _label, _module, _kind} <- @registry do
          design = DesignLiterals.read!(number)

          assert DesignLiterals.caption_blocks(number) == 1,
                 "screen #{number}'s drawing has #{DesignLiterals.caption_blocks(number)} " <>
                   "`max-width:380px` blocks; the frame is split at the first, so a second " <>
                   "one earlier in the file would truncate the screen to nothing"

          assert length(design.text) >= Map.get(@sparse, number, 5),
                 "screen #{number}'s drawing yielded only #{length(design.text)} literals " <>
                   "(#{inspect(design.text)}) — the frame is 13KB of markup, so this is the " <>
                   "extractor failing, not a sparse screen"

          assert design.icons != [] or number in @symbolless,
                 "screen #{number}'s drawing yielded no Material Symbols"

          {length(design.text), length(design.icons)}
        end

      {text, icons} = Enum.unzip(counts)

      assert Enum.sum(text) >= 1500,
             "the 62 drawings yielded #{Enum.sum(text)} literals in total; they held 1575 " <>
               "when this was written and the files are fixed artefacts, so a large drop is " <>
               "the extractor, not the design"

      assert Enum.sum(icons) >= 500, "the 62 drawings yielded #{Enum.sum(icons)} symbols in total"
    end

    test "every symbol they draw is one the shipped font subset has" do
      # `Kati.Icons` is generated FROM these drawings, so a name here with no
      # glyph means the generator has not been re-run — and the on-device
      # symptom is an empty space, because `glyph!/1` raises but a screen that
      # never calls it just draws nothing.
      absent =
        for {number, _label, _module, _kind} <- @registry,
            name <- DesignLiterals.read!(number).icons,
            Kati.Icons.glyph(name) == nil,
            do: "  #{number} draws #{name}"

      assert absent == [],
             "these symbols are in a drawing but not in Kati's font subset; " <>
               "run `mix kati.gen.icons`:\n" <> Enum.join(absent, "\n")
    end
  end

  describe "the screens" do
    test "every literal its drawing contains is somewhere in the rendered tree" do
      unexplained =
        for screen <- render_all(),
            literal <- screen.design.text,
            DesignLiterals.locate(literal, screen.haystacks) == :missing,
            not exempt?(screen.number, literal),
            {screen.number, literal} not in DesignLiterals.retired_lines(),
            do: "  #{screen.number} #{inspect(screen.module)} never draws #{inspect(literal)}"

      assert unexplained == [],
             "these lines are in the drawing and nowhere in the screen's tree — visible or " <>
               "not, so no scroll position explains them:\n" <> Enum.join(unexplained, "\n")
    end

    test "most of that is found inside one Text, not by joining nodes" do
      # Named rather than counted. A budget that reports only its own arithmetic
      # tells whoever trips it to go and find the offender by hand, and the
      # offender is one literal out of some sixteen hundred.
      located =
        for screen <- render_all(),
            literal <- screen.design.text,
            do: {DesignLiterals.locate(literal, screen.haystacks), screen, literal}

      # `:missing` is not a tier of "found", and every literal in it is already
      # answered for by the test above — retired, or a device value whose
      # pattern stands in. Counting a retired line as a loose match made every
      # retirement push this ratio down, so the drawing that told the most
      # truth about the user's data was the one that tripped it.
      tiers = located |> Enum.map(&elem(&1, 0)) |> Enum.reject(&(&1 == :missing))

      squashed =
        for {:squashed, screen, literal} <- located,
            do: "  #{screen.number} #{inspect(screen.module)} #{inspect(literal)}"

      assert length(squashed) <= @squashed_budget,
             "#{length(squashed)} literals are only found once whitespace is thrown away, " <>
               "over a budget of #{@squashed_budget}. That tier exists for the rating rows " <>
               "the drawings write as `★★★★☆`; copy arriving there is copy whose spacing " <>
               "nothing checks:\n" <> Enum.join(squashed, "\n")

      assert Enum.count(tiers, &(&1 == :node)) >= div(length(tiers) * 95, 100),
             "only #{Enum.count(tiers, &(&1 == :node))} of #{length(tiers)} literals are found " <>
               "inside a single Text; the rest are being matched across node boundaries, which " <>
               "is the loose reading"
    end

    test "every Material Symbol its drawing draws is somewhere in the rendered tree" do
      missing =
        for screen <- render_all(),
            glyphs = DesignLiterals.rendered_glyphs(screen.tree),
            name <- screen.design.icons,
            glyph = Kati.Icons.glyph(name),
            glyph != nil,
            not MapSet.member?(glyphs, glyph),
            {screen.number, name} not in @retired_symbols,
            {screen.number, name} not in @unreachable_symbols,
            do: "  #{screen.number} #{inspect(screen.module)} never draws #{name}"

      assert missing == [],
             "these symbols are in the drawing and nowhere in the screen's tree:\n" <>
               Enum.join(missing, "\n")
    end

    test "no node carries copy in a prop the harvester does not read" do
      # The harvester reads `Kati.DesignLiterals.content_props/0`. If a screen
      # starts putting copy in a prop outside that list — a `TextField`'s
      # `placeholder`, a `Button`'s `label` — every literal in it reads as
      # absent, and the fix is to teach the harvester, not to allow-list the
      # words. This fails the moment such a prop appears, whatever its name.
      known = MapSet.new(DesignLiterals.content_props() ++ DesignLiterals.styling_props())

      unknown =
        for screen <- render_all(),
            key <- DesignLiterals.string_prop_keys(screen.tree),
            not MapSet.member?(known, key),
            reduce: %{} do
          seen -> Map.put_new(seen, key, "#{screen.number} #{inspect(screen.module)}")
        end

      unknown = Enum.map(unknown, fn {key, where} -> "  #{key} (first seen on #{where})" end)

      assert unknown == [],
             "these props hold a string and are neither known copy nor known styling. If one " <>
               "carries words a user reads, add it to `content_props/0` — until then this " <>
               "sweep is blind to it:\n" <> Enum.join(unknown, "\n")
    end
  end

  describe "the screens with two drawings" do
    test "each state replaces a real assign with a value the transcription still holds" do
      # `drawn_state/0` is the one thing in this file that changes what a screen
      # is asked, so it is pinned like every allow-list here. It cannot make the
      # comparison weaker — the whole board is still compared — but it can make
      # it *vacuous*, in two ways: a state that changes nothing leaves the screen
      # wherever its mount left it, and a state that installs an emptied
      # transcription compares the board against a blank page. Both are asserted
      # against here, and both against the screen's real mounted assigns rather
      # than against a description of them.
      numbers = Enum.map(drawn_state(), &elem(&1, 0))

      assert length(Enum.uniq(numbers)) == length(numbers),
             "a screen number appears twice in drawn_state/0, so one of the two states is " <>
               "dead code and which one wins depends on the order of a list"

      registry = Map.new(@registry, fn {number, _label, module, _kind} -> {number, module} end)

      for {number, module, state} <- drawn_state() do
        assert registry[number] == module,
               "drawn_state/0 files #{inspect(module)} under screen #{number}, which " <>
                 "Kati.Screens.Gallery registers as #{inspect(registry[number])}. A state " <>
                 "pointed at the wrong screen puts one screen's values on another's board"

        mounted =
          case ScreenSweep.mount(module) do
            {:ok, socket} -> socket.assigns
            {:error, message} -> flunk("#{inspect(module)} does not mount:\n  #{message}")
          end

        drawn = state.(mounted)
        changed = for {key, value} <- drawn, Map.get(mounted, key) != value, do: {key, value}

        refute changed == [],
               "screen #{number}'s state leaves #{inspect(module)} exactly where its mount " <>
                 "left it, so the board below is being compared against whatever the shared " <>
                 "database happened to hold. Either the screen stopped branching on the " <>
                 "store — in which case the entry goes — or the entry names an assign that " <>
                 "is no longer the one the read fills"

        blank = for {key, value} <- changed, value in [nil, [], %{}, ""], do: "  #{number} #{key}"

        assert blank == [],
               "these assigns are set to nothing by the state that is supposed to fill them, " <>
                 "so the drawing would be compared against an empty page and would fail for " <>
                 "a reason that is not the screen's. The transcription behind them has been " <>
                 "emptied:\n" <> Enum.join(blank, "\n")
      end
    end
  end

  describe "the allow-list" do
    test "no entry is dead: each literal is still one its drawing contains" do
      refute Enum.empty?(device_values()),
             "the allow-list is empty; delete it and its three tests rather than keeping a " <>
               "mechanism nothing uses"

      dead =
        for {number, literal, _reason, _pattern} <- device_values(),
            literal not in DesignLiterals.read!(number).text,
            do: "  #{number} #{inspect(literal)}"

      assert dead == [],
             "these are exempted from a check that no longer asks about them — the drawing " <>
               "does not contain the line. Remove the entry:\n" <> Enum.join(dead, "\n")
    end

    test "no entry hides an empty slot: each stand-in still matches what the screen draws" do
      by_number = Map.new(render_all(), &{&1.number, &1.texts})

      unmatched =
        for {number, literal, reason, pattern} <- device_values(),
            not Enum.any?(by_number[number], &Regex.match?(pattern, &1)),
            do: "  #{number} #{inspect(literal)} — #{reason}\n      #{inspect(pattern)}"

      assert unmatched == [],
             "the drawing's line is exempted because the screen supplies the value itself, and " <>
               "now the screen supplies nothing that looks like it. The slot is empty, or the " <>
               "value stopped following the device clock:\n" <> Enum.join(unmatched, "\n")
    end

    test "the list stays small enough to read" do
      # Raised from 7 to 9 for screens 24 and 62's `Last backup` line, and the
      # decision is the one this assertion asks for: the drawing's `14 Aug` had
      # nothing behind it, and the alternatives were a ledger the screen reads
      # (this) or deleting the second line entirely — which this sweep has no
      # exemption shape for, because every entry needs a pattern the screen
      # still draws. Two literals move from "checked against a frozen date" to
      # "checked against a two-state contract", which is less than an exact
      # string and more than nothing.
      #
      # Raised to 10 for screen 80's connected ListenBrainz row. Same shape of
      # decision and the same kind of value: the account name and the listen
      # count come from a provider Kati has no client for yet, the row is
      # unreachable in a test because `Kati.SecureStore` is empty, and the
      # pattern states both branches of what the row can say.
      #
      # Raised again to 13 for screen 80's two cache figures and screen 94's
      # flag. The cache pair are device values in the plainest sense — a file
      # size and the age of a row. The flag is a different case and is the only
      # entry here that exists because the DRAWING is wrong: it pairs Cambodia's
      # flag with the Netherlands, and the app derives the emoji from the
      # country code, so reproducing the slip would mean shipping a wrong flag
      # to keep this sweep quiet.
      #
      # Raised to 14 for screen 111's `Today` row, which prints the device's own
      # clock. Same category as screens 01, 02 and 09's date lines and pinned
      # the same way — the pattern carries today's day of the month, so a sheet
      # that hardcoded 16 August would fail on every other day.
      #
      # Raised to 26 for the five #71 retirements — 46's fridge filter, 49's
      # Auto-switch row and its sub-line, 50 and 120's QR caption, and 51's
      # three notification buttons with the footnote they were evidence for.
      #
      # Raised to 21 for 46's third swap filter and 49's Auto-switch row and
      # its sub-line, all three retired under #71 and all three the flag's kind
      # rather than the clock's: the board promises something the app cannot
      # do, and each pattern insists on the replacement rather than accepting
      # anything.
      #
      # Raised to 18 for screen 115's direction note, which is the second entry
      # of the flag's kind rather than the clock's: the board's sentence says
      # today's column is on the right and the board's own bars put it on the
      # left. Its pattern insists on the corrected word, so the entry checks
      # something rather than merely excusing it.
      # Raised to 30 on 24 August for #25's and #11's boards. Two kinds, both
      # already represented above: 128's pair is the backup ledger, which is
      # exactly why 24 and 62 are here, and 139's pair is the device clock,
      # which is exactly why 01's is. Neither is a new class of excuse — 139 IS
      # screen 01 with an empty database, and 128 is the page 24's Export row
      # links to. Every one of the four insists on the branch the screen
      # actually takes, and 128's is asserted directly by
      # `Kati.ScreenBackupTest`'s "the status card once a backup exists".
      # Raised to 31 on 4 September 2026 for screen 02's month title, and this
      # one is a different kind from the thirty above it: every other entry was
      # added because a literal could not be asserted, while this was added
      # because the suite had already gone red. `Kati.Screens.Calendar` draws
      # the device's month and the board froze `August 2026`, so the assertion
      # passed for as long as it was August and has failed every day since —
      # a test that rots on a date nobody set. Not checking less: the pattern
      # pins this month and this year, which is stricter than the frozen
      # literal it replaces, because a screen that hardcoded the drawing's
      # month now fails eleven months in twelve instead of none.
      # Raised to 33 on 4 September for screen 158, the Persian empty Home. Not
      # a new class of excuse: both entries are screen 55's, on the same
      # `Kati.Screens.Home.moment/0` and with the same patterns — 158 IS 55
      # with nothing stored, exactly as 139 is 01 with nothing stored, and 01's
      # pair is already here for that reason. Each pins today's Shamsi day, so
      # a screen that hardcoded the board's ۲۵ مرداد ۱۴۰۵ still fails.
      # Raised to 38 on 6 September for screen 07's Activity row. Board 07
      # froze `1,204 entries` and the row is now a count of
      # `Kati.Media.Watch` — a neighbour of the frozen-figure defect, and the same
      # class as 02's month title: not checking less, because the pattern
      # insists on a plural the screen builds rather than accepting anything,
      # and a screen that hardcoded the board's figure would fail on every
      # device that has not watched exactly 1,204 things. Both ends of the
      # range — none, one, many — are asserted in `Kati.ScreenStatsTest` and
      # `Kati.ScreenStatsEmptyTest`.
      # Raised to 41 on 6 September for board 86's two *Try* rows, and these
      # two are the weakest patterns in the list: a suggestion is a title out
      # of this reader's own library, so nothing about its SHAPE can be
      # asserted. What the entries hold is that the slot is still drawn, and
      # `Kati.SearchSuggestionsTest` holds the rest — including that every
      # suggestion offered is a query that actually matches.
      # Raised to 39 on 6 September for screen 94's field placeholder, and it
      # is the same class as 02's month title: the pattern insists on a count
      # the screen builds, which is stricter than the frozen literal — a screen
      # that hardcoded 190 over a list of seven fails it.
      #
      # 43 → 45 the same day, for 24's and 42's *My services* row: both froze
      # `United Kingdom · 3 subscribed` and the line counts the reader's own
      # services now, which is the count Home has always drawn.
      #
      # 41 → 43 on 6 September, for 92's *Not mine* row: `Show all 47` and
      # `Everything JustWatch lists for the UK` were a promise of a catalogue
      # that does not exist in this app, on a row that opened the empty-state
      # board over a page listing three subscriptions.
      # Both patterns accept the board's own words as well, because a device
      # with nothing stored still draws board 92 whole.
      # 48 until 7 September, when board 07's *More numbers* card stopped
      # freezing two of its four figures: `Goals` and `Money` are counted now,
      # and a counted line is asserted here by PATTERN rather than by its
      # frozen value, which is what an entry in this list is.
      # Two entries bought two lines that used to be
      # nobody's.
      # Raised from 50 to 52 for screen 97's country row (board 324). Three
      # entries for one row, and they buy the same thing the two backup entries
      # above bought: a line that was FROZEN — **ایران**, printed to every
      # Persian reader whether or not they had chosen a country — becomes a
      # line checked by contract. The alternative was a second Persian screen
      # for one state, which is the arrangement this file has spent four waves
      # arguing against.
      # Raised again on 8 September for board 05's watcher line, and it is 24's
      # `Last backup` class rather than a new one: the board froze a value the
      # screen now reads from a store, and the store is empty in every test
      # here. Not checking less — the pattern insists on one of the four things
      # the line can say about the sweep AND one of the three cadences, so a
      # screen that kept `last checked 18:02 · every 6h` fails it twice over,
      # where the frozen literal it replaces could only be matched by keeping
      # the lie.
      # Raised to 54 for board 62's My services row, which mishka-group/kati#103
      # folded into screen 24. It is 24's own entry in Persian — the same row,
      # frozen worse: board 62 wrote **ایران** for a reader who had chosen no
      # country at all.
      #
      # Raised to 56 for board 61's two More numbers figures, which are board
      # 07's own entries in Persian: ۳ هدف فعال and ۴۶٫۴۷ پوند در ماه were
      # frozen on every device until #103 gave them screen 07's readers. Its
      # third row, سلامت, carries no figure in the drawing at all — the weight
      # line is something the screen supplies and the board does not, so it
      # needs no exemption. Two literals move from "checked against somebody
      # else's number" to "checked against a contract the row still keeps",
      # which is the trade this bound exists to make visible.
      #
      # Raised to 64 for boards 129, 131, 132 and 133 (A1, A3). 131 and 133
      # stopped typing the board's `14 Aug · 2 WEEKS AGO · 214 MB · Up to date`
      # and read 128's ledger, so they carry 128's two-branch contract; 133
      # breaks the caption onto its own lines and adds a status line, which is
      # four entries rather than two. 129's merge note says the device has data
      # only when it does, and 132 is that sentence in Persian. Eight literals
      # move from "checked against a backup nobody made" to "checked against
      # what the ledger and the store say".
      #
      # Raised to 65 for board 24's Back up row (N19). The same class as the
      # Export row's entry beside it — the drawing froze a backup nobody made,
      # and the row reads the ledger — and the pattern insists on the size's
      # own form, so a row that kept printing the sample's figure fails it on
      # every device that has not saved exactly 214 MB on 14 August.
      assert length(device_values()) <= 65,
             "the allow-list has grown to #{length(device_values())}. Each entry is a literal " <>
               "this sweep cannot check; growing the list is a decision to check less, and " <>
               "should be made deliberately by raising this bound"
    end
  end

  # ── The allow-list ──────────────────────────────────────────────────────────

  # `{screen number, the drawing's literal, why it cannot be asserted, what must
  # stand in for it}`. The pattern is matched against the screen's rendered
  # strings; there is no entry shape without one.
  #
  # Built rather than declared because most of the patterns carry today's day of
  # the month: the drawings froze one date, the screens format the device's, and
  # pinning the day is what stops a screen that hardcoded the drawing's date
  # from passing here.
  #
  # The two backup entries (24 and 62) are the exception and say so in their own
  # reason: their value follows a *stored* fact rather than the clock, and the
  # store is empty in every test, so the day cannot be pinned and the pattern
  # states both branches instead.
  #
  # The Persian half carries today's **Shamsi** day, because that is the number
  # those screens print, and two details of its patterns are load-bearing:
  # `\x{200C}` is inside every word class (four of the seven Persian weekday
  # names contain a zero-width non-joiner, which is `\p{Cf}` and not `\p{L}`),
  # and `\p{N}+` rather than `\d+` (the digits are U+06F0-U+06F9).
  defp device_values do
    day = Integer.to_string(Kati.Time.now().day)

    # The seven names screen 97 can print in that slot, read from the screen so
    # a country added to `Kati.Services.countries/0` cannot leave this pattern
    # behind.
    persian_countries =
      Kati.Locale.as(:fa, fn ->
        Kati.Services.countries()
        |> Enum.map(fn {code, _name} ->
          Regex.escape(Kati.Services.region_name(code))
        end)
        |> Enum.join("|")
      end)

    today = Kati.Time.today()
    month = today.month |> Kati.Time.month_name() |> String.downcase()
    year = Integer.to_string(today.year)
    {_year, _month, shamsi_day} = Kati.Calendar.Shamsi.from_gregorian(Kati.Time.today())
    fa_day = Kati.Calendar.Shamsi.fa(shamsi_day)
    word = "[\\p{L}\\x{200C}]+"

    [
      # ── Screen 97's country row, three lines of it. Board 324.
      #
      # 97 used to read `Kati.Services.region/0` and rewrite its `"GB"` default
      # to `"IR"`, so a reader who had chosen nothing was shown **ایران** — a
      # country invented for them, on the one row the page calls its own
      # precondition. It reads `chosen_region/0` now and draws 324's cream
      # *choose a country* row for a `nil`, which is screen 93's row one
      # language over.
      #
      # So all three lines are the reader's own, and the patterns say which
      # slot must still be filled rather than with what: a country name from
      # `@countries` or the invitation, the row's sub-line or the sentence
      # that replaces it, and the flag or the `public` tile that stands in for
      # one. `Kati.ScreenMyServicesTest` picks a country and asserts the
      # other branch.
      {"97", "🇮🇷",
       "this reader's flag, or board 324's `public` tile when they have picked no country",
       ~r/^([\x{1F1E6}-\x{1F1FF}]{2}|#{Regex.escape(Kati.Icons.glyph!("public"))})$/u},
      {"97", "ایران", "the country this reader chose, or board 324's invitation to choose one",
       ~r/^(کشورتان را انتخاب کنید|#{persian_countries})$/u},
      {"97", "معنای «در دسترس» را تعیین می‌کند",
       "what a chosen country decides, or what nothing works without while none is chosen",
       ~r/^(معنای «در دسترس» را تعیین می‌کند|تا این تنظیم نشود چیزی کار نمی‌کند)$/u},
      {"01", "sunday · 16 august",
       "Home's eyebrow is `Kati.Screens.Home.today/0`, which formats `Kati.Time.now/0`",
       ~r/^\p{L}+ · #{day} \p{L}+$/u},
      # 86's two *Try* rows. Board 86's own caption says they are *drawn from
      # what you actually have*, and they were two fixed strings that match
      # nothing on any device but the one the board was captured on.
      # They are the newest title on the shelf and the
      # book the newest note is about now, so what a device draws there is
      # whatever that device holds — and a shelf with neither still draws these
      # two, which is why the pattern accepts them as well as anything else.
      #
      # The pattern is deliberately permissive and the claim is narrow: the
      # slot is still drawn. `Kati.SearchSuggestionsTest` holds the rest,
      # including that every suggestion offered actually matches something.
      {"86", "what leaves this week",
       "the newest title on this reader's shelf, or the board's own string on a device with " <>
         "no titles", ~r/^.+$/u},
      {"86", "notes about the estuary",
       "the book this reader's newest note is about, or the board's own string on a device " <>
         "with no notes", ~r/^.+$/u},
      # 94's field. Board 94 froze `Search 190 countries` — JustWatch's number
      # over Kati's seven — and the field was a picture that filtered nothing.
      # The placeholder counts
      # `Kati.Services.countries/0` now, so it is the truth about the list this
      # field actually searches, and it says 190 on the day the list is 190.
      {"94", "search 190 countries",
       "the size of the list the field filters, which board 94 froze at JustWatch's 190 and " <>
         "`Kati.Screens.CountryPicker.search_field/1` now counts", ~r/^search \d+ countries$/u},
      # 07's Activity row. Board 07 froze `1,204 entries` and the row counts
      # `Kati.Media.Watch` now, which on this file's store is none. It is
      # `Kati.Screens.Activity.entries_line/1`'s wording either way, and both
      # ends of the range are asserted in `Kati.ScreenStatsTest` and
      # `Kati.ScreenStatsEmptyTest`.
      {
        "07",
        "3 active · 38 of 52 books",
        "the reader's own goals, which board 07 froze at the drawing's three and " <>
          "`Kati.Screens.Stats.goals_line/0` now counts",
        # Board 309 reworded the zero: *No goals set — Kati counts anyway*, which
        # is what page 105 says of itself. A row's second line at zero is an
        # ANSWER on that board, not an absence.
        ~r/^(no goals set — kati counts anyway|1 goal|\p{N}[\p{N},]* goals)$/u
      },
      {
        "07",
        "£46.47 a month · 7 expenses",
        "the reader's own subscriptions and expenses, which board 07 froze at the drawing's " <>
          "and `Kati.Screens.Stats.money_line/0` now reads — through the same function " <>
          "screen 92's Money row reads, so the two pages cannot disagree",
        # `nothing to add up yet` joins the list: `monthly_total/0` answers `"—"`
        # on a device with no services rather than the drawing's £46.47, so an
        # empty store reaches the zero wording instead of the rescue's.
        ~r/^(nothing added yet|nothing to add up yet|.*a month.*|\p{N}+ expenses?)$/u
      },
      # 61's two, which are 07's read in Persian — the same rows, since
      # mishka-group/kati#103 folded the mirror away and board 61 became screen
      # 07 under `:fa`. They were ۳ هدف فعال and ۴۶٫۴۷ پوند در ماه frozen on
      # every device, the frozen-figure defect two rows at once. The third,
      # ۷۶٫۰ کیلوگرم, is the row board 61 has and board 07 does not; it survived
      # the fold with `Kati.Screens.Stats.weight_line/0` behind it, and
      # `Kati.Stats.Sample.more_numbers/0` carries the argument.
      {"61", "۳ هدف فعال", "the reader's own goals, which board 61 froze at the drawing's three",
       ~r/^(هدفی تعیین نشده — کاتی به‌هرحال می‌شمارد|\p{N}+ هدف|تعیین نشده)$/u},
      {"61", "۴۶٫۴۷ پوند در ماه",
       "the reader's own subscriptions and expenses, which board 61 froze at the drawing's",
       ~r/^(هنوز چیزی برای جمع‌زدن نیست|.*در ماه.*|\p{N}+ هزینه)$/u},
      {"07", "1,204 entries",
       "the size of the reader's own history, which board 07 froze at 1,204 and " <>
         "`Kati.Screens.Stats.entries_count/0` now counts",
       ~r/^(\p{N}[\p{N},]* entries|1 entry|nothing logged yet)$/u},
      # 92's *Not mine* row. Board 92 froze `Show all 47 · Everything JustWatch
      # lists for the UK` on a row that opened screen 93 — the empty state —
      # over a page listing three subscriptions. Kati
      # has no catalogue provider: `Kati.Services.Service` holds the services
      # a person has told it about and nothing else, so 47 was the drawing's
      # number and could never become anyone's. The row counts what Kati
      # actually lists now, and says a fuller list needs a source it has not
      # got. A device with nothing stored still draws the board's own words,
      # which is the state the board was captured in, so the patterns accept
      # both.
      # 24's and 42's *My services* row. Both boards froze `United Kingdom · 3
      # subscribed` and the line counts `Kati.Screens.MyServices.subscribed/0`
      # now — the same count Home has always drawn, which is what let one
      # screen say *No subscriptions yet* while another said 3.
      # The pattern insists the line is composed from
      # a region and a count, so a screen that hardcoded the drawing's three
      # fails it.
      {"24", "united kingdom · 3 subscribed",
       "the reader's own country and their own count, which board 24 froze at the drawing's " <>
         "three and `Kati.Settings.Sample.services_line/0` now reads",
       ~r/^.+ · (none yet|\d+ subscribed)$/u},
      {"42", "united kingdom · 3 subscribed",
       "42 draws 24's row and reaches the same count through it",
       ~r/^.+ · (none yet|\d+ subscribed)$/u},
      # 62 is 24 under `:fa` since mishka-group/kati#103, so it draws the same
      # row through the same `services_line/0` — and board 62 froze it worse:
      # **ایران**, a country invented for a reader who has chosen none, which is
      # board 324's closing sentence one screen over. The pattern is 24's in
      # Persian: a region, then a count or the absence of one.
      {"62", "ایران · ۳ سرویس",
       "the reader's own country and their own count, which board 62 froze at Iran and three",
       ~r/^.+ · (هنوز هیچ‌کدام|\p{N}+ اشتراک)$/u},
      # 23's back pill, and the twin of this entry is in
      # `Kati.ScreenEmptyDatabaseTest`. Board 23 froze `Stats`; the only route
      # into the page is screen 92's Money row.
      {"23", "stats", "where the reader actually came from, which for this page is My services",
       ~r/^(my services|stats)$/u},
      {"01", "good evening",
       "the greeting is picked from the device clock's hour by the same function. Which of " <>
         "the three it is belongs to `Kati.Screens.Home.today/0`; restating its thresholds " <>
         "here would only make this fail when the product changed its mind about evening",
       ~r/^good (morning|afternoon|evening)$/},
      {"02", "sunday 16 august · 5 items",
       "Schedule's subtitle is the selected day, which starts on the device's today",
       ~r/^\p{L}+ #{day} \p{L}+ · \d+ items$/u},
      {"02", "august 2026",
       "the month title is `Kati.Screens.Calendar.month_row/1` over the selected day, which " <>
         "starts on the device's today. The board froze the month it was drawn in, so this " <>
         "entry is the only one of the thirty-one that was added because the suite had " <>
         "already gone red rather than before it could: every run from 1 September 2026 " <>
         "failed on it, and every run in August had passed. The pattern pins THIS month and " <>
         "THIS year, so a screen that hardcoded the drawing's `August 2026` still fails here",
       ~r/^#{month} #{year}$/u},
      {"09", "thu 20 aug", "the heavy day's header is the device's today, in the same short form",
       ~r/^\p{L}{3} #{day} \p{L}{3}$/u},
      {"55", "یکشنبه ۲۵ مرداد ۱۴۰۵",
       "the Persian Home's date line is `Kati.Screens.Home.moment/0`, which is " <>
         "`Kati.Calendar.Shamsi.format/2` at `:long` over `Kati.Time.today/0` — the mirror " <>
         "of 01's own exemption, in the calendar the screen is drawn in",
       ~r/^#{word} #{fa_day} #{word} \p{N}+$/u},
      {"160", "یکشنبه ۲۵ مرداد ۱۴۰۵",
       "160 is a Persian Home too, on the same `Kati.Screens.Home.moment/0`",
       ~r/^#{word} #{fa_day} #{word} \p{N}+$/u},
      {"160", "عصر بخیر", "the same greeting, the same hour", ~r/^(صبح|ظهر|عصر) بخیر$/u},
      {"159", "یکشنبه ۲۵ مرداد ۱۴۰۵", "159 is 158 in the dark colourway and reads the same clock",
       ~r/^#{word} #{fa_day} #{word} \p{N}+$/u},
      {"159", "عصر بخیر", "the same greeting, the same hour", ~r/^(صبح|ظهر|عصر) بخیر$/u},
      {"158", "یکشنبه ۲۵ مرداد ۱۴۰۵",
       "the Persian empty Home's date line is `Kati.Screens.Home.moment/0`, the same " <>
         "function screen 55's is — so 158 carries 55's exemption for the same reason and " <>
         "with the same pattern, pinned to today's Shamsi day",
       ~r/^#{word} #{fa_day} #{word} \p{N}+$/u},
      {"158", "عصر بخیر",
       "the greeting is that same function's, picked from the device clock's hour",
       ~r/^(صبح|ظهر|عصر) بخیر$/u},
      {"55", "عصر بخیر",
       "the greeting is picked from the device clock's hour by that same function, on " <>
         "`Kati.Screens.Home.today/0`'s thresholds. Which of the three it is belongs there; " <>
         "restating the hours here would only make this fail when the product changed its " <>
         "mind about evening", ~r/^(صبح|ظهر|عصر) بخیر$/u},
      {"56", "یکشنبه ۲۵ مرداد · ۵ مورد",
       "the Persian Schedule's subtitle is the selected day and the number of rows on it, " <>
         "and the selected day starts on the device's today",
       ~r/^#{word} #{fa_day} #{word} · \p{N}+ مورد$/u},
      # 139 is screen 01 rendered with nothing stored, so it prints the same two
      # clock values 01 does, from the same function. Both entries are 01's,
      # one screen over — see those for the argument. Restating the greeting's
      # hour thresholds here would only make this fail when the product changed
      # its mind about evening.
      {"139", "sunday · 16 august",
       "Home's eyebrow is `Kati.Screens.Home.today/0` over `Kati.Time.now/0`, and 139 is " <>
         "that screen with an empty database rather than a second implementation",
       ~r/^\p{L}+ · #{day} \p{L}+$/u},
      {"139", "good evening",
       "the greeting is picked from the device clock's hour by that same function; which " <>
         "of the three it is belongs to `Kati.Screens.Home.today/0`",
       ~r/^good (morning|afternoon|evening)$/},
      # 128's status card in the state no empty install is in. The pair that
      # 24 and 62 carry for the same ledger, on the page their Export row
      # links to — and unlike those two, this branch is not merely excused:
      # `Kati.ScreenBackupTest` seeds `Mob.State` and asserts the whole card.
      {"128", "14 aug",
       "the value line is `Kati.Screens.Backup.date_text/1` over " <>
         "`Kati.Screens.Settings.last_backup/0`, which is `nil` until a Save As completes. " <>
         "The resting state is the word `Never`, which `Kati.Screens.Backup`'s moduledoc " <>
         "argues is the truth a fresh install should tell rather than the board's frozen " <>
         "date. Both branches are asserted in `Kati.ScreenBackupTest`",
       ~r/^(\d{1,2} \p{L}{3}|never)$/u},
      {"128", "2 weeks ago · 214 mb",
       "the caption is `Kati.Screens.Backup.caption/1` — `Kati.Screens.UpNext.age/1` and " <>
         "the byte ledger, neither of which an empty `Mob.State` has. The resting caption " <>
         "is `STILL ONLY ON THIS PHONE`, and the size half drops out on its own when only " <>
         "the date was ever recorded",
       ~r/^(today|yesterday|\d+ (days|weeks|months|years) ago|1 (week|month|year) ago)( · \d+ [km]b)?$|^still only on this phone$/},
      # 131 is 128 in the dark colourway and reads the same ledger through the
      # same two functions, so its pair is 128's pair.
      {"131", "14 aug",
       "`Kati.Screens.BackupDark.last_backup_date/1` is `Kati.Screens.Backup.date_text/1` " <>
         "over the ledger, and `Never` until a Save As completes — 128's entry above. Both " <>
         "branches are asserted in `Kati.BackupRestoreRealTest`",
       ~r/^(\d{1,2} \p{L}{3}|never)$/u},
      {"131", "2 weeks ago · 214 mb",
       "`Kati.Screens.BackupDark.last_backup_meta/1` is `Kati.Screens.Backup.caption/1` — " <>
         "128's entry above, with the same resting sentence",
       ~r/^(today|yesterday|\d+ (days|weeks|months|years) ago|1 (week|month|year) ago)( · \d+ [km]b)?$|^still only on this phone$/},
      # 133 is 128 at 235%, with the caption broken onto lines of its own and a
      # status line 128 does not draw. Same ledger, same two branches.
      {"133", "14 aug",
       "the date line is `Kati.Screens.Backup.date_text/1` over the ledger, or `Never` — " <>
         "128's entry above", ~r/^(\d{1,2} \p{L}{3}|never)$/u},
      {"133", "2 weeks ago",
       "the age line is `Kati.Screens.UpNext.age/1` over the ledger, or 128's resting " <>
         "`STILL ONLY ON THIS PHONE`",
       ~r/^(today|yesterday|\d+ (days|weeks|months|years) ago|1 (week|month|year) ago|still only on this phone)$/},
      {"133", "214 mb",
       "the size line is the byte ledger through `Kati.Screens.Backup.format_size/1`, and " <>
         "is not drawn at all when nothing measured a size — the age line's resting " <>
         "sentence is what an empty ledger draws in its place",
       ~r/^(\d+ [km]b|still only on this phone)$/},
      {"133", "up to date",
       "the board's *Up to date* is a judgement nothing in `Kati.Backup` can make. The line " <>
         "says what the ledger knows: a file was saved where the reader chose, or none was",
       ~r/^(saved to a file you chose|not backed up yet)$/},
      # 129's merge note is a claim about the DEVICE: it says the device already
      # has data only when `Kati.Backup.occupied/0` finds some, and that the
      # file goes straight in when it finds none. 132 is the same sentence in
      # Persian. The runs are one `Text` after `rich_text/1`, so the pattern is
      # anchored at the start and not the end.
      {"129", "this device already has data, so the file is",
       "the note reads `Kati.Screens.Restore.records_on_device/0`; an empty store takes " <>
         "the other branch. Both are asserted in `Kati.BackupRestoreRealTest`",
       ~r/^(this device already has data, so the file is merged|nothing is stored on this device yet, so the file goes in as it is)/u},
      {"132", "این دستگاه داده دارد، پس فایل با آن", "129's entry, in Persian",
       ~r/^(این دستگاه داده دارد، پس فایل با آن|هنوز چیزی روی این دستگاه ذخیره نشده، پس فایل همان‌طور که هست)/u},
      {"80", "34 mb cached",
       "the row reports this database file's own size, which is the question it exists to " <>
         "answer — how much of the phone is this using. The drawing froze one device's " <>
         "figure; the pattern is the row's contract, a whole number of megabytes or the " <>
         "sentence a cache with nothing in it says", ~r/^(\d+ mb cached|nothing cached yet)$/u},
      {"80", "oldest entry 2 months",
       "the age of the oldest cache row, read off `fetched_at`. Same shape as above: the " <>
         "drawing froze one device's answer, and the alternation is what the row can say — " <>
         "an age in the drawing's own units, or that there is nothing to refresh",
       ~r/^(oldest entry (today|\d+ (day|days|month|months))|nothing to refresh)$/u},
      {"94", "🇰🇭",
       "the drawing pairs Cambodia's flag with the Netherlands. `Kati.Services.flag/1` " <>
         "derives the emoji from the ISO country code, so the row draws the Dutch flag and " <>
         "cannot draw the wrong one for any country — reproducing the slip to satisfy this " <>
         "sweep would be shipping a wrong flag to keep a test quiet", ~r/^🇳🇱$/u},
      # 115's direction note. Same shape as 94's flag directly above: the board
      # says *…و ستون امروز در سمت راست است* — today's column is on the right —
      # and its own bars put the ink one at the left, because
      # `Kati.Screens.Weight.bars/0` returns them oldest-first and an `rtl` row
      # lays the first child out at the right edge. `Kati.Screens.HealthFa`'s
      # moduledoc carries the full argument. The pattern insists on چپ rather
      # than accepting either word, so a revert to the board's راست fails here.
      {"115",
       "نمودار از راست به چپ خوانده می‌شود و ستون امروز در سمت راست است. " <>
         "اعداد وزن در dm mono با ارقام فارسی و جداکننده اعشار",
       "the board's own chart contradicts this sentence: the ink bar is the last child of " <>
         "an `rtl` row and lands at the left, and the axis prints امروز under it. A note " <>
         "pointing at the wrong end of the chart is wrong to everyone who reads the screen, " <>
         "where the DM Mono clause in the same sentence is a claim about a font subset that " <>
         "no reader can check — so that half is reproduced and this half is corrected",
       ~r/^نمودار از راست به چپ .+ ستون امروز در سمت چپ است\./u},
      # 46's third swap filter and 49's Auto-switch row — both retired under
      # #71, and both the same shape as 94's flag directly above: the board
      # promises something the app cannot do, and reproducing the promise to
      # keep a sweep quiet would be shipping the promise.
      #
      # *In my fridge* needs a pantry — stock, depletion, expiry — and Kati has
      # none. `Kati.Meals.ShoppingListItem` records the finding from the other
      # side. *Recently eaten* replaces it and is the same kind of thing the
      # other two filters are: something the app already knows, from
      # `Kati.Meals.MealLog`.
      {"46", "in my fridge",
       "a pantry is a whole feature with its own maintenance burden, and one that is 60 per " <>
         "cent accurate is worse than none — the swap tab would quietly stop offering meals " <>
         "you could cook. The rule the filter row is held to is that a filter is only offered " <>
         "if the app can apply it", ~r/^recently eaten$/},

      # *Travel week when a trip is on the calendar* needs a trip, and there is
      # no travel entity, no location state, and the calendar's own "follows
      # travel" is separately unresolved.
      {"49", "auto-switch",
       "a boolean pointing at a concept the schema cannot express is a column that can only " <>
         "ever be false. The scheduled switch carries the same intent in a date the app holds " <>
         "— and the design already draws that shape elsewhere, as *switch takes effect next " <>
         "Monday*", ~r/^switch on a date$/},
      {"49", "travel week when a trip is on the calendar",
       "the sub-line of the retired row above", ~r/^travel week takes effect next monday$/},
      # 50's and 120's QR caption, and 51's three notification buttons with
      # their footnote — the last two of #71's five, and both the flag's kind:
      # the board promises what the platform cannot deliver.
      #
      # A QR holds a few kilobytes and *Cutting v3* is 35 slots with their
      # recipes. `35 MEALS` is a payload the format cannot carry, and a QR that
      # silently fails on a big plan is worse than one that never offered — so
      # it carries the plan's shape and settings, and says so on its face.
      # `Kati.Meals.SampleShare.qr_scope/0` has the argument.
      {"50", "kati://plan/cutting-v3 · 35 meals",
       "the code carries the plan's skeleton — name, slot labels, repeat rule, reminder " <>
         "settings — not the 35 recipes behind them, because they do not fit. The " <>
         "whole-library path is the file export and screen 128's backup, where a big payload " <>
         "has no size limit worth worrying about",
       ~r/^kati:\/\/plan\/cutting-v3 · settings only$/},
      {"120", "kati://plan/cutting-v3 · 35 meals",
       "screen 120 draws the same code from the receiving side",
       ~r/^kati:\/\/plan\/cutting-v3 · settings only$/},

      # Mob supports no notification actions on either platform. Reaching them
      # means patching the host bridge permanently, for three buttons — and
      # #22's retirement ritual exists for exactly this. The notification keeps
      # its place and says what it says; tapping it opens the meal, where the
      # three actions already exist and always have.
      {"51", "eaten",
       "Mob has no notification actions on either platform, so a drawn Eaten button is a " <>
         "button that cannot be pressed. The footnote below it claimed *no need to open the " <>
         "app*, which the platform cannot keep", ~r/^tap it to open tonight's meal/},
      {"51", "snooze", "the third of the same three buttons", ~r/^tap it to open tonight's meal/},
      {"51", "tick it straight from the notification — no need to open the app",
       "the claim the three buttons were the evidence for. It is replaced by what is true: " <>
         "tapping opens the meal, and Kati says plainly that it cannot put buttons on a " <>
         "notification",
       ~r/^tap it to open tonight's meal — kati cannot put buttons on a notification$/},
      {"111", "16 august, 07:42",
       "the sheet's `Today` row is `Kati.Screens.LogWeight.taken_line/0`, which formats " <>
         "`Kati.Time.now/0`. The drawing froze one device's minute; what the row promises is " <>
         "the day and the time it is being logged at", ~r/^#{day} \p{L}+, \d{2}:\d{2}$/u},
      # Screen 82's three, the Persian mirror of screen 80's. Same values, same
      # reasons: a pairing code for a provider Kati has no client for, the
      # database file's own size, and the age of its oldest row.
      {"82", "۴kq9۲",
       "the Persian mirror of 80's pairing code, which is stated because nothing in Kati " <>
         "talks to ListenBrainz yet", ~r/^\p{N}?[\p{L}\p{N}]+$/u},
      {"82", "۳۴ مگابایت",
       "the database file's own size, in Persian digits — the mirror of 80's `34 mb cached`",
       ~r/^(\p{N}+ مگابایت|هنوز چیزی ذخیره نشده)$/u},
      {"82", "۲ ماه قدیمی‌ترین",
       "the age of the oldest cache row, in Persian — the mirror of 80's `oldest entry 2 months`",
       ~r/^(.*قدیمی‌ترین|چیزی برای تازه‌سازی نیست)$/u},
      {"24", "last backup 14 aug",
       "the drawing froze a date; the Export row now reports " <>
         "`Kati.Screens.Settings.last_backup/0`, which is `nil` until something completes a " <>
         "Save As. The alternation is the screen's whole contract at this slot — a date in " <>
         "the drawing's own day-and-short-month form, or the absence — and in a test it is " <>
         "always the second branch, because `Mob.ScreenCase` starts `Mob.State` empty. See " <>
         "`Kati.SettingsBackupLineTest` for the branch this cannot reach",
       ~r/^(last backup \d{1,2} \p{L}{3}|never backed up)$/u},
      {"24", "last backup 14 aug · 214 mb",
       "the Back up row above Export, which printed the drawing's date AND size from " <>
         "`Kati.Settings.Sample` on every phone while Export said the opposite (N19). It " <>
         "reads the same ledger now, plus the byte count `Kati.Screens.Backup.record_bytes/1` " <>
         "stamps on the same Save As, so the size is a third branch: absent when the ledger " <>
         "has a date from before the byte key. `Kati.SettingsBackUpRowTest` reaches the dated " <>
         "branches", ~r/^(last backup \d{1,2} \p{L}{3}( · \d+ [km]b)?|never backed up)$/u},
      {"62", "آخرین پشتیبان ۱۴ مرداد",
       "the Persian mirror of 24's Export row, on the same reading through " <>
         "`Kati.Screens.Settings.last_backup/0`, with the date in Shamsi because that is the " <>
         "calendar this screen is drawn in",
       ~r/^(آخرین پشتیبان \p{N}+ #{word}|هنوز پشتیبانی گرفته نشده)$/u},
      # 05's watcher line. Board 05 froze `last checked 18:02 · every 6h` and
      # board 260's note called both halves *recorded nowhere*; board 314 then
      # built the record, on the page this card's cog opens.
      # `Kati.Screens.Inbox.watcher_line/0` reads the two functions screen 25
      # reads, so a reader who set `Daily` is told daily. In a test it is
      # always `never checked`, because `Mob.ScreenCase` starts `Mob.State`
      # empty; `Kati.ScreenInboxTest` reaches the other branches.
      {"05", "last checked 18:02 · every 6h",
       "when a check last completed and how often one is asked for, which board 05 froze at " <>
         "one device's evening and `Kati.Screens.Inbox.watcher_line/0` now reads from " <>
         "`Kati.Settings.Watcher` — the same store screen 25 writes",
       ~r/^(never checked|checking now|checked just now|checked \d+ (minute|hour|day)s? ago) · (hourly|every 6h|daily)$/u}
    ]
  end

  defp exempt?(number, literal) do
    Enum.any?(device_values(), fn {n, l, _reason, _pattern} -> n == number and l == literal end)
  end

  # ── Rendering ───────────────────────────────────────────────────────────────

  # Every screen, rendered once, with its drawing beside it. A screen that fails
  # to render stops this file with one failure rather than forty — that failure
  # belongs to `Kati.ScreenRenderSweepTest`, and repeating its output here would
  # bury the findings this file is for.
  #
  # Memoised in `:persistent_term` for the same reason
  # `Kati.ScreenSweep.drawn_taps/1` is: six tests here read the same 62 trees,
  # each ExUnit test runs in its own process, and `Mob.ScreenCase` restarts
  # `Mob.State` around each one — so a cache in the process dictionary or in ETS
  # would die between the tests that share the work. Rendering once also pins
  # the clock, which three of the allow-list's patterns are read against.
  defp render_all do
    key = {__MODULE__, :render_all}

    case :persistent_term.get(key, :miss) do
      :miss ->
        # Inside an empty store, and this file did not used to be.
        #
        # It renders every screen once and memoises the trees, and it rendered
        # them against whatever the database happened to hold at that moment.
        # That was harmless while every screen answered an empty store with a
        # Sample module. It stopped being harmless as screens moved onto real
        # reads: a row left behind by another file — this suite shares one
        # connection and cleans up per test rather than rolling back — makes a
        # screen draw the reader's data instead of its board, and the
        # comparison fails on a literal that is only missing because somebody
        # else's fixture was still there. Twice on 6 September, both times on a
        # screen that had just started reading the store, and neither
        # reproducible.
        #
        # The state a drawing is a drawing OF is an empty device plus whatever
        # `drawn_state/0` installs, which is exactly what this gives it.
        screens = in_empty_store(&do_render_all/0)
        :persistent_term.put(key, screens)
        screens

      screens ->
        screens
    end
  end

  # One locale switch per screen rather than per literal: `Kati.Locale` lives in
  # `Mob.State`, which is DETS, so each switch is a `GenServer.call` and a disk
  # write (see `Kati.ScreenSweep.with_locale/2`).
  # `Kati.ScreenParamsSweepTest`'s own, for its own reason: emptied inside a
  # transaction that is always rolled back, so nothing this file does reaches
  # the next one.
  defp in_empty_store(fun) do
    {:error, {:rolled_back, result}} =
      Kati.Repo.transaction(fn ->
        Kati.Repo.query!("PRAGMA defer_foreign_keys = ON", [])
        Enum.each(app_tables(), &Kati.Repo.query!("DELETE FROM " <> &1, []))
        Kati.Repo.rollback({:rolled_back, fun.()})
      end)

    result
  end

  # Ecto's own ledger and the table Mob keeps screen state in are not the app's
  # data and emptying them would be emptying the harness.
  @not_data ~w(schema_migrations mob_screen_states)

  defp app_tables do
    %{rows: rows} = Kati.Repo.query!("SELECT name FROM sqlite_master WHERE type = 'table'", [])

    for [name] <- rows,
        name not in @not_data,
        not String.starts_with?(name, "sqlite_"),
        do: name
  end

  defp do_render_all do
    for {number, _label, module, _kind} <- @registry do
      locale = if number in @fa_screens, do: :fa, else: :en
      state = Map.get(drawn_states(), number, & &1)

      case ScreenSweep.with_locale(locale, fn -> render_in(module, state) end) do
        {:ok, _socket, tree} ->
          texts = DesignLiterals.rendered(tree)

          %{
            number: number,
            module: module,
            tree: tree,
            texts: texts,
            haystacks: DesignLiterals.haystacks(texts),
            design: DesignLiterals.read!(number)
          }

        {:error, message} ->
          flunk("screen #{number} (#{inspect(module)}) does not render:\n  #{message}")
      end
    end
  end

  # ── The four screens whose board is only half their story ───────────────────

  # `{screen number, module, assigns -> assigns}`. The function is applied
  # between `mount/3` and `render/1` and puts the screen in the state its board
  # was captured in. Every other screen renders straight off its mount, which is
  # what `Kati.ScreenSweep.render/1` does and what this file did for all 152.
  #
  # A function rather than an attribute for the reason `device_values/0` is one:
  # an attribute cannot hold an anonymous function, and a state is a change to a
  # map rather than a value.
  #
  # See the moduledoc for why these four need it. What each entry replaces is
  # the assign the screen's own read fills, and what it replaces it with is the
  # screen's own transcription of the board — `drawn_rows/0`, `drawn_titles/0`,
  # `Kati.Stats.Sample`. Those functions are the same ones these screens fell
  # back to before #91: still public, still documented as the board's
  # transcription, and now reachable from a test rather than from a person's
  # phone. **The tree compared here is therefore the tree this file compared
  # before**, node for node. What changed is that the state is asked for rather
  # than arrived at — which also makes these four independent of whatever rows
  # the rest of the suite has left in the shared database, where before they
  # were whichever way `--seed` happened to order the modules.
  #
  # ## Why not rows in the store
  #
  # Rows were the first shape tried and they cannot answer this question for two
  # of the four:
  #
  #   * board 02's sub-lines are `Habit · 12-day streak` and `£8.99`, and
  #     `Kati.Calendars.Today.meta/2` composes a row's sub-line out of an event's
  #     location and its kind label. The only way a stored event renders those
  #     two strings is to type them into its `location` — inventing data to
  #     quiet a sweep, which is the class of thing #91 is about.
  #   * board 07's `312h 40m`, `84 Films`, `19 Series` and `4.1 Avg ★` are 103
  #     titles' worth of arithmetic, and its `Where the hours went` bars are
  #     `Kati.Stats.Sample`'s on every device — `Kati.Media.CachedTitle.genres`
  #     is one free-text column, and `Kati.Screens.Stats`'s moduledoc records
  #     that as a debt rather than deriving hours from it.
  #
  # The read those rows would have exercised is not left unasked. Each of the
  # four has its own suite that writes real rows and asserts the counted page
  # comes back — `Kati.ScreenStatsEmptyTest`'s *comes back whole*,
  # `Kati.ScreenCalendarEmptyStateTest`'s *one appointment on today*,
  # `Kati.ScreenLibraryEmptyTest`'s *a shelf with one row on it*,
  # `Kati.ScreenHomeEmptyStateTest`'s *one tracked title is enough* — and
  # `Kati.ScreenEmptyDatabaseTest` is what stops this list becoming a way to keep
  # the fallback, by asserting against a database it emptied itself that all four
  # read `[]` or `nil` and NOT their drawn value.
  defp drawn_state do
    [
      # Board 156 is screen 154 in the mirror, and 154 IS the mirror now —
      # mishka-group/kati#103's first fold. The board is drawn with **Series**
      # chosen, which matters here rather than being a detail of the capture:
      # `episodes/1` answers a bare Spacer under `:movie`, so the whole episode
      # band — its label and the note under it — does not exist in the state
      # the screen opens in. 154's own board draws Film and is compared at
      # rest; this is the same module in the other script and the other kind.
      {"156", Kati.Screens.AddByHand, &Map.put(&1, :kind, :tv)},
      # Home is now five reads and a boolean, so this entry installs the board's
      # own values into all five rather than flipping the flag over a page of
      # literals. Every one of them used to be written out inside `content/1`
      # and drew on a device whatever the store held — the hero's `3 new
      # episodes`, two half-watched cards, `United Kingdom · 3 subscribed`,
      # `Dinner 19:30`, and `rest_of_today/1`'s `[]` clause substituting
      # `drawn_rows/0` for a day nobody had told Kati about.
      #
      # So the comparison against `test/design/screens/01.html` is unchanged
      # and is now a comparison of the DRAWING against the drawing: each
      # `drawn_*` function is the transcription the board was captured from, and
      # `Kati.ScreenEmptyDatabaseTest`'s `empties/0` holds the other half — that
      # a device answers with none of them.
      {"01", Kati.Screens.Home,
       &Map.merge(&1, %{
         nothing_kept: false,
         hero: Kati.Screens.Home.drawn_hero(),
         continue: Kati.Screens.Home.drawn_continue_watching(),
         services: Kati.Screens.Home.drawn_services(),
         tiles: Kati.Screens.Home.drawn_tiles(),
         timeline: Kati.Screens.Home.drawn_rows()
       })},
      # 12 is drawn with three lists on it, which is a state a reader reaches
      # rather than the one the screen opens in: a device with no lists draws
      # `made/2`'s own card now, because board 12 has no drawn empty state to
      # fall back to and three lists nobody made is #75's defect.
      # `Kati.ScreenEmptyDatabaseTest`'s
      # `@empty_boards` holds that half.
      # 05 is drawn with a watcher count and two sections of releases, and every
      # one of those belongs to a reader who follows something. A device that
      # follows nothing draws board 260 instead — two cards and a way in —
      # because the alternative was `drawn_inbox/0` on a fresh install: the
      # drawing's three coming-up rows on the one page whose job is to say what
      # is new. `Kati.ScreenEmptyDatabaseTest`'s `@no_empty_board` holds that
      # half; this puts the screen in the state its own board was captured in.
      {"05", Kati.Screens.Inbox, &Map.put(&1, :inbox, Kati.Test.DrawnBoards.inbox())},
      {"12", Kati.Screens.Lists,
       &Map.put(&1, :lists, %{Kati.Screens.Lists.Sample.lists() | kept: Kati.Lists.Shelf.kept()})},
      # 10 is drawn with a hero and four ready rows, which is a queue a reader
      # builds by watching something rather than the one the screen opens in:
      # a device with nothing on the go draws `empty/0`'s own card now, the
      # same honest-empty move #75/#106 made for 92 and 12.
      # `Kati.ScreenEmptyDatabaseTest`'s `empties/0` holds that half; this puts
      # the screen in the state its own board was captured in.
      {"10", Kati.Screens.UpNext, &Map.put(&1, :queue, Kati.Screens.UpNext.Sample.queue())},
      # 04 draws its own empty page now, so the board's own series has to be
      # installed to compare the frame against .scratch/design/audit/04.png.
      # `drawn_series/0` exists for this and for nothing else.
      {"04", Kati.Screens.Series, &Map.put(&1, :series, Kati.Test.ShowBoards.series())},
      # 58 is the same screen under `:fa`, and it registers separately, so it
      # needs the same install. `drawn_series/0` builds its season headings
      # through `gettext/1`, so calling it here answers in whichever locale the
      # comparison is running.
      {"58", Kati.Screens.Series, &Map.put(&1, :series, Kati.Test.ShowBoards.series())},
      # 08, same as 04: the board still gets compared against its capture.
      {"08", Kati.Screens.Film, &Map.put(&1, :film, Kati.Test.ShowBoards.film())},
      # 149, same as 04 and 08: the sheet answers `empty_sheet/0` over no row
      # now, so the board's own show has to be installed to compare the frame
      # against its capture.
      {"149", Kati.Screens.DropSheet, &Map.put(&1, :sheet, Kati.DesignLiterals.drop_board())},
      # 98, 99, 101 and 103 all draw board 98's card and reach the same read.
      # A year with nothing counted is the honest answer now, so the board's own
      # card is installed to compare the four frames against their captures.
      # 15 draws nothing logged yet on an empty store, so the board's own seven
      # rows have to be installed to compare the frame against its capture.
      {"15", Kati.Screens.Activity, &Map.put(&1, :log, Kati.Screens.Activity.drawn())},
      # 33 answers its own empty sheet over an unlogged film now, so the
      # board's own watch — Blue Hour's 8, its review, its spoiler flag, its
      # three context rows and its three tags — is installed here to compare
      # the frame against .scratch/design/audit/33.png.
      {"33", Kati.Screens.Rating, &Map.put(&1, :watch, Kati.DesignLiterals.rating_board())},
      # 144 answers `empty_sheet/0` over a store with no episode logged now
      # (N52-B), so the board's own episode is installed to compare the frame.
      {"144", Kati.Screens.RateEpisode,
       &Map.put(&1, :sheet, Kati.DesignLiterals.rate_episode_board())},
      # 37 and 141 answer their own empty state over a push naming no file now,
      # so each board's own job is installed here to compare the frame.
      {"37", Kati.Screens.Import, &Map.put(&1, :job, Kati.Import.Sample.job(:trakt))},
      {"141", Kati.Screens.ImportRecognised, &Map.put(&1, :job, Kati.Import.Sample.recognised())},
      # 11 answers an empty feed now, so the board's own is installed here.
      {"11", Kati.Screens.Discover,
       &Map.put(&1, :feed, Kati.DesignLiterals.discover_board_feed())},
      # 34 answers an empty season now, so the board's own goes in here.
      {"34", Kati.Screens.Season, &Map.put(&1, :season, Kati.Test.ShowBoards.season())},
      # N52-A: 143 reads the reader's own season now, so the board's six rows
      # go in here. Its specimen bands, hint card and gesture memo are retired
      # in design_literals.exs.
      {"143", Kati.Screens.EpisodeRatings,
       &Map.put(&1, :season, Kati.Test.ShowBoards.episode_ratings())},
      # 153 is one show's numbering and a bare mount names no show, so the
      # board's own state — an anime inheriting Absolute, compared at E32 —
      # is installed as the facts `NumberingScheme.facts/1` would read.
      {"153", Kati.Screens.NumberingScheme,
       &Map.put(&1, :numbering, %{
         tracked_id: nil,
         name: "",
         scheme: :absolute,
         default: :absolute,
         chosen?: false,
         anime?: true,
         example: %{absolute: 32, season: 2, episode: 6}
       })},
      # 13 answers an empty window now, so the board's own evening goes here.
      {"13", Kati.Screens.WhatFits,
       &Map.put(&1, :tonight, Kati.Screens.WhatFits.Sample.tonight())},
      # 36 reads its own unavailable state now, so the board goes in here.
      {"36", Kati.Screens.AutoDetect, &Map.put(&1, :detect, Kati.DesignLiterals.detect_board())},
      # 25's banner counts zero now, so the board's own two lines are installed
      # to compare the frame. Only the banner — every other band on 25 reads
      # the store, and the store's defaults are the board's switch states.
      {"25", Kati.Screens.ReleaseWatcher,
       &Map.update!(&1, :watcher, fn w ->
         Map.put(w, :banner, %{Kati.DesignLiterals.watcher_board_banner() | on: w.banner.on})
       end)},
      {"98", Kati.Screens.YearShare, &Map.put(&1, :share, Kati.Screens.YearShare.drawn_share())},
      {"99", Kati.Screens.YearShareBooks,
       &Map.put(&1, :share, Kati.Screens.YearShare.drawn_share())},
      {"101", Kati.Screens.YearCardsStates,
       &Map.put(&1, :share, Kati.Screens.YearShare.drawn_share())},
      {"103", Kati.Screens.YearShare, &Map.put(&1, :share, Kati.Screens.YearShare.drawn_share())},
      # 35 answers its own empty page over no show, so the board's own title has
      # to be installed to compare the frame. The two flags stay as the empty
      # page has them — both bands are the drawing's and this keeps them drawn.
      {"35", Kati.Screens.SeriesSettings,
       &Map.put(&1, :show, Kati.Test.ShowBoards.series_settings())},
      # 09 draws an empty day on an empty store now, so the board's own timed
      # items have to be installed to compare the frame. N51: the drawn-only
      # furniture (the all-day band, the merged renewals row, the 14-item
      # headline) is gone with `Kati.Calendar.SampleDay`, and its literals are
      # retired in design_literals.exs.
      {"09", Kati.Screens.Day, &Map.put(&1, :occurrences, Kati.Test.HeavyDay.occurrences())},
      # 31 draws `missing/0` for a push naming no stored event (N51), so the
      # board's own event has to be installed to compare the frame.
      {"31", Kati.Screens.EventDetail, &Map.put(&1, :event, Kati.DesignLiterals.event_board())},
      # 146, same: the grid draws the reader's own shelf and answers `[]` when
      # there is none, so the board's own nine tiles have to be installed to
      # compare the frame — header counts included, since they are composed
      # from the list rather than written into it.
      {"146", Kati.Screens.ShelfSelection,
       fn assigns ->
         titles =
           Enum.map(Kati.Library.Sample.selection_shelf(), fn t ->
             t
             |> Map.put_new(:status, if(t[:done?], do: :finished, else: :watching))
             |> Map.put_new(:kind, :series)
           end)

         selected = titles |> Enum.filter(& &1.selected?) |> Enum.map(& &1.id) |> MapSet.new()
         Map.merge(assigns, %{titles: titles, selected: selected})
       end},
      # 152's Marram card is one worked example of a real, per-reader list
      # that is empty on a device with no anime tracked. `Kati.Media.
      # AnimeSample.misclassified/0` is what board 152 was captured with.
      {"152", Kati.Screens.AnimeFilter,
       &Map.update!(&1, :anime, fn a ->
         Map.put(a, :misclassified, Kati.Media.AnimeSample.misclassified())
       end)},
      # 167 is drawn with a queue on the go, the same state screen 10 itself
      # is compared against — its own opening/0 assigns every key at the top
      # level rather than nesting them, so the override merges the same way.
      {"167", Kati.Screens.UpNextFilters,
       &Map.merge(&1, Map.new(Kati.Screens.UpNextFilters.drawn_opening_for_test()))},
      # 145 is drawn with a shelf on it, but not the same shelf its board's
      # own facets: nil branch draws: that branch is gone from a real device
      # entirely now (see opening/0), so this reproduces the board's genre
      # and decade literals through the REAL per-shelf path instead —
      # facet_row/2 and decade_facets/2, fed shaped data rather than the
      # board's own fixed atoms. Rating, service and status chips have no
      # such path (shelf_filters.ex's own comments: ratings are "not
      # offered", services are dropped for having no resource) and are
      # retired in design_literals.exs instead.
      {"145", Kati.Screens.ShelfFilters,
       &Map.merge(&1, %{
         facets: [{"Drama", 41}, {"Anime", 12}, {"Documentary", 8}, {"Comedy", 0}],
         decades: [{2020, 24}, {2010, 38}, {2000, 11}]
       })},
      # 154 is drawn with Series chosen, and its own caption says why: the
      # episode-count field is only visible for a series. Board 155 states the
      # screen's actual default — "Resting — empty, Film, nothing assumed" — so
      # the board and the load disagree on purpose and this is the seam.
      {"154", Kati.Screens.AddByHand,
       &(&1
         |> Map.put(:kind, :tv)
         |> Map.put(:title, "The Long Hollow")
         |> Map.put(:year, "2024")
         |> Map.put(:episodes, "7"))},
      # 157 is 154 in the dark colourway, drawn in the same state and for the
      # same reason. It used to LOAD these values, so *Add to library* wrote a
      # series nobody had typed into the reader's real library.
      # A captured frame belongs here, not in a
      # `load/1`.
      {"157", Kati.Screens.AddByHandDark,
       &(&1
         |> Map.put(:kind, :tv)
         |> Map.put(:title, "The Long Hollow")
         |> Map.put(:year, "2024")
         |> Map.put(:episodes, "7"))},
      # 19 is drawn mid-query and its whole subject is one query matched four
      # ways, so its state is a result set rather than a row: `drawn_results/0`
      # is the transcription board 19 was read from, and a device gets
      # `Kati.Search.Query.run/1`. The recent shelf rides on it, because the
      # drawing pre-chunks that shelf into the rows its `flex-wrap` produces
      # and a device's own history goes through `chunk/1` instead.
      {"19", Kati.Screens.Search,
       &(&1
         |> Map.put(:results, Kati.Screens.Search.drawn_results())
         |> Map.put(:query, "hollow")
         |> Map.put(:history, []))},
      # Board 90 is the same screen read under `:fa` since
      # mishka-group/kati#103, so it is the same state — the transcription, in
      # the other script. The query is `drawn_results/0`'s own rather than a
      # second literal: `gettext("hollow")` is «گودال» and typing the English
      # word into a Persian render would be a field disagreeing with the hits
      # under it.
      {"90", Kati.Screens.Search,
       &(&1
         |> Map.put(:results, Kati.Screens.Search.drawn_results())
         |> Map.put(:query, Kati.Screens.Search.drawn_results().query)
         |> Map.put(:history, []))},
      # 86 is the idle page and its shelf is this reader's search history —
      # empty on a fresh install, which board 87 words rather than omits. The
      # five queries are 86's own, and never translated: *they are your words*,
      # in screen 88's row.
      {"86", Kati.Screens.SearchIdle,
       &Map.put(&1, :history, Kati.Screens.SearchIdle.drawn_recent())},
      # 14's back pill was drawn reading `Library`, because the board was
      # captured as an arrival from the shelf. In the app the only door into
      # screen 14 is the series page's *Show details*, so `mount/3` defaults
      # the pill to `Series` and takes `Library` from a push that says so —
      # which is what this entry is. The drawing is still the drawing; what it
      # is a drawing OF is one particular arrival.
      # The series joins the back pill it already set: 14 answers an empty page
      # with nothing stored now, so the board's own has to be installed to
      # compare the frame against its capture.
      {"14", Kati.Screens.SeriesMeta,
       &(&1
         |> Map.put(:back, "Library")
         |> Map.put(:series, Kati.Test.ShowBoards.series_meta()))},
      # 23's pill reads `Stats` on its board and the only route into the page
      # is screen 92's Money row, so the word and the gesture disagreed.
      # The screen says `My services` now and takes a
      # caller's own word ahead of it — which is what this entry is, the
      # arrival board 23 is a drawing of.
      # And `set_up?` beside the back pill's own param: 23 is drawn with
      # subscriptions on it, which is the state a reader reaches rather than
      # the one the screen opens in on a fresh install — board 96's fourth band
      # is what it opens in now, and
      # `Kati.ScreenEmptyDatabaseTest`'s `@empty_boards` holds that half. The
      # gate is an assign so a captured frame can set it without writing a
      # service into the store.
      # The ledger joins the two it already set: 23 answers an empty ledger with
      # nothing subscribed now, so the board's own bill has to be installed to
      # compare the frame against its capture.
      # 18 is drawn mid-typing; its sentence, parse and clash are the board's.
      {"18", Kati.Screens.QuickAdd, &Map.put(&1, :draft, Kati.Screens.QuickAdd.Sample.draft())},
      {"23", Kati.Screens.Subscriptions,
       &(&1
         |> Map.put(:params, %{back: "Stats"})
         |> Map.put(:set_up?, true)
         |> Map.put(:ledger, Kati.Screens.Subscriptions.drawn_ledger()))},
      # 92 is drawn with three subscriptions on it, which is a state a reader
      # reaches by telling Kati about three services. A device that has told it
      # nothing gets board 93 — see `Kati.Screens.MyServices.content/1` and
      # `Kati.ScreenEmptyDatabaseTest`'s `@empty_boards`. This entry is the
      # arrival board 92 is a drawing OF, and it is one assign because the page
      # renders from one map: that is the change the audit asked for
      # in as many words, and the reason it could not be closed before.
      #
      # A chosen country rides with it. The region row says *Not picked yet —
      # Kati assumes this until you choose* over the `"GB"` default
      # `Kati.Services.region/0` answers for a reader who has picked nothing,
      # and board 92 is captured from a reader who has picked one.
      {"92", Kati.Screens.MyServices,
       &(&1
         |> Map.put(:services, Kati.Test.DrawnBoards.services_page())
         |> Map.put(:chosen_region, &1.region))},
      # 97 is 92 in Persian and reads through the same map, so it takes the
      # same arrival. `:on` rides with it: the switches are lit from the
      # subscribed names, and a page whose services came from the drawing must
      # take its switches from there too.
      {"97", Kati.Screens.MyServices,
       fn assigns ->
         drawn = Kati.Test.DrawnBoards.services_page()

         assigns
         |> Map.put(:services, drawn)
         |> Map.put(:chosen_region, assigns.region)
         |> Map.put(:on, MapSet.new(Enum.map(drawn.subscribed, & &1.name)))
       end},
      {"02", Kati.Screens.Calendar, &Map.put(&1, :rows, Kati.Screens.Calendar.drawn_rows())},
      # 56 is the same screen and the same state read under `:fa` since
      # mishka-group/kati#103 folded `Kati.Screens.ScheduleFa` away. One entry,
      # because `drawn_rows/0` composes its five rows through `Kati.Locale` —
      # the times, the streak count and the renewal's `£8.99` all localise, so
      # there is no second transcription for the two boards to disagree over.
      {"56", Kati.Screens.Calendar,
       &Map.put(
         &1,
         :rows,
         Enum.map(Kati.Screens.Calendar.drawn_rows(), fn row ->
           # The airing group OPEN, which is the state board 56 draws it in:
           # 02 templates its sub-rows and 56 fills them in, so 56 is the board
           # that asks what a member row says. `handle_tap(:toggle_airing, …)`
           # is what a reader presses to reach it.
           if row.shape == :airing, do: Map.put(row, :open?, true), else: row
         end)
       )},
      {"03", Kati.Screens.Library, &Map.merge(&1, drawn_library())},
      # 57 is the same screen and the same state read under `:fa` since
      # mishka-group/kati#103. One entry, because `Kati.Library.Sample.titles/0`
      # is a FUNCTION over `gettext/1` rather than nine frozen strings — board
      # 57's گودال بلند and board 03's The Long Hollow are one msgid.
      {"57", Kati.Screens.Library, &Map.merge(&1, drawn_library())},
      # 28 is screen 01 in dark and its three bands are the same three reads, so
      # its state is 01's with one entry fewer: board 28 has no Watching row and
      # no Sections band. `:moment` is deliberately NOT replaced — the date line
      # and the greeting are pinned to the drawing's evening in `mount/3`
      # itself, because board 28 is a picture of that evening and the pin is
      # what keeps it one; `Kati.Screens.HomeDark`'s moduledoc argues it and
      # `Kati.ScreenDarkWidgetsTest` holds it. `last check 18:02` used to ride on
      # that pin and now rides on `drawn_hero/0`, where the fact it stands for —
      # nothing records when the watcher last swept — can be stated.
      {"28", Kati.Screens.HomeDark,
       &Map.merge(&1, %{
         # Board 315 gave 28 the gate 139 gives 01, so the flag joins the three
         # values for 01's reason: board 28 is a device with something on it.
         # `Kati.ScreenDarkWidgetsTest` holds the other half.
         nothing_kept: false,
         hero: Kati.Screens.HomeDark.drawn_hero(),
         continue: Kati.Screens.HomeDark.Sample.continue(),
         timeline: Kati.Screens.HomeDark.Sample.rest_of_today()
       })},
      # 55 is screen 01 in Persian, and its four bands are four reads. Every
      # value installed here comes out of `Kati.Screens.Home.Sample` — through
      # `drawn_hero/0` and `drawn_tiles/0`, which are that module reshaped into
      # what the render takes — so board 55 is still compared against the
      # transcription it was captured from, node for node. `:moment` stays the
      # device clock, as it always was: 55's two clock literals are exempted in
      # `device_values/0` and have been since the screen was built.
      {"55", Kati.Screens.Home,
       &Map.merge(&1, %{
         # Board 317 gave 55 the gate 139 gives 01, so the flag joins the four
         # values for 01's reason: this is the board's state, and the board is
         # a device with something on it. `Kati.ScreenHomePersianEmptyStateTest`
         # holds the other half — that a device with nothing draws 158.
         nothing_kept: false,
         hero: Kati.Screens.Home.drawn_hero(),
         continue: Kati.Screens.Home.drawn_continue_watching(),
         tiles: Kati.Screens.Home.drawn_tiles(),
         timeline: Kati.Screens.Home.drawn_rows()
       })},
      # 07's four assigns are one keyword list out of `figures/0`, and all four
      # are replaced together — a year with a `grid` from somewhere else would be
      # two different years on one card. `range` is the board's own frozen
      # `Jan – Aug 2026` rather than `Kati.Time.today()`'s: the board froze a
      # device value there, this file has no exemption for it, and reading the
      # clock instead would pass in August and fail in September.
      {"07", Kati.Screens.Stats,
       &Map.merge(&1, %{
         year: Map.put(Kati.Stats.Sample.year(), :rising?, true),
         grid: Kati.Stats.Sample.contributions(),
         week: Kati.Stats.Sample.week(),
         recent: Kati.Screens.Stats.recent(),
         range: Kati.Stats.Sample.year().range
       })},
      # 61 is 07 read under `:fa` since mishka-group/kati#103, so it is the same
      # state in the other script — one entry, not a transcription of one. Every
      # figure in it comes out of `Kati.Stats.Sample`, which composes the
      # boards' numbers through `Kati.Locale` rather than holding two sets of
      # frozen strings; that is what makes ONE fixture answer both headers,
      # `Jan – Aug 2026` and فروردین تا مرداد ۱۴۰۵.
      {"61", Kati.Screens.Stats,
       &Map.merge(&1, %{
         year: Map.put(Kati.Stats.Sample.year(), :rising?, true),
         grid: Kati.Stats.Sample.contributions(),
         week: Kati.Stats.Sample.week(),
         recent: Kati.Screens.Stats.recent(),
         range: Kati.Stats.Sample.year().range
       })},
      # 188 is board 154's seam again. The sheet is drawn resting AND refused —
      # the card at its foot names what is missing and says nothing was
      # written — and a sheet that opened already announcing a failed save
      # would be telling someone their save failed before they pressed
      # anything. So the refusal is the state this puts it in, and
      # `Kati.ScreenEmptyDatabaseTest` compares the resting band.
      # `Kati.Screens.AddMedication.refusal/0` is the same function the tap
      # sets, so the board's sentence and the screen's cannot drift.
      {"188", Kati.Screens.AddMedication,
       &Map.put(&1, :save_error, Kati.Screens.AddMedication.refusal())},
      # 22 is board 22's own four habits and 91-cell field, installed as
      # assigns rather than stored: the page reads `Kati.Habits` now, and a
      # device with nothing kept draws its empty card instead. This is the same
      # tree the file compared before the migration, and
      # `Kati.ScreenEmptyDatabaseTest`'s `empties/0` holds the other half —
      # that no device answers with it.
      # 42 counts the day from `Kati.Meals` now; with no plan it answers an
      # empty day. The board is installed here so the frame is still compared.
      {"42", Kati.Screens.Health, &Kati.Screens.Health.drawn_state/1},
      # 20, 176 and 116 draw honest empty pages when nothing is stored; their
      # boards are installed here so the frames are still compared.
      {"20", Kati.Screens.Books, &Kati.Screens.Books.drawn_state/1},
      {"176", Kati.Screens.Books, &Kati.Screens.Books.drawn_state/1},
      {"116", Kati.Screens.MealLibrary, &Kati.Screens.MealLibrary.drawn_state/1},
      # 104 draws screen 105 when nothing is stored; the board is installed
      # here so the frame is still compared.
      {"104", Kati.Screens.Goals, &Kati.Screens.Goals.drawn_state/1},
      # 105's three counted rows read the shelves; the board's figures are
      # installed here so the frame is still compared.
      {"105", Kati.Screens.GoalsEmpty, &Kati.Screens.GoalsEmpty.drawn_state/1},
      {"108", Kati.Screens.Goals, &Kati.Screens.Goals.drawn_state/1},
      # 43, 44, 47 and 48 draw the import card when there is no plan; their
      # boards are installed here so the frames are still compared.
      {"43", Kati.Screens.MealsToday, &Kati.Screens.MealsToday.drawn_state/1},
      # 59 is 43 under `:fa`, the same page in the other script.
      {"59", Kati.Screens.MealsToday, &Kati.Screens.MealsToday.drawn_state/1},
      {"44", Kati.Screens.MealPlan, &Kati.Screens.MealPlan.drawn_state/1},
      # 60 and 108 are those two pages under `:fa`.
      {"60", Kati.Screens.MealPlan, &Kati.Screens.MealPlan.drawn_state/1},
      {"47", Kati.Screens.Nutrition, &Kati.Screens.Nutrition.drawn_state/1},
      {"48", Kati.Screens.Shopping, &Kati.Screens.Shopping.drawn_state/1},
      # 51's drawn state is a bare map, not an assigns transform, and with no
      # plan the page draws the import card — so the board is installed here.
      {"51", Kati.Screens.MealReminders,
       fn assigns -> Map.put(assigns, :reminders, Kati.Screens.MealReminders.drawn_state()) end},
      {"22", Kati.Screens.Habits, &Kati.Screens.Habits.drawn_state/1},
      # 122's recurring card reads the services somebody pays for now. The board
      # is still compared with itself, by installing the drawing's four — the
      # empty screen is the sentence a reader with none gets, and
      # `Kati.ScreenEmptyDatabaseTest`'s `@empty_boards` holds that half.
      {"122", Kati.Screens.Money, &Kati.Screens.Money.drawn_state/1},
      # 127 is the same page under `:fa` since mishka-group/kati#103, so the
      # same state in the other script — one entry, not a transcription.
      {"127", Kati.Screens.Money, &Kati.Screens.Money.drawn_state/1}
    ]
  end

  defp drawn_states, do: Map.new(drawn_state(), fn {number, _module, fun} -> {number, fun} end)

  # `Kati.ScreenSweep.render/1` with one step inserted between the two calls it
  # makes. `state` is the identity function for every screen but the four in
  # `drawn_state/0`, so 148 of the 152 render exactly as they did — mounted, then
  # rendered from the assigns their own `mount/3` built.
  defp render_in(module, state) do
    with {:ok, socket} <- ScreenSweep.mount(module),
         assigns = state.(socket.assigns),
         {:ok, tree} <-
           ScreenSweep.safely(fn -> module.render(assigns) |> Mob.Composite.expand(self()) end) do
      {:ok, socket, tree}
    end
  end

  # The board's nine titles, and the counts the header and chips read off them.
  defp drawn_library do
    titles = Kati.Test.DrawnBoards.library_titles()
    %{titles: titles, counts: Kati.Screens.Library.counts_of(titles)}
  end
end
