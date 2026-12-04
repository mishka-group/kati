defmodule Kati.UI.SettingsList do
  @moduledoc """
  The grouped list the Settings subtree is built from.

  Screens 24, 25, 32 and 36 are almost entirely one recipe: a `#FBFAF8` card at
  radius 20 with `4px 15px` of padding, holding rows of
  *30x30 icon tile · title (+ secondary line) · trailing control*, separated by
  a `rgba(26,25,23,.07)` hairline that the last row does not get. Between those
  four drawings exactly one number moves — 13pt or 14pt of vertical row padding
  — so that is the only knob `row/4` takes.

  This lives beside the screens rather than inside `Kati.UI` for the reason #44
  gives for Mishka: a shared component earns its place by being used, and this
  one is used five times in one commit. `Kati.Shell` is the precedent for that,
  and it used to carry a second argument that has since gone away: the old grep
  checker had to be aimed at one file, so the convention was to aim it at
  whichever module owned a screen's shared chrome, which for these five is this
  one. `Kati.ScreenDesignLiteralTest` reads the rendered tree and is aimed at
  nothing, so a literal drawn through this module is checked as part of the
  screen that mounts it, wherever the markup lives. Placement is the reuse
  argument now and only that.

  ## What is a component and what is not

  `icon_tile/1` and `disc/1` are `Kati.Components.MishkaThemeIcon`; `hairline/1`
  is `Kati.Components.MishkaSeparator` and `switch/1` is
  `Kati.Components.MishkaSwitch`, both with `render: :box` — see each
  component's docs for why that word is load-bearing; and both pills and
  `note/2` are `Kati.Components.MishkaPill`. Each of those became possible only
  once the component stopped hardcoding something the drawing specifies — a
  number, a primitive, or an alignment — and each call's own doc records which,
  and why its node is the node the markup built.

  ## One departure from the drawing, and it is the bridge's

    * **Dashed borders are solid.** `Modifier.border` takes a width and a
      colour and no `PathEffect`, so `note/2` draws its 1.5pt hairline solid at
      the design's own `rgba(26,25,23,.16)`. The frame reads as a footnote
      either way; the stitching does not survive.

  There used to be a second, and this paragraph replaces it rather than
  softening it, because the old one now reads as an instruction not to try.
  It said the switch had to stay hand-built: that `Kati.Components.MishkaSwitch`
  wraps Mob's `Toggle`, that `Toggle` is Compose's Material `Switch` at
  Material's own 52x32 metrics, and that no prop at any layer reaches a 46x28
  track with a 22pt thumb. Every sentence of that was true of the native
  rendering and still is. It stopped being the whole story when the component
  grew `render: :box`, which draws the control out of a track `Box` and a thumb
  `Box` and so has no metrics of its own to fight. `switch/1` is a component
  call now; its doc carries the proof that the pixels did not move.

  Nothing here carries copy. Every string and every icon name is passed in,
  which is what lets one recipe serve five drawings. It also leaves every
  literal in the screen's own file, and that was the stated reason back when
  the checker grepped that file; since `Kati.ScreenDesignLiteralTest` finds
  those strings in the rendered tree wherever they were written, it is now a
  consequence of the rule rather than a reason for it.
  """
  use Gettext, backend: Kati.Gettext

  import Mob.Sigil

  alias Kati.Theme.Palette

  @doc """
  The row the pushed back pill floats over.

  `Kati.Screens.Pushed` draws the pill as an overlay, so the content has to
  reserve its height and hang the trailing disc opposite it — the same
  arrangement `Kati.Screens.Inbox.mark_all/0` uses for "Mark all". Pass `nil`
  when the drawing puts nothing on the right of the pill.

  **Known gap, recorded rather than hacked around.** The drawing puts the pill
  and the disc in one row; the shared pill is pinned at `padding_top: 54` while
  this row starts at the frame's own 64, so the disc's centre lands about 13pt
  below the pill's. Screen 05 has the same 9pt version of it and is signed off,
  and the fix belongs in `Kati.Screens.Pushed` — one number, once — rather than
  in an `offset_y` repeated on every screen that uses this.
  """
  def chrome(icon, height \\ 44)

  def chrome(nil, height) do
    ~MOB"""
    <Column fill_width={true}>
      <Box fill_width={true} height={height} />
      <Spacer size={16} />
    </Column>
    """
  end

  def chrome(icon, height) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} height={height} align="center">
        <Spacer weight={1.0} />
        {Kati.UI.SettingsList.disc(icon)}
      </Row>
      <Spacer size={16} />
    </Column>
    """
  end

  @doc """
  A 44pt floating disc carrying one symbol.

  Built on `Kati.Components.MishkaThemeIcon` for the same reason `icon_tile/1`
  is — it is a themed container around exactly one icon — and it could not be
  until the container took a `shadow`. That mattered here more than anywhere:
  a disc is *defined* by floating. `variant: :filled` paints a fill and stops,
  which reads as a pale patch on paper rather than as a button above it, so
  without `shadow` this had to stay hand-rolled markup.

  ## Why the pixels do not move

  With children and no `id`, `theme_icon/2` returns

      %{type: :box,
        props: %{width: 44, height: 44, align: :center, corner_radius: 22,
                 background: 0xFFFBFAF8, shadow: Kati.Theme.shadow_button()},
        children: [glyph]}

  which is the node this wrote by hand, key for key. `align: :center` and
  `align="center"` reach the bridge as the same string. Nothing else in the
  component runs: `:filled` has no gradient layer and no border, the id markers
  are skipped without an `id`, and the `icon` shorthand is skipped when children
  are given — which is also why the glyph is passed as a child, since that
  shorthand builds a `Text` with no `font_family` and would typeset the ligature
  name instead of resolving it.

  `Kati.Components.MishkaActionIcon` would have been the other candidate and now
  takes a `shadow` too, but it wraps caller-supplied content in a `Row`. That
  `Row` is layout-neutral and the disc would still render identically; the theme
  icon simply produces the same tree with one node fewer, and keeps this
  file's two containers on one component.

  ## The tap is optional, and `nil` is a real answer

  Ten screens draw this disc and most of them open nothing — see
  `Kati.Screens.ShowPages`, which is where two of them stopped. A disc with
  something to open passes its tag; one without passes nothing and gets the
  same pixels, so a screen cannot half-wire it.
  """
  def disc(icon, on_tap \\ nil) do
    Kati.Components.MishkaThemeIcon.theme_icon(
      %{
        variant: :filled,
        # The card token, not `on_ink`/`fab_glyph`/`on_media` — the other three
        # meanings of `0xFFFBFAF8`. A disc is a surface that floats above the
        # page, so it follows the ground: `#1E1D1B` in dark, like every card.
        color: Kati.Theme.card(Palette.mode()),
        size: 44,
        radius: 22,
        shadow: Kati.Theme.shadow_button(),
        on_tap: on_tap
      },
      [Kati.UI.symbol(icon, size: 21)]
    )
  end

  @doc """
  The 28pt screen title over its subtitle.

  Screen 24 is the one that hangs a disc off this row instead of off the back
  pill's, so `disc` is an option rather than a second function.

  ## Three subtitles, because the drawings draw three

  This helper drew one shape — mono 11 over a 5pt gap — and 40 of the 52 boards
  whose screen calls it draw something else. The three are not drift to be
  averaged away; they sort cleanly, and the sort is legible:

    * `:meta` — **mono 11.5, 6pt gap.** 24 boards, every one of them numbered
      98 or higher. The current design language, and so the default.
    * `:meta_tight` — **mono 11, 5pt gap.** 12 boards, all numbered 54 or
      lower. What this helper used to hardcode, now stated by the screens that
      actually want it.
    * `:name` — **sans 13.5, 5pt gap.** 15 boards in between. Not a smaller
      meta line but a different thing: a person or a subject, not a
      measurement. 66's *Ines Karvel* under *The Salt Almanac* is the case to
      picture — mono uppercase would read as a catalogue number.

  `Kati.ScreenTitleSubtitleTest` pins each screen's choice against its own
  board, so a wrong style is a failure rather than a thing someone notices in a
  screenshot a month later.
  """
  def title(text, sub, disc \\ nil, style \\ :meta)

  def title(text, sub, nil, style) do
    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.SettingsList.title_text(text)}
      {Kati.UI.SettingsList.subtitle(sub, style)}
      <Spacer size={20} />
    </Column>
    """
  end

  def title(text, sub, icon, style) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        <Column weight={1.0}>
          {Kati.UI.SettingsList.title_text(text)}
          {Kati.UI.SettingsList.subtitle(sub, style)}
        </Column>
        <Spacer size={9} />
        {Kati.UI.SettingsList.disc(icon)}
      </Row>
      <Spacer size={20} />
    </Column>
    """
  end

  @doc false
  def title_text(text) do
    ~MOB"""
    <Text
      text={text}
      text_size={28}
      max_font_scale={1.6}
      font_weight="bold"
      text_align="start"
      letter_spacing={Kati.Locale.tracking(-0.03)}
      text_color={:on_surface}
    />
    """
  end

  @doc """
  The line under the title, in one of `title/4`'s three shapes.

  The gap belongs to the subtitle rather than to the title above it because the
  three shapes disagree about it — 6pt under `:meta`, 5 under the other two —
  and a caller that had to remember the spacer as well as the style would get
  one of them wrong.
  """
  @spec subtitle(String.t(), :meta | :meta_tight | :name) :: map()
  # A page with nothing to say under its title says nothing. `text={nil}` is
  # not an empty line: the prop reaches the bridge as the atom and Compose
  # draws the word **nil** under the heading, which is what screen 66 printed
  # under the first book anybody added without an author. Found on a device;
  # `Kati.ScreenNilTextTest` is the sweep that keeps it found.
  def subtitle(nil, _style), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def subtitle(sub, :name) do
    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={5} />
      <Text
        text={sub}
        text_size={13.5}
        text_color={Kati.UI.SettingsList.subtitle_ink()}
        max_lines={1}
      />
    </Column>
    """
  end

  def subtitle(sub, style) do
    {gap, size} = if style == :meta_tight, do: {5, 11}, else: {6, 11.5}

    ~MOB"""
    <Column fill_width={true}>
      <Spacer size={gap} />
      <Text
        text={sub}
        font_family={Kati.Locale.mono_face()}
        text_size={size}
        text_color={Kati.UI.SettingsList.subtitle_ink()}
        max_lines={1}
      />
    </Column>
    """
  end

  @doc """
  An eyebrow whose dash is `#C4BDB3` rather than accent.

  `Kati.UI.eyebrow/2` always draws the orange dash, and orange means new/now.
  These drawings use the grey dash for a section that is a footnote to the one
  above it — About under Data, Write back under Which calendars show — so the
  colour is carrying meaning and cannot be flattened to one helper.
  """
  def eyebrow_muted(label) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="center" padding_left={2} padding_right={2}>
        <Box width={13} height={2} corner_radius={1} background={Palette.rail_idle()} />
        <Spacer size={9} />
        <Text
          text={String.upcase(label)}
          font_family={Kati.Locale.mono_face()}
          text_size={10.5}
          letter_spacing={0.16}
          text_color={Palette.eyebrow()}
        />
      </Row>
      <Spacer size={11} />
    </Column>
    """
  end

  @doc "The grouped card: `#FBFAF8` at radius 20, 4pt top and bottom, 15pt sides."
  def card(rows) do
    # `MishkaCard.card/2`, not the tag: the rows are nodes handed in by the
    # caller, and a tag cannot carry arguments it has never seen. Same reason
    # `MishkaMenu.dropdown/4` is a function — the content is data.
    Kati.Components.MishkaCard.card(
      %{
        background: Kati.Theme.card(Palette.mode()),
        corner_radius: 20,
        shadow: Kati.Theme.shadow_card_soft(),
        padding_left: 15,
        padding_right: 15,
        padding_top: 4,
        padding_bottom: 4
      },
      List.wrap(Kati.UI.SettingsList.last_unruled(rows))
    )
  end

  @doc """
  The card's last row without its hairline, whatever the caller passed.

  A card whose only row kept `rule: true` drew a line under itself with
  nothing below it — screen 80's TMDB card, the Try card on 19 (the owner,
  26 Sep). The last row of a card is never followed by another, so the card
  decides rather than every caller.
  """
  @spec last_unruled(term()) :: term()
  def last_unruled(rows) when is_list(rows) and rows != [] do
    List.update_at(rows, -1, &Kati.UI.SettingsList.unrule/1)
  end

  def last_unruled(rows), do: rows

  @doc false
  def unrule(%{type: :column, children: children} = row)
      when is_list(children) and children != [] do
    case List.last(children) do
      %{props: %{height: 1, fill_width: true, background: _}} ->
        %{row | children: List.replace_at(children, -1, hairline(false))}

      _other ->
        row
    end
  end

  def unrule(row), do: row

  @doc """
  One row: leading · body · trailing, with the hairline unless it is the last.

  `:padding` is 13 or 14 depending on the group — the drawings differ by that
  one point and nothing else. `:rule` is false for the final row.
  """
  def row(leading, body, trailing, opts \\ []) do
    pad = Keyword.get(opts, :padding, 13)
    rule? = Keyword.get(opts, :rule, true)
    # A row that names a screen should open it. Without a tap the whole
    # settings tree is a picture of a settings tree.
    tap = Keyword.get(opts, :on_tap)
    # Board 330 puts `Remove` behind a long press on a list row — the gesture
    # 146 already owns for a shelf tile. `nil` registers nothing, which is what
    # every other caller passes.
    hold = Keyword.get(opts, :on_long_press)

    # `trailing/1` already carries the 12pt gap between the body and the
    # control, so the list item's own trailing gap is zero here — one owner for
    # the number, and every caller that wraps its control keeps working.
    #
    # The list item is the function form: leading, body and trailing are nodes
    # the caller built, which is exactly the data a tag cannot name.
    row =
      Kati.Components.MishkaListRow.list_row(
        %{
          leading: leading,
          trailing: if(trailing == nil, do: nil, else: Kati.UI.SettingsList.trailing(trailing)),
          gap: 13,
          trailing_gap: 0,
          padding_top: pad,
          padding_bottom: pad
        },
        List.wrap(body)
      )

    assigns = %{row: row, tap: tap, hold: hold}

    ~MOB"""
    <Column fill_width={true} on_tap={@tap} on_long_press={@hold}>
      {@row}
      {Kati.UI.SettingsList.hairline(rule?)}
    </Column>
    """
    |> Kati.UI.SettingsList.drop_unset(:on_tap, tap)
    |> Kati.UI.SettingsList.drop_unset(:on_long_press, hold)
  end

  @doc """
  Drop a prop that has no value instead of sending it as `nil`.

  A present-but-nil prop is not the same node as an absent one: a nil
  `on_tap` reaches the bridge as a handle with nothing behind it, and the
  Language screen's *Follows the language* rows drew their icon and their
  hairline and no words at all — every other row of the same list, whose
  controls carry a value, drew fine. Found on the phone, not in a test: the
  render tree is identical either way.
  """
  @spec drop_unset(map(), atom(), term()) :: map()
  def drop_unset(node, _key, value) when not is_nil(value), do: node
  def drop_unset(node, key, _value), do: %{node | props: Map.delete(node.props, key)}

  @doc false
  def trailing(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def trailing(node) do
    ~MOB"""
    <Row align="center">
      <Spacer size={12} />
      {node}
    </Row>
    """
  end

  @doc """
  The `rgba(26,25,23,.07)` rule between two rows.

  `render: :box` is not optional here, and it is the whole reason this can be
  `Kati.Components.MishkaSeparator` at all. The default `:divider` maps to
  Material3's `HorizontalDivider`, which is an antialiased `drawLine`: at this
  device's 2.6875x a 1dp rule gets a 3px canvas and a 2.6875px stroke, so the
  last pixel row lands at ~69% coverage and the hairline comes out 4-5/255
  lighter along one row. `render: :box` swaps the primitive for a filled rect,
  where every row carries the full colour — which is what the drawing specifies
  and what this file drew by hand.

  ## Why the pixels do not move

  `separator(render: :box)` builds

      <Box fill_width={true} height={1} background={0x121A1917}>
        <Spacer size={1} />
      </Box>

  — the same Box, with one child added. The `Spacer` is an iOS workaround
  (`MobBox` drops a Box's `height` unless the Box also has a `width`, so a
  childless bar measures 0pt tall there). On Android the Box's own `height`
  pins it, and a `Spacer` paints nothing at all: `MobSpacer` is a bare
  `Spacer(modifier.size(1.dp))` with no background. So the rule is 1dp tall
  with or without it, and nothing is drawn inside.

  `false` still answers a zero-sized `Spacer` rather than a separator: the last
  row in a card has no rule, and a component whose entire job is to draw a line
  has no way to say "draw nothing".
  """
  def hairline(false), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def hairline(true) do
    Kati.Components.MishkaSeparator.separator(
      color: Palette.hairline(),
      thickness: 1,
      render: :box
    )
  end

  @doc "A row's title, with the design's 11.5pt secondary line under it when there is one."
  def body(title, sub \\ nil, opts \\ [])

  def body(title, nil, _opts) do
    ~MOB"""
    <Text
      text={title}
      text_size={13.5}
      font_weight="semibold"
      text_color={:on_surface}
      max_lines={1}
    />
    """
  end

  def body(title, sub, opts) do
    # ONE LINE IS RIGHT FOR A SETTING AND WRONG FOR AN EXPLANATION.
    #
    # Every settings row in the 127 drawings has a sub-line that fits: `English
    # · فارسی`, `Permissions and storage`, `renews 18 Aug · 41h watched`. So the
    # default is one line and truncation is the correct behaviour — a settings
    # list whose rows grew to three lines each would stop being scannable.
    #
    # The diagnostic (#26) is the exception, and it was caught on device rather
    # than in a test: its rows carry the *reason* a notification did not
    # arrive — "Denied, Kati still arms the alarm and the phone never displays
    # it. Nothing reports the failure." — and a row that truncates that has
    # deleted the only thing on the page worth reading. The screenshot showed
    # `…the phone …` and stopped.
    #
    # `lines:` rather than a second function, so the call site says how many
    # lines this particular sentence needs and every other row keeps its one.
    lines = Keyword.get(opts, :lines, 1)

    # `fallback: true` is board 331's rule for a title the store could not
    # answer: *"Untitled sits in secondary ink so it reads as a fallback rather
    # than a name."* The weight does not change with it — a lighter weight would
    # read as a disabled row rather than as a missing fact.
    ink = if Keyword.get(opts, :fallback, false), do: Palette.sub(), else: :on_surface

    ~MOB"""
    <Column fill_width={true}>
      <Text text={title} text_size={13.5} font_weight="semibold" text_color={ink} max_lines={1} />
      <Spacer size={3} />
      <Text
        text={sub}
        text_size={11.5}
        line_height={Kati.Locale.leading(1.4)}
        text_color={Palette.sub()}
        max_lines={lines}
      />
    </Column>
    """
  end

  @doc "A row title the design greys out — a calendar switched off, an add affordance."
  def body_muted(title) do
    ~MOB"""
    <Text
      text={title}
      text_size={13.5}
      font_weight="semibold"
      text_color={Palette.sub()}
      max_lines={1}
    />
    """
  end

  @doc """
  The 30x30 paper tile every settings row leads with.

  `Kati.Components.MishkaThemeIcon` is documented as "a themed container around
  exactly one icon", which is precisely what this is, so the container is its
  rather than one more hand-rolled `Box`. Every number stays the drawing's:
  30dp square, radius 9, `#EFECE7` paper, glyph at 17 in `#5C574F`.

  `variant: :filled` with an explicit `color`, **not** `variant: :white` — the
  white variant paints the theme's `:surface`, which here is `#FBFAF8`, the
  card. The tile is paper, and the two are three values apart.

  ## Why the glyph is a child rather than the `icon` prop

  The `icon` shorthand builds its own `Text` and that `Text` carries no
  `font_family`, so a Material Symbols **ligature** — `"chevron_right"` — would
  be typeset as the words rather than resolved to the glyph. Handing
  `Kati.UI.symbol/2` in as a child keeps the symbols face, and keeps
  `Kati.Icons.glyph!/1`'s raise for a name outside the shipped subset, which is
  the entire reason that helper exists.

  ## Why the pixels do not move

  With children and no `id`, `theme_icon/2` returns
  `%{type: :box, props: %{width: 30, height: 30, align: :center,
  corner_radius: 9, background: 0xFFEFECE7}, children: [glyph]}` — node for
  node what this wrote by hand. `align: :center` and `align="center"` reach the
  bridge as the same string: `align` is in none of the renderer's token
  whitelists, so an unrecognised atom passes through and `:json.encode/1`
  writes an atom as its own name. Nothing else in the component runs — the
  gradient layer is empty for `:filled`, the id markers are skipped without an
  `id`, and the glyph shorthand is skipped when children are given.
  """
  def icon_tile(name) do
    {ground, glyph} = Kati.UI.SettingsList.icon_tile_ink(Palette.mode())

    Kati.Components.MishkaThemeIcon.theme_icon(
      %{variant: :filled, color: ground, size: 30, radius: 9},
      [Kati.UI.symbol(name, size: 17, color: glyph)]
    )
  end

  @doc """
  The tile's ground and its glyph, per mode.

  Light is `Kati.Theme.paper/1` and `Kati.Theme.Palette.ink_soft/0` — unchanged,
  and deliberately so. `Kati.Theme.PaletteTest` writes the whole light column
  out by hand as a second, independent copy of the palette, so moving a light
  value fails there by name.

  Dark was the same two calls and both were wrong. `Kati.Theme.paper(:dark)` is
  `#121110`, which is the page the card sits on, so the tile was a 30pt square
  of the background — drawn, and invisible. Boards 68, 102 and 131 all draw
  `#2A2826`, which is `Kati.Theme.Palette.placeholder/0`'s dark value exactly.

  The glyph is the one value here that is approximate. All three boards draw
  `#A8A29A`; no token carries it, and `Kati.Theme.Palette.bar_ink/0`'s dark
  `#A29C94` is the closest — six units off on every channel. That trade is
  `chevron/0`'s in reverse and is taken for the same reason: a token six units
  out beats a hex literal the palette cannot account for. It was first made
  locally in `Kati.Screens.BackupDark.format_icon/1`, which this replaces.
  """
  @spec icon_tile_ink(:light | :dark) :: {integer(), integer()}
  def icon_tile_ink(:dark), do: {Palette.placeholder(), Palette.bar_ink()}
  def icon_tile_ink(_light), do: {Kati.Theme.paper(:light), Palette.ink_soft()}

  @doc """
  The mono line under a `title/3`, per mode.

  Light is `Kati.Theme.Palette.muted/0` at `#A9A29A`, which is what boards 24,
  92, 100 and 128 all draw. Dark is NOT `muted/0` — its dark value is `#6A6560`,
  and boards 68, 102 and 131 all draw `#8A837B`, which is
  `Kati.Theme.Palette.sub/0`'s dark value exactly.

  One token reading right in light and wrong in dark is what a mode-blind call
  looks like from the outside: it renders *a* colour, so it reads as correct
  until the pixel is put beside the drawing.
  """
  @spec subtitle_ink() :: integer()
  def subtitle_ink do
    case Palette.mode() do
      :dark -> Palette.sub()
      _light -> Palette.muted()
    end
  end

  @doc "The disclosure chevron, at the design's `#C4BDB3`."
  def chevron do
    # `rail_idle`, and it is the one mapping in this file that is right by value
    # and wrong by name. The palette's `tertiary` is the token whose *meaning* is
    # "a faint chevron" — but its light value is `0xFFB3ACA2`, and this chevron
    # is `0xFFC4BDB3`; the design draws two chevron greys and only one of them is
    # `tertiary`. Taking the better name would have moved light mode by eleven
    # units, so the value wins and this comment carries the discrepancy.
    # `Kati.Locale.forward_chevron/0`, not the literal: a row that opens
    # something points the READING direction, which is leftward in Persian.
    # Board 85 draws `chevron_left` for exactly this reason and screen 85's
    # mirror hard-coded it; folding the mirror away is what moves the decision
    # here, where every settings row can have it.
    Kati.UI.symbol(Kati.Locale.forward_chevron(), size: 18, color: Palette.rail_idle())
  end

  @doc """
  The 46x28 track with its 22pt thumb.

  `Kati.Components.MishkaSwitch` in its drawn mode, which builds the control out
  of a track `Box` carrying a thumb `Box` rather than wrapping Compose's
  Material `Switch`. That mode is the entire reason this is a component call
  and not markup, and the moduledoc's old note about it is gone for the same
  reason: `material3` does fix a `Switch` at a 52x32 track with 24/16pt handles
  and a 2dp outline and does parameterise only the colours, so no prop reaches
  46x28 at radius 14 with a 22pt thumb in both states — but a drawn switch has
  no metrics of its own to reach past. Every number below is this drawing's.

  `render: :box` is as load-bearing here as it is on `hairline/1`. Left off,
  the default `:toggle` paints the Material widget and the control grows 6pt in
  each direction.

  ## The inset is geometry; the offset is not this file's to compute

  The drawing puts `padding:3px` around a 22pt thumb inside a 28pt track, which
  is the same 3 twice over — `(28 - 22) / 2` — and that is `thumb_inset`. It is
  what the component would have defaulted to; it is stated because the drawing
  states it.

  From there `Kati.Components.MishkaSwitch.thumb_offset/4` places the thumb and
  this file does not repeat the subtraction. `46 / 2 - 3 - 22 / 2` is 9, so the
  thumb sits 9pt either side of the track's centre. That formula already has an
  owner and a doctest; a second copy here is a second thing to get wrong.

  ## Why the pixels do not move

  What this replaces was a track `Box` holding a `Row` that filled both axes,
  padded 3 on each side and pushed the thumb to one end with a
  `Spacer weight={1.0}` on the other. The component builds the same track `Box`
  holding the thumb *directly*, centred, and displaced by `offset_x`.

  The track's props are the old ones key for key — `width: 46`, `height: 28`,
  `corner_radius: 14`, and `0xFF1A1917` on / `0xFFDCD7CF` off — plus
  `align: :center` and `fill_width: false`. Neither addition moves anything.
  `fill_width` is only ever tested for `== true` in `nodeModifier`, and the box
  arm's `hasWidth || hugs` was already true from `width: 46`; and the old
  track's one child filled both axes, so its `contentAlignment` had nothing
  left to align.

  The thumb's props are the old ones too — 22 square, `corner_radius: 11`,
  `0xFFFBFAF8`, the same `"0 1 3 0 #4D1A1917"` — plus that inert
  `fill_width: false` and `offset_x`. `offset_x` is read by `RenderNode`, not
  by `nodeModifier`: it wraps the thumb in a bare `Box(Modifier.offset(...))`
  that wraps content at 22x22, so the track still measures a 22pt child and
  still measures 46 itself. The offset shifts placement, not measurement.

  Which lands the thumb in the same two places:

    * **old, off** — content runs 3..43, thumb first: **3..25**.
    * **old, on** — the `Spacer` takes 40 - 22 = 18, thumb after it: **21..43**.
    * **new** — centred at (46 - 22) / 2 = 12, then -9 or +9: **3..25** or
      **21..43**.

  Vertically both put the thumb at (28 - 22) / 2 = 3 — the old `Row` by
  `align="center"`, the new track by `align: :center` on a stacking `Box`.

  ## What is passed, and what deliberately is not

  Both thumb colours are the same `#FBFAF8`: the design's thumb does not change
  colour, only the track does. They are stated rather than defaulted because
  the component's default is `:on_primary`, a theme token, and this paper white
  is not it.

  Nothing is passed for `disabled`, and there are no disabled colours to read
  off the old markup because it had no third state. The drawing gives none
  either: screen 32's Birthdays row is **off**, not disabled, and greys its
  *label* — `body_muted/1` — while its control paints the ordinary off track.
  The component defaults `disabled_track_color` / `disabled_thumb_color` to the
  enabled colours anyway, so a `disabled: true` here would still paint this.

  `on_toggle` is unset for the same kind of reason: this takes a boolean and
  nothing else, and every caller passes state its screen already owns. It is
  the prop to reach for when these rows go live — the drawn control reports
  `{:tap, tag}` and the screen flips its own value — and wiring it would add a
  `clickable` to the track, which is a hit region rather than a pixel.

  The guard preserves the old contract exactly. `switch(true)` and
  `switch(false)` were the only two heads, so anything else raised; it still
  raises, rather than quietly reading `nil` as off.
  """
  def switch(on?) when is_boolean(on?) do
    Kati.Components.MishkaSwitch.switch(
      render: :box,
      checked: on?,
      track_width: 46,
      track_height: 28,
      track_radius: 14,
      thumb_size: 22,
      thumb_radius: 11,
      thumb_inset: 3,
      # The whole control inverts rather than following the ground, which is
      # what the design does with every ink-filled control: `ink_fill` under
      # `on_ink`, the pair screen 28 draws for the hero's CTA pill. Both thumb
      # colours stay ONE token, because the drawing's thumb does not change
      # colour — only the track does — and that has to stay true in dark too.
      track_on_color: Palette.ink_fill(),
      track_off_color: Palette.track_off(),
      thumb_on_color: Palette.on_ink(),
      thumb_off_color: Palette.on_ink(),
      thumb_shadow: "0 1 3 0 #4D1A1917"
    )
  end

  @doc """
  `switch/1` with its state spoken: TalkBack reads *Reduce motion: on*.

  The drawn switch is boxes, so it carries no switch semantics of its own, and
  the row it sits in is read by its title alone. The label is the one place the
  state reaches a screen reader, and the e2e suite reads it back the same way.
  """
  def switch(on?, label) when is_boolean(on?) and is_binary(label) do
    state = if on?, do: pgettext("switch state", "on"), else: pgettext("switch state", "off")

    %{
      type: :box,
      props: %{
        width: 46,
        height: 28,
        accessibility_label: gettext("%{setting}: %{state}", setting: label, state: state)
      },
      children: [switch(on?)]
    }
  end

  @doc """
  The small paper button a row carries instead of a switch.

  `Kati.Components.MishkaPill`, now that the pill takes a `height`, per-edge
  padding and a numeric `text_size` — 30 tall, 12 of side padding and an 11.5pt
  semibold label are the three numbers the drawing gives, and none of them was
  expressible before.

  ## `padding: 0` is load-bearing

  The pill pads before it sizes, and its `padding` default is `:space_sm`. Left
  alone that token would be the fallback for the two edges this does not name,
  so a `height: 30` pill would measure 30 plus two paddings. Passing `padding: 0`
  makes the vertical fallback zero; the bridge's `hasEdge` arm then resolves
  top and bottom to `uniform ?: 0`, which is the same `Modifier.padding` call the
  hand-rolled `Row` produced with no vertical padding written at all.

  ## Why the pixels do not move

  The container changes from a `Row` to a `Box`, and both build the same
  modifier chain — `nodeModifier` is one function for every node type, so the
  background, the radius, the padding and the height are applied identically.
  What differs is how the container hugs and how its content is placed:

    * a `Row` hugs its width; a `Box` hugs only when told, and MishkaPill's root
      passes `fill_width={false}`, which fence K-17 now honours. Same width.
    * the `Row` centred its child with `verticalAlignment`; the `Box` centres it
      with `align: :center`. Same 30pt box, same centred label.
    * the label gains two wrappers — MishkaPill's body `Row`, and the empty
      `<Row />` that stands in for the ✕ when `with_remove` is false. Both hug,
      the empty one measures 0x0, and a `Row` given no `align` already defaults
      to `Alignment.CenterVertically` (`rowAlignProp`), so neither shifts
      anything.

  `max_lines: 1` is the component's own and matches what this passed: a Compose
  `Text` squeezed narrower than its content wraps character by character, and a
  pill that does not quite fit its row would render as a stack of letters.
  """
  def action_pill(label, on_tap \\ nil) do
    Kati.Components.MishkaPill.pill(
      label: label,
      # `nil` is the ordinary answer: most of the eight screens that draw this
      # pill have nothing behind it yet, and `nil` reaches the node as no
      # `on_tap` — not tappable rather than broken.
      on_tap: on_tap,
      background: Kati.Theme.paper(Palette.mode()),
      color: :on_surface,
      corner_radius: 15,
      height: 30,
      padding: 0,
      padding_left: 12,
      padding_right: 12,
      text_size: 11.5,
      font_weight: :semibold,
      align: :center
    )
  end

  @doc """
  A status pill: a 5pt dot, then the state in the dot's own colour.

  The same `Kati.Components.MishkaPill` container as `action_pill/1` — 24 tall,
  9 of side padding, radius 12 — but the content goes in as children rather than
  as `label`, because a pill has no leading slot and the dot has to come first.

  ## What that costs, and why it costs nothing on screen

  Content bypasses the pill's own typography props, so the label keeps its
  `text_size`, `font_weight` and colour here rather than being handed over. The
  three nodes are then wrapped in the component's own `Row`, one level deeper
  than the hand-rolled markup put them.

  That `Row` carries no `align`, and an absent `align` on a row is
  `Alignment.CenterVertically` (`rowAlignProp` in `MobBridge.kt` — top and
  bottom are the named cases, centre is the default), so it centres the 5pt dot
  against the label exactly as `align="center"` did. The dot then lands in the
  same place twice over: centred in a row that is itself centred in the 24pt
  pill is centred in the 24pt pill.

  A leading slot on MishkaPill would remove the nesting and let the label go
  through `label`/`text_size`/`font_weight`; it is the one thing this needs that
  the component does not have. Nothing renders differently for the want of it.
  """
  def status_pill(label, color, background) do
    Kati.Components.MishkaPill.pill(
      %{
        background: background,
        corner_radius: 12,
        height: 24,
        padding: 0,
        padding_left: 9,
        padding_right: 9,
        align: :center
      },
      status_content(label, color)
    )
  end

  # One root node per sigil, so the dot, the gap and the label are three of
  # them. They are handed over as a list, which the pill drops straight into its
  # content Row — wrapping them in a Row here would only add a level.
  defp status_content(label, color) do
    [
      ~MOB"""
      <MishkaActionIcon variant={:filled} size={5} shape={:circle} background={color}>
        <Box width={0} height={0} fill_width={false} />
      </MishkaActionIcon>
      """,
      ~MOB"<Spacer size={5} />",
      ~MOB"""
      <Text text={label} text_size={10.5} font_weight="semibold" text_color={color} max_lines={1} />
      """
    ]
  end

  @doc """
  The footnote in a dashed frame.

  Solid, not dashed — see the moduledoc. The alpha and the 1.5pt width are the
  drawing's own, so the weight of the line is right even though its rhythm is
  not.

  `Kati.Components.MishkaPill`, which could not hold this until now. Two things
  stopped it and both are fixed:

    * the pill's content `Row` centred on the cross axis with nothing that
      could say otherwise, so an 18pt icon meant to sit on the *first line* of
      a three-line note floated to the middle of the block.
      `content_align: :top` says otherwise, and reaches both rows that can hold
      content.
    * children were wrapped in a `Row` that hugged, so the paragraph's
      `weight={1.0}` was dividing the leftover of a row with no leftover and
      the text measured at its own natural width instead of the frame's.
      `content_fill_width: true` fills the content row and marks the children
      wrapper `weight={1}`, which is what gives the paragraph a width to take.
      Alignment could never have fixed that one: it is the cross axis and
      weight is the main one.

  The icon goes in `leading` rather than in as a second child, because that is
  what it is — content *before* the label — with `leading_gap` standing where
  the markup wrote `<Spacer size={11} />`.

  ## `background: :none` says what this frame is

  The drawing is a border over the page and nothing else, and the pill's
  default `:surface_raised` is `#FBFAF8`, which would read as a card.

  This used to be stated as the palette's `:transparent` — a fill at alpha 0,
  which works but says "paint nothing" rather than "there is no fill". Leaving
  the prop off was not an option either: `background: nil` is not absent, it
  reaches the wire as the **string** `"nil"`. That was reported upstream and
  fixed, so the component now takes `:none` and omits the prop entirely, and
  nil reads as unset rather than as a colour named "nil".

  ## Why the pixels do not move

  The root changes from a `Row` to a `Box` carrying the same five props —
  `padding: 16`, `corner_radius: 18`, `border_color`, `border_width: 1.5`,
  `fill_width: true` — plus the fill that is not a fill. `nodeModifier` is one
  function for every node type, so clip, border and padding build the identical
  chain, and both containers wrap their content's height. The old `Row`'s
  `align="top"` moves down to the content row, where it means the same thing
  about the same three things.

  The children gain two wrappers and an empty third sibling, and the widths
  still fall out identically, because Compose measures a row's un-weighted
  children first and hands the weighted ones what is left:

    * **old** — `[icon, Spacer 11, Text weight={1.0}]`: the icon and the spacer
      measure first, the text takes `inner - icon - 11`.
    * **new** — `[Row[icon, Spacer 11], Row(weight 1)[Text], Row[]]`: the
      leading row measures `icon + 11` and the empty remove row measures 0, so
      the weighted wrapper takes `inner - icon - 11` and, holding one child,
      hands all of it to the text.

  Vertically the leading row is exactly the icon's height — its `Spacer` sizes
  both axes but 11 is shorter than an 18pt glyph's line, and a `MobSpacer`
  paints nothing regardless — and it is top-aligned inside a content row whose
  height is the paragraph's. Same block, same first line, same frame.

  ## What the pill still cannot do here

  The paragraph goes in as **children**, not as `label`, and so carries its own
  `text_size`, `line_height` and colour rather than handing them over. That is
  not a preference. `label/3` pins `max_lines: 1` on purpose — a one-line token
  is what a pill *is*, and the failure mode without it is a stack of single
  letters — and a note wraps to three lines. Until the pill takes a `max_lines`
  of its own, a multi-line pill has to restate its own typography, which is
  what `note_text/1` does.
  """
  def note(icon, text) do
    Kati.Components.MishkaPill.pill(
      %{
        background: :none,
        corner_radius: 18,
        border_color: Palette.border(),
        border_width: 1.5,
        padding: 16,
        fill_width: true,
        content_align: :top,
        content_fill_width: true,
        leading: Kati.UI.symbol(icon, size: 18, color: Palette.sub()),
        leading_gap: 11
      },
      [note_text(text)]
    )
  end

  # The paragraph the pill cannot typeset for us: `label` is pinned to one
  # line, so the note's own type comes in as content. Passed as a one-element
  # list, which the pill drops straight into its children wrapper.
  defp note_text(text) do
    ~MOB"""
    <Text
      text={text}
      text_size={12.5}
      line_height={Kati.Locale.leading(1.55)}
      text_color={Palette.ink_soft()}
      weight={1.0}
    />
    """
  end
end
