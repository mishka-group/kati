defmodule Kati.Screens.Account do
  @moduledoc """
  Screen 40 — Account & permissions, pushed under Settings.

  Built to `test/design/screens/40.html`. The account card is deliberately
  small: a relay address, the fact that no email was shared, and two buttons.
  Below it the devices that sync, then every permission with the sentence
  saying what it is for, then privacy — the cream card claiming there is no
  server to read any of it, and the two rows that make that checkable.

  Three trailing controls, and which one a row gets is the row's meaning:

    * a **switch** for something already granted and now on or off;
    * an **Allow** pill for something never requested, so an off switch cannot
      be mistaken for a refusal;
    * a **chevron** for something that leads elsewhere.

  The switch **is** `Kati.Components.MishkaSwitch`, in `render: :box`. It was
  drawn from boxes here for as long as the component had only one rendering —
  Compose's `Switch`, at Material's own fixed 52x32 with a growing handle,
  against a drawing that specifies 46x28 and a 22pt thumb. `render: :box`
  draws the same two boxes from the same numbers, so the shape moved into the
  component and the pixels did not move at all. See `toggle/1`.

  No dock, so the frame's bottom inset is 40 rather than 132.

  ## The switches and the Allow pill are live

  Tapping a permission row flips its switch; tapping the Allow row grants the
  permission, which — by the rule above — means the pill *becomes* a switch,
  on. Nothing is added: the drawing already contains both shapes, and the
  screen just moves a row from one to the other.

  The drawn state is the sample's own, so the resting screen is unchanged:
  Notifications unasked, Calendars, Photos and Local network on, Microphone
  and Share anonymous usage off.

  ## A read with no answer says so, and is read again

  The permission rows are read from the platform at every render, so a row is
  only ever as stale as the last render. After a hot deploy (N17) the last
  render came before the bridge could answer, and the rows said *Not available
  here* on a phone where every permission was granted. On Android an unanswered
  row now says *Checking…*, and `settle/2` and `handle_kati/3` render the page
  again — once after the first frame, and whenever the reader comes back.

  Chevron rows lead elsewhere. *Move to a new phone* opens the backup screen,
  which is the only thing that sentence can honestly mean on a phone with no
  server: the file has to be carried. *Delete everything* asks first and then
  deletes every row the backup catalogue lists, in one transaction — it used to
  flip a picture of a control and write nothing.

  ## Audited: drawn copy, and one derivable number left alone on purpose

  **Every string on this screen is `Kati.Account.Sample`, and no resource in the
  app holds any of it.** There is no account and no device anywhere in Kati:
  *Signed in with Apple*, the relay line, and all three device rows would need
  an account/device record — one row per paired device with its own
  `last_sync_at` — and nothing models one. `Kati.Sync`'s two resources are an
  outbox and a rejection log, which are a queue's state rather than a device's.

  The **permissions are the platform's, not a table's.** Whether Kati may read
  the calendar is answered by Android, can be changed in system settings while
  the app is backgrounded, and an app-local boolean copying it becomes a lie the
  moment it is — so this group wants no resource at all. What it wants is
  `Mob.Permissions`, and half of that exists: `Mob.Permissions.request/2` raises
  the dialog and delivers `{:permission, capability, :granted | :denied}`, which
  is what the **Allow** pill should call. There is no matching *read* — nothing
  in Mob answers "is `:calendars` granted right now" — and a switch position is a
  read, not a request. So a flip here is left local and says only *"this is the
  shape a granted permission takes"*; the Allow pill turning into a switch is
  the drawing's own second shape, not a claim about the OS.

  One line **is** derivable and is deliberately not derived: `Read + write · 3
  accounts` is a count of `Kati.Calendars.Account`. It stays a literal for the reason `Kati.Screens.Calendars` gives for
  leaving its own accounts group whole — a row moved half onto the store is
  worse than one left off it. Here the halves are in one sentence: the count
  would be this device's while the switch beside it stays a picture, and every
  fixture any other test leaves behind moves the number under a baseline frame.
  It becomes worth reading when the permission it qualifies is real.
  """
  use Kati.Screens.Pushed, back: "Settings"
  use Gettext, backend: Kati.Gettext

  alias Kati.Account.Sample
  alias Kati.Components.MishkaPill
  alias Kati.Components.MishkaSeparator
  alias Kati.Components.MishkaSwitch
  alias Kati.Components.MishkaThemeIcon
  alias Kati.Theme.Palette
  alias Kati.UI

  @impl true
  def load(socket) do
    account = Sample.account()
    :ok = Kati.Screens.Account.settle(account.permissions)

    socket
    |> Mob.Socket.assign(:account, account)
    |> Mob.Socket.assign(:confirming_wipe, false)
    |> Mob.Socket.assign(:wipe_error, nil)
  end

  @doc """
  Ask for one more read when this mount got no answer from a platform that
  gives one.

  N17: right after a hot deploy the rows said *Not available here* while
  `Kati.Permissions.status/1` answered `:granted` over RPC a minute later. The
  rows are read at every render, but nothing rendered again, so the first
  answer — taken before the bridge could give one — stayed on the page.

  `{:kati, :permissions_settle, nil}` to the screen's own process is
  `Kati.Screens.Library`'s mount-time `send/2`, not a timer: it is read once
  the first frame is out, and `handle_kati/3` answering it is what makes Mob
  render — and so read — again. One message and not a loop, because a loop
  would spin a render per turn for as long as the bridge stays away. What
  covers the longer gap is `:resumed` (see `handle_kati/3`) and the word the
  row wears meanwhile, which is *Checking…* rather than a claim — see
  `state_label/2`.

  Nothing is sent where `Kati.Permissions.platform_answers?/0` says no answer
  is coming, or where every capability already answered.
  """
  @spec settle([map()], boolean()) :: :ok
  def settle(permissions, answers? \\ Kati.Permissions.platform_answers?())

  def settle(permissions, true) do
    if Enum.any?(permissions, &(Kati.Permissions.status(&1.capability) == :unknown)),
      do: send(self(), {:kati, :permissions_settle, nil})

    :ok
  end

  def settle(_permissions, false), do: :ok

  @doc """
  Read the permissions again: once after the first frame, and every time the
  reader comes back to this page.

  Both clauses leave the assigns alone on purpose. The permission rows are
  read from the platform inside `content/1`, and `Mob.Screen.Server` renders
  after every handled message, so the render this answer causes IS the
  re-read. Storing the states here would be a remembered answer, which
  `Kati.Permissions` argues against.

  `:resumed` is `Kati.Screens.Resume`'s: the reader who opened a page pushed on
  top of this one and came back. A permission changed in between is drawn as it
  now is, and a *Checking…* row gets its answer.
  """
  @impl true
  def handle_kati(:permissions_settle, _payload, socket), do: {:noreply, socket}
  def handle_kati(:resumed, _payload, socket), do: {:noreply, socket}
  def handle_kati(_topic, _payload, socket), do: {:noreply, socket}

  @doc false
  def content(assigns) do
    a = assigns.account

    ~MOB"""
    <Box fill_width={true} fill_height={true}>
      <Scroll fill_height={true}>
        <Column
          fill_width={true}
          padding_left={21}
          padding_right={21}
          padding_top={64}
          padding_bottom={40}
        >
          {Kati.Screens.Account.header()}
          {Kati.Screens.Account.title()}
          {UI.eyebrow(gettext("Your data lives here"))}
          {Kati.Screens.Account.storage(a.storage)}
          {UI.eyebrow(gettext("What Kati is allowed to do"))}
          {Kati.Screens.Account.list(Kati.Screens.Account.permission_rows(a.permissions), 22, "perm_")}
          {Kati.Screens.Account.quiet_eyebrow(gettext("What it asks for by being installed"))}
          {Kati.Screens.Account.list(a.install, 22, "install_")}
          {Kati.Screens.Account.quiet_eyebrow(gettext("Privacy"))}
          {Kati.Screens.Account.privacy(a)}
          {Kati.Screens.Account.list(a.data, 0, "data_")}
        </Column>
      </Scroll>
      {Kati.Screens.Account.confirm_wipe(assigns)}
    </Box>
    """
  end

  @doc """
  The confirmation *Delete everything* opens.

  This is the page's one destructive control and it says so before it does
  anything: the dialog names what goes — every shelf, every log, every note —
  and that there is no copy anywhere to put it back from.
  """
  def confirm_wipe(assigns) do
    open? = Map.get(assigns, :confirming_wipe, false)
    notice = wipe_notice(Map.get(assigns, :wipe_error))

    ~MOB"""
    <MishkaAlertDialog id="account_wipe" open={open?} on_close={{self(), :cancel_wipe}}>
      <MishkaDialogTitle text={gettext("Delete everything?")} />
      <MishkaDialogDescription
        text={gettext("Every film, book, note, meal, habit and expense on this phone is deleted. There is no copy anywhere else, and this cannot be undone.")}
      />
      {notice}
      <MishkaAlertDialogAction
        text={gettext("Cancel")}
        id="account_wipe_cancel"
        on_tap={{self(), :cancel_wipe}}
      />
      <MishkaAlertDialogAction
        text={gettext("Delete everything")}
        id="account_wipe_go"
        variant={:danger}
        on_tap={{self(), :confirm_wipe}}
      />
    </MishkaAlertDialog>
    """
  end

  @doc false
  def wipe_notice(nil), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def wipe_notice(message) do
    ~MOB"""
    <Text text={message} text_size={12} text_color={Kati.Theme.red()} max_lines={3} />
    """
  end

  # 44pt reserves the row the back pill floats in — the pill is drawn by
  # Kati.Screens.Pushed — so the overflow disc sits opposite it.
  @doc false
  def header do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} height={44} align="center">
        <Spacer weight={1.0} />
        {Kati.Screens.Account.disc("more_horiz")}
      </Row>
      <Spacer size={16} />
    </Column>
    """
  end

  @doc """
  The 44pt floating disc opposite the back pill.

  `Kati.Components.MishkaThemeIcon` — "a themed container around exactly one
  icon" — which is what a disc is, and which it could not be until the container
  took a `shadow`. A disc is *defined* by floating: `variant: :filled` paints
  `#FBFAF8` and stops, and on this screen's paper that reads as a pale patch
  rather than as a button sitting above it.

  ## Why the pixels do not move

  With children and no `id`, `theme_icon/2` returns

      %{type: :box,
        props: %{width: 44, height: 44, align: :center, corner_radius: 22,
                 background: Palette.card(), shadow: Kati.Theme.shadow_button()},
        children: [glyph]}

  — the same seven keys with the same seven values the hand-rolled `<Box>`
  carried; `Palette.card/0` is `0xFFFBFAF8` in light, which is what that `<Box>`
  wrote. `align: :center` and `align="center"` reach the bridge as the same
  string, since `align` is in none of the renderer's token whitelists and
  `:json.encode/1` writes an atom as its own name.

  Nothing else in the component runs: `:filled` has no gradient layer,
  `skin(:filled, …)` proposes no border so `put_some/3` omits `border_color` and
  `border_width` entirely rather than writing nils, and the id markers are
  skipped without an `id`. The glyph goes in as a child because the `icon`
  shorthand builds a `Text` with no `font_family`, which would typeset the
  ligature `"more_horiz"` as the word.
  """
  def disc(icon) do
    MishkaThemeIcon.theme_icon(
      %{
        variant: :filled,
        # `card`, not `on_ink` / `fab_glyph` / `on_media` — the other three
        # meanings `Kati.Theme.Palette` gives `0xFFFBFAF8`. A disc is a surface
        # floating above the page, so it follows the ground and goes `#1E1D1B`
        # in dark, like every other card on this screen.
        color: Palette.card(),
        size: 44,
        radius: 22,
        shadow: Kati.Theme.shadow_button()
      },
      [Kati.UI.symbol(icon, size: 21)]
    )
  end

  @doc """
  The page's own title, and the mono line under it.

  `gettext("This device")` is deliberately the msgid `Kati.Settings.Sample`
  already carries for the settings row that pushes here — این دستگاه — so the
  row a reader taps and the heading they land on are the same two words rather
  than two translations of them.

  Three things moved, and none of them moves for an English reader:

    * `Kati.Locale.tracking/1`, because -0.03em pulls Persian letters out of
      their joins — the one typographic setting that does not merely look
      wrong in the Arabic script but stops the word being one word;
    * `max_lines={1}`, which this display heading had none of. A 28pt title
      given a longer word should truncate rather than wrap a second line down
      into the storage card;
    * `Kati.Locale.mono_face/0` for the strap, because `kati_mono.ttf` carries
      no Persian glyph at all. Set in `mono`, the Persian sentence is handed to
      Android's own substitute face and renders in a typeface that is not
      Kati's, beside a heading that is.
  """
  def title do
    ~MOB"""
    <Column fill_width={true}>
      <Text
        text={gettext("This device")}
        text_size={28}
        max_font_scale={1.6}
        font_weight="bold"
        text_align="start"
        letter_spacing={Kati.Locale.tracking(-0.03)}
        text_color={:on_surface}
        max_lines={1}
      />
      <Spacer size={5} />
      <Text
        text={gettext("nothing leaves it unless you send it")}
        font_family={Kati.Locale.mono_face()}
        text_size={11}
        text_color={Palette.muted()}
        max_lines={1}
      />
      <Spacer size={20} />
    </Column>
    """
  end

  @doc """
  The muted eyebrow: the design's `#C4BDB3` dash instead of the accent.

  This page draws four section labels — two accent, two muted — and only the
  dash is supposed to tell the kinds apart. So everything here that is not the
  dash now follows `Kati.UI.eyebrow/1` exactly, and every one of those calls
  answers the value this wrote by hand when the reader is English:

    * `Kati.UI.eyebrow_label/1` in place of `String.upcase/1`. Persian has no
      letter case, so upcasing a Persian label is a no-op — one that still
      *reads* as one beside the two accent eyebrows above it, which is why the
      call has to be the shared one rather than a conditional here;
    * `Kati.Locale.mono_face/0`, since `kati_mono.ttf` has no Persian glyph.
      The arity-0 form and not `mono_face/1`, matching `Kati.UI.eyebrow/1`:
      every label this screen passes is product copy in the reader's own
      script, never a provider's ASCII name;
    * Vazirmatn at 11/semibold rather than DM Mono at 10.5/normal, which is
      what the mirrored boards drew — the Persian face reads thin at an eyebrow
      size that suits DM Mono;
    * no tracking at all under `:fa`. 0.16em between Persian letters breaks the
      joins that make them one word.
  """
  def quiet_eyebrow(label) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="center" padding_left={2} padding_right={2}>
        <Box width={13} height={2} corner_radius={1} background={Palette.rail_idle()} />
        <Spacer size={9} />
        <Text
          text={Kati.UI.eyebrow_label(label)}
          font_family={Kati.Locale.mono_face()}
          text_size={Kati.Locale.pick(10.5, 11)}
          font_weight={Kati.Locale.pick("normal", "semibold")}
          letter_spacing={Kati.Locale.tracking(0.16)}
          text_color={Palette.eyebrow()}
          max_lines={1}
        />
      </Row>
      <Spacer size={11} />
    </Column>
    """
  end

  @doc """
  Where the data is, what it weighs, and how it leaves.

  Replaces the account card, which said *"Signed in with Apple · relay address
  · no email shared"* above three syncing devices. Kati has no account, no
  server and nothing to sync with, so the card states the model positively
  rather than listing what is missing.

  ## Both sentences are `Kati.Account.Sample`'s and neither is wrapped here

  `storage.headline` and `storage.body` arrive as runtime values, and
  `gettext/1` needs a literal at the call site — so the msgids for them belong
  in the module that writes them, not in this one. What belongs here is the
  typography that carries them, and it is set for Persian now rather than on
  the day the sample folds: `Kati.Locale.tracking/1` so -0.02em does not pull
  the headline's letters out of their joins, and `Kati.Locale.leading/1` so the
  body paragraph is measured against Vazirmatn's metrics instead of Plus
  Jakarta's. Both answer the drawing's own number in English.
  """
  def storage(storage) do
    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        background={Palette.card()}
        corner_radius={22}
        shadow={Kati.Theme.shadow_card_soft()}
        padding={17}
      >
        <Text
          text={storage.headline}
          text_size={15}
          font_weight="bold"
          letter_spacing={Kati.Locale.tracking(-0.02)}
          text_color={:on_surface}
        />
        <Spacer size={7} />
        <Text
          text={storage.body}
          text_size={12.5}
          line_height={Kati.Locale.leading(1.5)}
          text_color={Palette.ink_soft()}
        />
      </MishkaCard>
      <Spacer size={14} />
      {Kati.Screens.Account.list(Enum.map(storage.rows, &Kati.Screens.Account.storage_row/1), 22, "storage_")}
    </Column>
    """
  end

  @doc false
  def storage_row(%{value: nil} = row), do: %{icon: row.icon, title: row.title, sub: ""}

  def storage_row(row) do
    %{icon: row.icon, title: row.title, sub: row.value, mono_sub: true, warn: row[:warn] == true}
  end

  @doc """
  The permission rows, with their trailing control decided by what the platform
  says right now.

  `Kati.Permissions.status/1` is read at render rather than stored: a
  permission changes in system settings while Kati is backgrounded, which is
  the normal way it changes, so anything remembered is stale exactly when it
  matters.

  Which control a state earns is `Kati.Permissions.affordance/1` — **Allow**
  where Android will still show the dialog, **Settings** where it will not, and
  nothing at all once granted. An Allow button on a permanently denied
  permission is a control that silently does nothing.
  """
  def permission_rows(permissions) do
    Enum.map(permissions, fn row ->
      state = Kati.Permissions.status(row.capability)

      base = %{
        icon: row.icon,
        title: row.title,
        sub: Kati.Screens.Account.purpose(row, state)
      }

      case Kati.Permissions.affordance(state) do
        # `pgettext/2` rather than a bare msgid: **Allow** is one word, and
        # `mix gettext.merge` fuzzy-matches anything this short against any
        # obsolete entry that resembles it. The context also keeps the verb on
        # the button (اجازه) distinct from the state beside a granted row
        # (مجاز) — see `state_label/1`.
        :allow ->
          Map.put(base, :pill, pgettext("permission", "Allow"))

        # The msgid `Kati.Settings.Sample` and `Kati.Screens.Pushed` already
        # carry, not one of this screen's own. The pill names the phone's
        # Settings app and screen 24 names Kati's; Persian writes both
        # تنظیمات, so a second msgid here would only be a second place for one
        # word to drift.
        :settings ->
          Map.put(base, :pill, gettext("Settings"))

        # Not nothing, and specifically not a chevron: this screen's own rule
        # is that a chevron means *leads elsewhere*, and a granted permission
        # leads nowhere. D-06 asks for a trailing state of Allowed / Not
        # allowed / Not yet asked, so a granted row states it quietly rather
        # than borrowing a control's shape.
        :none ->
          Map.put(base, :state, Kati.Screens.Account.state_label(state))
      end
    end)
  end

  @doc """
  A row's second line: its purpose before anything is asked, and what is lost
  once it is refused.

  The purpose comes first and is drawn whether or not the permission is held —
  that is the part of screen 40 the ticket asks to keep intact, and the reason
  is that a user deciding whether to grant something needs the sentence before
  the prompt, not after it.
  """
  def purpose(row, state) when state in [:denied, :blocked], do: row.denied_sub
  def purpose(row, _state), do: row.sub

  @doc false
  def list(rows, gap, prefix) do
    last = length(rows) - 1

    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        background={Palette.card()}
        corner_radius={20}
        shadow={Kati.Theme.shadow_card_soft()}
        padding_left={15}
        padding_right={15}
        padding_top={4}
        padding_bottom={4}
      >
        {rows
         |> Enum.with_index()
         |> Enum.map(fn {row, i} -> Kati.Screens.Account.row(row, i < last, prefix, i) end)}
      </MishkaCard>
      <Spacer size={gap} />
    </Column>
    """
  end

  # The tap sits on the row rather than on the switch or the pill: 46x28 and
  # the 30pt pill are both under the 44x44 screen 41 promises, and the row is
  # 56 tall. Compose's `clickable` paints only on press, so the resting
  # drawing is untouched.
  #
  # The second line takes `Kati.Locale.leading/1`, which is what
  # `Kati.UI.SettingsList.body/3` — the canonical 13.5/11.5 settings row this
  # one is a copy of — does with the same paragraph. Two lines of Vazirmatn
  # measured at Plus Jakarta's 1.35 collide; 1.35 is still what English gets.
  @doc false
  def row(row, rule?, prefix, i) do
    tap = Kati.Screens.Account.row_tap(row, prefix, i)

    ~MOB"""
    <Column fill_width={true} on_tap={tap}>
      <Row fill_width={true} align="center" padding_top={13} padding_bottom={13}>
        {Kati.Screens.Account.icon_tile(row.icon)}
        <Spacer size={13} />
        <Column weight={1.0}>
          <Text
            text={row.title}
            text_size={13.5}
            font_weight="semibold"
            text_color={:on_surface}
            max_lines={1}
          />
          <Spacer size={3} />
          <Text
            text={row.sub}
            text_size={11.5}
            line_height={Kati.Locale.leading(1.35)}
            text_color={Palette.sub()}
            max_lines={2}
          />
        </Column>
        <Spacer size={13} />
        {Kati.Screens.Account.trailing(row)}
      </Row>
      {Kati.Screens.Account.hairline(rule?)}
    </Column>
    """
  end

  @doc """
  The 30x30 paper tile every row leads with, from
  `Kati.Components.MishkaThemeIcon` — "a themed container around exactly one
  icon", which is what this is.

  The same swap `Kati.UI.SettingsList.icon_tile/1` makes for the settings rows,
  and every number is still the drawing's: 30dp square, radius 9, `#EFECE7`
  paper, glyph at 17 in `#5C574F`. `variant: :filled` with an explicit `color`,
  **not** `variant: :white` — the white variant paints the theme's `:surface`,
  which here is `#FBFAF8`, the card the tile sits on.

  The glyph goes in as a child rather than through the `icon` prop: that
  shorthand builds its own `Text` with no `font_family`, so a Material Symbols
  ligature like `"photo_library"` would be typeset as the word.

  With children and no `id`, `theme_icon/2` returns the same `:box` node with
  the same five props this wrote by hand, so nothing moves.
  """
  def icon_tile(name) do
    MishkaThemeIcon.theme_icon(
      %{variant: :filled, color: Palette.paper(), size: 30, radius: 9},
      [Kati.UI.symbol(name, size: 17, color: Palette.ink_soft())]
    )
  end

  @doc false
  def trailing(row) do
    cond do
      Map.has_key?(row, :pill) -> Kati.Screens.Account.pill(row.pill)
      Map.has_key?(row, :state) -> Kati.Screens.Account.state_mark(row.state)
      Map.has_key?(row, :toggle) -> Kati.Screens.Account.toggle(row.toggle)
      # `rail_idle`, which is right by value and wrong by name: the token whose
      # MEANING is "a faint chevron" is `tertiary`, but its light value is
      # `0xFFB3ACA2` and this chevron is `0xFFC4BDB3`. The design draws two
      # chevron greys and only one of them is `tertiary`; taking the better name
      # would move light mode eleven units, so the value wins. Same call as
      # `Kati.UI.SettingsList.chevron/0`, down to the glyph:
      # `Kati.Locale.forward_chevron/0` and not the literal, because this
      # chevron is the one that means *leads elsewhere* — Move to a new phone,
      # Delete everything — and forward is leftward in Persian. Board 85 draws
      # `chevron_left` for exactly this.
      true -> Kati.UI.symbol(Kati.Locale.forward_chevron(), size: 18, color: Palette.rail_idle())
    end
  end

  @doc """
  The tap a row carries, or `nil` when it carries none.

  The same fact `trailing/1` reads decides this too, which is the point of the
  three shapes: a pill and a switch are both things you do here, a chevron is
  a door to a screen this build does not have. A tap that silently does
  nothing would be worse than no tap at all.

  The index rather than the title, following `Kati.Screens.Widgets`: the tag
  has to survive a round trip through `String.to_atom/1`.
  """
  @spec row_tap(map(), String.t(), non_neg_integer()) :: {pid(), atom()} | nil
  def row_tap(row, prefix, i) do
    if Map.has_key?(row, :toggle) or Map.has_key?(row, :pill) do
      {self(), String.to_atom(prefix <> Integer.to_string(i))}
    end
  end

  @doc """
  The word a row wears where a control would be.

  `pgettext/2` for *Allowed* and not a bare msgid, for the reason
  `permission_rows/1` gives about *Allow*. The two are two letters apart in
  English and a different word in Persian — اجازه is what the button asks for,
  مجاز is what the row then is — and `mix gettext.merge` fuzzy-matches msgids
  this short, so a shared context is what keeps them from collapsing into each
  other.

  The `""` stays an empty binary and is not a msgid. It is the *absence* of a
  label rather than a blank one, `state_mark/1` matches on it literally, and a
  translated empty string would stop matching.
  """
  def state_label(:granted), do: pgettext("permission", "Allowed")

  def state_label(:unknown),
    do: Kati.Screens.Account.state_label(:unknown, Kati.Permissions.platform_answers?())

  def state_label(_state), do: ""

  @doc """
  What an unanswered row says, given whether this platform answers at all.

  *Not available here* only where it is true — a host, or a build with no
  bridge. On Android an `:unknown` is a read taken before the native half could
  answer (N17), and saying *not available* there stated a fact about the phone
  that the next read contradicted. *Checking…* says only that the answer has
  not come; `settle/2` and `handle_kati/3` are what bring it.

  `pgettext/2` under the `permission` context, beside *Allow* and *Allowed*,
  for the reason `state_label/1` gives: the catalogue already holds a
  *Checking…* under `release watcher`, and a bare msgid this short is what
  `mix gettext.merge` fuzzy-matches.
  """
  @spec state_label(:unknown, boolean()) :: String.t()
  def state_label(:unknown, true), do: pgettext("permission", "Checking…")
  def state_label(:unknown, false), do: gettext("Not available here")

  @doc """
  A granted permission's trailing state: mono, quiet, and not a control.

  An empty label draws nothing at all rather than an empty pill.

  `Kati.Locale.mono_face/1` and not the literal `"mono"`: `kati_mono.ttf`
  carries no Persian glyph, so مجاز set in it reaches Android's substitute
  face. The arity-1 form because the label arrives here as a value — the
  question goes to the string's own script, which answers `"mono"` for both of
  today's labels in English and Vazirmatn for both of them in Persian.
  """
  def state_mark(""), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def state_mark(label) do
    ~MOB"""
    <Text
      text={label}
      font_family={Kati.Locale.mono_face(label)}
      text_size={10.5}
      text_color={Palette.rail_idle()}
      max_lines={1}
    />
    """
  end

  @doc """
  The **Allow** button a never-asked permission carries instead of a switch.

  `Kati.Components.MishkaPill`, now that the pill takes a `height`, per-edge
  padding and a numeric `text_size` — 30 tall, 15 of radius, 12 of side padding
  and an 11.5pt semibold label are the five numbers the drawing gives, and none
  of them was expressible before. It is the same recipe as
  `Kati.UI.SettingsList.action_pill/1`, which is the point: the drawing draws
  one paper button and this screen should not draw a second one.

  ## `padding: 0` is load-bearing

  The pill pads before it sizes, and its `padding` default is `:space_sm`. Left
  alone that token is the fallback for the two edges this does not name, so a
  `height: 30` pill would measure 30 plus two paddings. `padding: 0` makes the
  vertical fallback zero; the bridge's `hasEdge` arm then resolves top and
  bottom to `uniform ?: 0`, which is the same `Modifier.padding` call the
  hand-rolled `Row` produced by writing no vertical padding at all.

  ## Why the pixels do not move

  The container changes from a `Row` to a `Box`, and both build the same
  modifier chain — `nodeModifier` is one function for every node type, so the
  background, the radius, the padding and the height are applied identically.
  What differs is how the container hugs and where its content sits:

    * a `Row` hugs its width; a `Box` hugs only when told, and MishkaPill's root
      passes `fill_width={false}`, which fence K-17 now honours in the bridge's
      box branch (`hugs = boolProp(props, "fill_width") == false`). Same width;
    * the `Row` centred its child with `verticalAlignment`; the `Box` centres it
      with `align: :center`. Same 30pt box, same centred label;
    * the label gains two wrappers — MishkaPill's body `Row`, and the empty
      `<Row />` that stands in for the ✕ when `with_remove` is false. Both hug,
      the empty one measures 0x0, and a `Row` given no `align` already defaults
      to `Alignment.CenterVertically` (`rowAlignProp`), so neither shifts
      anything.

  `max_lines: 1` is the component's own and matches what this passed: a Compose
  `Text` squeezed narrower than its content wraps character by character, so a
  pill that does not quite fit its row would render as a stack of letters.
  """
  def pill(label) do
    MishkaPill.pill(
      label: label,
      background: Palette.paper(),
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
  The design's own switch, as `Kati.Components.MishkaSwitch` in `render: :box`.

  46x28 with a 22pt thumb and a 3pt inset — the drawing's numbers, passed
  rather than rebuilt. `thumb_offset/4` owns the placement and resolves to
  -9 off and +9 on, which is the 3..25 / 21..43 span the 40pt inner Row and its
  weighted Spacers used to produce.

  The moduledoc used to explain, correctly, why the component was no help here.
  `render: :box` is the answer to it: it draws a track `Box` carrying a thumb
  `Box` and takes the metrics as props, so Material's fixed 52x32 is no longer
  the only shape the component can produce. Both notes are corrected rather
  than deleted, because the reason `render: :toggle` is still the default is
  the same reason they were written.

  No `on_toggle`: `row/4` puts the tap on the whole row, so the switch is
  drawing only — see the comment there.
  """
  def toggle(on?) do
    MishkaSwitch.switch(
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
      # colours stay ONE token — the drawing's thumb does not change colour,
      # only the track does, and that has to stay true in dark.
      track_on_color: Palette.ink_fill(),
      track_off_color: Palette.track_off(),
      thumb_on_color: Palette.on_ink(),
      thumb_off_color: Palette.on_ink(),
      thumb_shadow: "0 1 3 0 #4D1A1917"
    )
  end

  @doc """
  The cream card claiming there is nothing to switch off.

  The sentence is `Kati.Account.Sample.account/0`'s and arrives as a value, so
  its msgid belongs to that module. The paragraph's measure is this one's:
  `Kati.Locale.leading/1`, because three lines of Vazirmatn at Plus Jakarta's
  1.55 touch, and the note is the longest paragraph on the page.
  """
  def privacy(a) do
    ~MOB"""
    <Column fill_width={true}>
      <MishkaCard
        direction={:row}
        background={Palette.cream()}
        corner_radius={20}
        padding={16}
        align={:top}
      >
        {Kati.UI.symbol("lock", size: 18, color: Palette.gold_icon())}
        <Spacer size={11} />
        <Text
          text={a.privacy_note}
          text_size={12.5}
          line_height={Kati.Locale.leading(1.55)}
          text_color={Palette.cream_body()}
          weight={1.0}
        />
      </MishkaCard>
      <Spacer size={14} />
    </Column>
    """
  end

  @doc """
  The `rgba(26,25,23,.07)` rule between two rows.

  `Kati.Components.MishkaSeparator` is what a 1px rule between rows is, so the
  rule is its — with `render: :box`, which is the word that makes it match.

  ## Why `render: :box`

  The component's default `:divider` maps to Material3's `HorizontalDivider`,
  which is **not** `Box(fillMaxWidth().height(t).background(c))` as this file
  previously claimed but an antialiased `drawLine`. At this device's 2.6875x a
  1dp rule gets a 3px canvas and a 2.6875px stroke centred in it, so the last
  pixel row lands at ~69% coverage — a full-width row 4-5/255 lighter than the
  two above it. The drawing paints a flat 7% hairline, and no `color` or
  `thickness` recovers that, because the softness lives in the primitive.

  `render: :box` builds

      <Box fill_width={true} height={1} background={0x121A1917}>
        <Spacer size={1} />
      </Box>

  — the same three modifiers this file wrote by hand before adopting the
  component. The `Spacer` is an iOS workaround for `MobBox` dropping a Box's
  `height` when it has no `width`; on Android the Box's own `height` pins the
  rule and `MobSpacer` paints nothing.

  The 7% survives because `color` is an ARGB int: it is in the renderer's
  `@color_props` whitelist and an integer reaches `colorProp` untouched.
  """
  def hairline(false), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def hairline(true),
    do: MishkaSeparator.separator(color: Palette.hairline(), thickness: 1, render: :box)

  @doc "The list a tap leaves behind, with the tapped row flipped."
  @spec flip([map()], String.t()) :: [map()]
  def flip(rows, index) do
    List.update_at(rows, String.to_integer(index), &Kati.Screens.Account.flipped/1)
  end

  @doc """
  Raise the OS dialog for the permission row at `index`.

  Only where Android will still show it. `Kati.Permissions.affordance/1`
  answers `:settings` for a permanently refused permission and
  `permission_rows/1` already draws that row a *Settings* pill instead of an
  *Allow* one — and nothing launches a system-settings intent, the same wall
  `Kati.Screens.NotificationsHelp` states. So that row stays a row that says
  where to go rather than a button that silently does nothing, which is the
  distinction this screen's own permission group was built around.

  `Kati.Permissions.note_asked/1` runs BEFORE the request, for
  `Kati.Screens.PickSections.ask_for_calendar/1`'s reason:
  `Mob.Permissions.request/2` raises where there is no bridge, and a note
  written after it never runs — losing the record exactly where it is easiest
  to lose. That record is what tells `:unasked` from `:blocked`.

  Nothing is assigned. The answer arrives as `{:permission, capability, _}`,
  the rows are read from the platform on every render, and the shell's
  generated `handle_info(_message, socket)` catch-all is what receives it — a
  re-render off the current status rather than a remembered boolean, which is
  `Kati.Permissions`' whole argument.
  """
  @spec ask(Mob.Socket.t(), String.t()) :: Mob.Socket.t()
  def ask(socket, index) do
    row = Enum.at(socket.assigns.account.permissions, String.to_integer(index))

    case row && Kati.Permissions.affordance(Kati.Permissions.status(row.capability)) do
      :allow ->
        Kati.Permissions.note_asked(row.capability)
        Mob.Permissions.request(socket, row.capability)

      _other ->
        socket
    end
  rescue
    # The host has no OS to answer, and `request/2` raises there. Screen 40 is
    # rendered by four sweeps on a laptop; a raising tap would fail them all.
    _error -> socket
  end

  @doc """
  What one row becomes when it is tapped.

  Granting a never-asked permission turns the pill into the switch the drawing
  gives an already-granted one — the moduledoc's rule run forwards.

  A row that prints its own state as its subtitle has to keep the two in step,
  or the switch says one thing and the word under it says the other.

  ## The subtitle is no longer rewritten, and the comparison is no longer a guard

  Two defects, both of the same kind — a LABEL doing a key's work — and both
  found while folding this screen for `:fa`:

    * the pill clause used to overwrite the subtitle with a hardcoded *"Only
      when you turn one on"*. That literal was the survivor of an older
      Notifications row that read *"Not yet asked · Only when you turn one
      on."*; `Kati.Account.Sample` dropped the first half some time ago, so the
      rewrite's whole remaining effect was to delete the full stop from a
      sentence the sample already says correctly — and to put a second English
      copy of that sentence in a file that cannot translate it, since the
      msgid belongs to the module that owns the words. The clause now changes
      the control and leaves the copy alone;

    * `when sub in ["On", "Off"]` was a guard, which `gettext/1` cannot live
      in — it is a function call. It had to move for a reason that outlives
      that one: a translated label stops being a key. Under `:fa` the row reads
      روشن, the guard would never match, the switch would flip and the word
      beneath it would not. That is mishka-group/kati#103's recurring defect,
      the one `Kati.Settings.Sample`'s moduledoc names, and the comparison is
      now against the same two msgids the row is drawn with.
  """
  @spec flipped(map()) :: map()
  def flipped(%{pill: _} = row) do
    row
    |> Map.delete(:pill)
    |> Map.put(:toggle, true)
  end

  def flipped(%{toggle: on?, sub: sub} = row) do
    next = not on?
    on = Kati.Screens.Account.switch_label(true)
    off = Kati.Screens.Account.switch_label(false)

    if sub in [on, off] do
      %{row | toggle: next, sub: if(next, do: on, else: off)}
    else
      %{row | toggle: next}
    end
  end

  def flipped(%{toggle: on?} = row), do: %{row | toggle: not on?}
  def flipped(row), do: row

  @doc """
  The word a row that states its own switch position wears.

  `pgettext/2` and not two bare msgids: *On* and *Off* are two letters and
  three, `mix gettext.merge` fuzzy-matches at that length, and روشن is already
  the app's word for the **Light** theme in `Kati.Settings.Sample.theme_options/0`
  — one Persian word for two unrelated English ones is exactly what a context
  is for.
  """
  @spec switch_label(boolean()) :: String.t()
  def switch_label(true), do: pgettext("switch", "On")
  def switch_label(false), do: pgettext("switch", "Off")

  @doc """
  One clause per list rather than per row: the tag carries the index.

  A sixth permission is a line in `Kati.Account.Sample` and nothing here.
  """
  @impl true
  def handle_tap(tag, socket) do
    case Atom.to_string(tag) do
      # The Allow pill, which until now flipped a `Kati.Account.Sample` row that
      # `permission_rows/1` then threw away: that function rebuilds every row
      # from `Kati.Permissions.status/1` on each render and keeps none of the
      # `:pill`/`:toggle` the flip wrote, so the only control on this page that
      # is supposed to change what Kati may do changed nothing at all — not the
      # OS, and not even the picture of the OS.
      #
      # The call is `Kati.Screens.PickSections.ask_for_calendar/1`'s, which has
      # made it since #82. This matters more than one row: screen 02's
      # locked-out card sends a user who declined during onboarding here and
      # nowhere else, so with this dead there was no way back into the calendar
      # at all.
      "perm_" <> i ->
        {:noreply, Kati.Screens.Account.ask(socket, i)}

      # The third storage row. It carried a chevron and no tap — this page's
      # own rule says a chevron means *leads elsewhere* — and nowhere is
      # exactly where it led. It opens the backup screen, which is the action
      # the card above it describes: moving to a new phone means moving the
      # file.
      "storage_2" ->
        {:noreply, Mob.Socket.push_screen(socket, Kati.Screens.Backup)}

      # *Delete everything*, which used to flip a picture of a toggle. The
      # confirm comes first; `:confirm_wipe` below is the only thing that
      # deletes.
      "data_0" ->
        {:noreply, Mob.Socket.assign(socket, :confirming_wipe, true)}

      "data_" <> _i ->
        {:noreply, socket}

      "cancel_wipe" ->
        {:noreply,
         socket
         |> Mob.Socket.assign(:confirming_wipe, false)
         |> Mob.Socket.assign(:wipe_error, nil)}

      "confirm_wipe" ->
        {:noreply, Kati.Screens.Account.confirm_wipe_action(socket)}

      _ ->
        {:noreply, socket}
    end
  end

  @doc """
  The delete itself, behind the dialog's own button.

  One transaction in `Kati.Account.wipe!/0`, and Home on success: the page has
  nothing left to draw, and a screen still listing the shelf that was just
  deleted would be a picture of a phone that no longer exists.
  """
  def confirm_wipe_action(socket) do
    case Kati.Account.wipe!() do
      :ok ->
        Mob.Socket.reset_to(socket, Kati.Screens.Home)

      {:error, reason} ->
        socket
        |> Mob.Socket.assign(:confirming_wipe, true)
        |> Mob.Socket.assign(:wipe_error, Kati.Write.message({:error, reason}))
    end
  end
end
