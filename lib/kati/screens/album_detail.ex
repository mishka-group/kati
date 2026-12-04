defmodule Kati.Screens.AlbumDetail do
  @moduledoc """
  Screen 74 — an album, pushed under Library.

  Screen 66 is a book and this is its shape again rather than a third detail
  idiom — hero, ratings, the user's own words on cream, a history band, one ink
  button. What differs is what an album has that a book does not: a **tracklist
  that is itself a set of counts**, and a listening history dense enough to draw
  as a field rather than as rows.

  ## Drawn with no artwork, on purpose

  The design's own caption: *drawn in its default state: no art, since Cover Art
  Archive coverage is patchy — a paper square carrying the album initial and the
  "Art" placeholder rather than a broken image.* So the square is the default
  rendering and not a fallback, and `Kati.Music.Album.initial/1` fills it. An
  album that does have art draws it in the same 86pt tile.

  ## The dot

  One recency signal on the whole page, and the caption names it: *the dot marks
  a track played today.* Not "recently", not "this week" — today, compared
  against the device's date, which is why `Kati.Music.Track.played_today?/2`
  takes the date as an argument.

  ## No connection state here

  Screen 74 shows no ListenBrainz badge, and the caption says why: *connection
  state belongs to 80*. A per-album scrobble indicator would put the same fact
  in as many places as there are albums, each able to disagree with the others.

  ## Where the data comes from

  `Kati.Music`, through `album/0`. Four reads and never one per band — the
  album, its artist, its tracklist and its listens — for the reason
  `Kati.Screens.Film` takes three. Nothing hands this screen an id, so the
  referent is the shelf's first, and with nothing shelved `Kati.Music.Sample`
  is drawn: the values `test/design/screens/74.html` was captured from.
  """

  use Kati.Screens.Pushed, back: "Library"
  use Gettext, backend: Kati.Gettext

  alias Kati.Music.Album
  alias Kati.Music.Artist
  alias Kati.Music.Listen
  alias Kati.Music.Sample
  alias Kati.Music.Track
  alias Kati.Theme.Palette
  alias Kati.UI
  alias Kati.UI.SettingsList

  # `@secondary` cannot be an attribute: `gettext/1` inside one is evaluated at
  # COMPILE time, so the two labels would freeze in whichever locale the
  # compiler happened to be in. See `secondary/0`.

  # `Kati.Screens.Pushed` puts the push's params on `:params`, and this is the
  # screen reading them. The id is kept in its own assign beside the album, for
  # the reason `Kati.Screens.MealEdit.load/1` keeps `:meal_id`: the album a
  # caller named and the album that was found are two different facts, and the
  # tracklist, its eyebrow and the listen field all have to follow the NAMED
  # one — a row deleted under you draws the drawing and must not fall through
  # to somebody else's tracks.
  def load(socket) do
    id = Map.get(socket.assigns.params || %{}, :album_id)

    socket
    |> Mob.Socket.assign(:album_id, id)
    |> Mob.Socket.assign(:album, album(id))
  end

  @doc """
  The album a write opened from this screen must act on.

  The id the push NAMED, when it named one, and otherwise the id of the album
  that was resolved — which is the shelf's first, and the right target for a
  screen nobody told which record to open. `Map.get/2` on both, because the
  Persian twin builds its own socket and need not carry `:album_id`.

  Copied from `Kati.Screens.BookDetail.target/1`, and it closes the same hole
  one domain over. `album/1` collapses two facts into one value — *nobody named
  an album* and *the named album is gone* both answer `Kati.Music.Sample.album/0`,
  which has no id — so `Log a listen` built from `assigns.album` alone handed
  the sheet `%{}` in BOTH cases, and `%{}` means *the shelf's first* to
  `Kati.Screens.LogListen`. A page drawing the fixture because the record it
  was opened on had been deleted would then credit a play, bump per-track
  counts and move `last_played_on` on a real album the reader is not looking
  at. Keeping the NAMED id separate is what lets that refuse:
  `Kati.Screens.LogListen.save_listen/1` reads `shelved(assigns[:album_id])`,
  and a named-and-missing id is `nil` from `Ash.get/2` and a refusal, where
  named-nothing is still the shelf's first and still correct.
  """
  @spec target(map()) :: String.t() | nil
  def target(assigns) do
    Map.get(assigns, :album_id) || Map.get(assigns, :album, %{})[:id]
  end

  @doc "The album this screen is about: the shelf's first, or the drawing's."
  @spec album() :: map()
  def album, do: album(nil)

  @doc """
  One album by id, shaped — the shelf's first when no id is named.

  Screen 73's sheet reads through this rather than through a reader of its own,
  and that only means anything if the two can be pointed at the same row. An id
  is how they are: the sheet is handed one and asks for it here, so *the album
  the page was showing* and *the album the sheet credits* are one read with one
  argument rather than two calls that agree by luck. See #84.
  """
  @spec album(String.t() | nil) :: map()
  def album(id), do: shelved_album(id) || Sample.album()

  @doc """
  The params that name an album — to this screen, and on to screen 73.

  Here rather than at each caller so the key is spelled once, and here rather
  than on the sheet because two screens now receive it: screen 77's rail names
  an album to this page, and this page names the same album to
  `Kati.Screens.LogListen`. `Kati.Screens.LogListen.params_for/1` delegates, so
  the two cannot drift apart and leave a sheet writing to an album the page
  never mentioned.

  A shaped row carries `:id`; `Kati.Music.Sample.album/0` and the four rows of
  `Kati.Music.Sample.artist_albums/0` do not, and a row with no id — or no row
  at all, which is what a tag matching nothing means — yields `%{}`.
  """
  @spec params_for(map() | nil) :: map()
  def params_for(%{id: id}) when is_binary(id), do: %{album_id: id}
  def params_for(_album), do: %{}

  @doc "The drawing's values, unconditionally."
  @spec drawn_album() :: map()
  def drawn_album, do: Sample.album()

  @doc "The tracklist: the shelved album's, or the drawing's five."
  @spec tracks() :: [map()]
  def tracks, do: tracks(nil)

  @doc """
  One album's tracklist, by id.

  Takes the id for the reason `album/1` does, and the sheet needs it more: the
  ticks screen 73 opens with are per-track, so a tracklist read off a different
  album credits plays to rows that are not on the record in front of you.
  """
  @spec tracks(String.t() | nil) :: [map()]
  def tracks(id) do
    case shelved(id) do
      nil -> Sample.tracks()
      %Album{} = album -> Enum.map(tracks_of(album), &shape_track/1)
    end
  end

  @doc "The tracklist eyebrow, which carries the real count. The no-id answer."
  @spec tracklist_label() :: String.t()
  def tracklist_label, do: tracklist_label(nil)

  @doc """
  One album's tracklist eyebrow, by id.

  Takes the id for the reason `tracks/1` does. The count in the eyebrow and the
  rows under it are the same tracklist, and an eyebrow read off a different
  album says `Tracklist · 11 tracks` over three of them.
  """
  @spec tracklist_label(String.t() | nil) :: String.t()
  def tracklist_label(id) do
    case shelved(id) do
      nil ->
        Sample.tracklist_label()

      %Album{} = album ->
        count = length(tracks_of(album))

        gettext("Tracklist · %{tracks}",
          tracks: ngettext("%{n} track", "%{n} tracks", count, n: Kati.Locale.number(count))
        )
    end
  end

  @doc "The shaped album, or `nil` when nothing is shelved."
  @spec shelved_album() :: map() | nil
  def shelved_album, do: shelved_album(nil)

  @doc """
  One shaped album by id, or `nil` — the shelf's first when no id is named.

  An id that names no row answers `nil` rather than the shelf's head: a record
  deleted under you is not the same fact as an empty shelf, and substituting a
  different album is precisely the swap the id was added to stop.
  """
  @spec shelved_album(String.t() | nil) :: map() | nil
  def shelved_album(id) do
    case shelved(id) do
      nil -> nil
      %Album{} = album -> shaped(album, artist_of(album), tracks_of(album), listens_of(album))
    end
  end

  @doc false
  @spec shelved(String.t() | nil) :: Album.t() | nil
  def shelved(nil) do
    case Ash.read(Album, action: :shelf) do
      {:ok, [album | _rest]} -> album
      _other -> nil
    end
  rescue
    _error -> nil
  end

  def shelved(id) when is_binary(id) do
    case Ash.get(Album, id) do
      {:ok, %Album{} = album} -> album
      _other -> nil
    end
  rescue
    _error -> nil
  end

  defp artist_of(%Album{artist_id: nil}), do: nil

  defp artist_of(%Album{artist_id: id}) do
    case Ash.get(Artist, id) do
      {:ok, artist} -> artist
      _other -> nil
    end
  rescue
    _error -> nil
  end

  @doc """
  One album's play count: the sum of its tracklist's own counts.

  The one place that arithmetic is done, because three screens draw it and they
  are one tap apart. Screen 74 prints `41 plays · 4 this month` under the
  record, screen 77's rail prints `2025 · 41 plays` beside it, and screen 21's
  tile prints `41 PLAYS` over the cover that opens both. A second way of
  counting — the number of `Kati.Music.Listen` rows, say, which is a count of
  *sittings* and not of plays — would put two different numbers on one record
  in one journey, which is `Kati.Screens.Books.rail/2`'s defect in this domain.

  `Kati.Music.Album.plays/1` is the sum; this is the sum plus the read, so a
  caller holding only the row does not have to know which table the counts are
  in.
  """
  @spec play_count(Album.t()) :: non_neg_integer()
  def play_count(%Album{} = album), do: Album.plays(tracks_of(album))

  @doc false
  def tracks_of(%Album{id: id}) do
    Track
    |> Ash.Query.for_read(:for_album, %{album_id: id})
    |> Ash.read()
    |> case do
      {:ok, tracks} -> tracks
      _other -> []
    end
  rescue
    _error -> []
  end

  defp listens_of(%Album{id: id}) do
    Listen
    |> Ash.Query.for_read(:for_album, %{album_id: id})
    |> Ash.read()
    |> case do
      {:ok, listens} -> listens
      _other -> []
    end
  rescue
    _error -> []
  end

  @doc "One album plus what it needs, as the render wants it. Pure, so it is testable."
  @spec shaped(Album.t(), Artist.t() | nil, [Track.t()], [Listen.t()]) :: map()
  def shaped(%Album{} = album, artist, tracks, listens) do
    today = Kati.Time.today()

    %{
      # The row's own id, so the `Log a listen` button can name the record it is
      # about instead of leaving screen 73 to re-read the shelf and guess.
      # `Kati.Music.Sample.album/0` has no id and is not given a `nil` one, so
      # `album[:id]` reads `nil` by absence and the sheet falls back.
      id: album.id,
      # The artist this record points at, carried for the reason `id` above is:
      # the artist row — screen 74's own `Open artist`, and screen 76's هنرمند —
      # has to name the musician the page is about rather than leaving screen 77
      # to take the artist of the shelf's first album. The COLUMN, not
      # `artist.id`: `artist` below is a NAME, which is a label and not an
      # identity — two people can share one, and a screen routed on one would
      # open the wrong page for the pair that did. `Kati.Music.Sample.album/0`
      # has neither field and is not given `nil` ones, so both read `nil` by
      # absence and screen 77 falls back.
      artist_id: album.artist_id,
      title: album.title,
      initial: Album.initial(album),
      artist: artist && artist.name,
      byline: Album.byline(album, artist),
      art_seed: album.art_seed,
      artist_line: artist_line(artist, listens),
      first_heard: date_line(album.first_heard_on),
      last_played: last_played_line(album.last_played_on, today),
      rating: album.rating,
      rating_label: rating_label(album.rating),
      note: album.note,
      note_on: album.note_on && String.upcase(date_line(album.note_on)),
      plays_line: plays_line(tracks, listens, today)
    }
  end

  defp shape_track(%Track{} = track) do
    %{
      position: track.position,
      title: track.title,
      duration: Track.duration(track),
      # The seconds BESIDE the drawn string, not instead of it.
      # `Kati.Screens.LogListen.seconds/1` parsed `4:12` back with
      # `String.to_integer/1` — its own comment called that *cheaper than
      # threading a second representation* — and board 76 draws the same
      # duration as **۴:۱۲**, which that parse raises on. A number is data and
      # a drawn string is copy; mishka-group/kati#103.
      seconds: track.seconds,
      plays: track.plays,
      today?: Track.played_today?(track, Kati.Time.today()),
      counted?: Kati.Screens.AlbumDetail.counted_this_month?(track, Kati.Time.today())
    }
  end

  @doc """
  Whether this track has been played in the calendar month `today` is in.

  Screen 73 draws these rows pre-ticked and in the watched fill, so a second
  tick reads as a second tick rather than as the first. `last_played_on` is the
  only column that could answer it, which means a track played twice this month
  and once last month answers the same as one played once — true either way,
  and the row says *already counted*, not *how many times*.
  """
  @spec counted_this_month?(Track.t(), Date.t()) :: boolean()
  def counted_this_month?(%Track{last_played_on: %Date{} = on}, %Date{} = today),
    do: on.year == today.year and on.month == today.month

  def counted_this_month?(%Track{}, %Date{}), do: false

  # `4 albums · 61h listened`, and each half is dropped rather than zeroed when
  # it has nothing behind it — an artist row that says `0 albums · 0h listened`
  # about somebody you have four records by is worse than no row.
  defp artist_line(nil, _listens), do: nil

  defp artist_line(%Artist{id: id}, listens) do
    albums =
      Album
      |> Ash.Query.for_read(:for_artist, %{artist_id: id})
      |> Ash.read()
      |> case do
        {:ok, list} -> length(list)
        _other -> 0
      end

    hours = Listen.hours_label(Listen.total_minutes(listens))

    ngettext("%{n} album", "%{n} albums", albums, n: Kati.Locale.number(albums)) <>
      " · " <> gettext("%{hours} listened", hours: hours)
  rescue
    _error -> nil
  end

  defp date_line(nil), do: nil
  defp date_line(%Date{} = date), do: Kati.Locale.date(date, :dated)

  # `yesterday` is a word the drawing uses, and it is the only relative form
  # here: two days ago is a date. A relative phrase is only kinder than a date
  # while it is shorter to read, and "3 days ago" is not.
  defp last_played_line(nil, _today), do: nil

  defp last_played_line(%Date{} = on, today) do
    case Date.diff(today, on) do
      0 -> gettext("today")
      1 -> gettext("yesterday")
      _older -> date_line(on)
    end
  end

  defp rating_label(nil), do: nil

  defp rating_label(rating) when is_integer(rating) do
    case rem(rating, 2) do
      0 -> Kati.Locale.number(div(rating, 2))
      _odd -> Kati.Locale.number("#{div(rating, 2)}.5")
    end
  end

  # `41 plays · 4 this month`. The total is the tracklist's, the month is the
  # listens' — two different sources for two different facts, which is the
  # domain's own split and is why neither is derived from the other.
  defp plays_line(tracks, listens, today) do
    total = Album.plays(tracks)
    month = Listen.this_month(listens, today)

    ngettext("%{n} play", "%{n} plays", total, n: Kati.Locale.number(total)) <>
      " · " <> gettext("%{n} this month", n: Kati.Locale.number(month))
  end

  @doc false
  def content(assigns) do
    a = assigns.album
    # The NAMED album, not `a.id`. An id whose row has been deleted answers with
    # the drawing, which carries no id, and re-deriving the id from `a` there
    # would send the tracklist and the field back to the shelf's head — the
    # exact swap the id was added to stop. `Kati.Screens.MealEdit.load/1` keeps
    # `:meal_id` separate for the same reason.
    id = assigns.album_id

    ~MOB"""
    <Scroll>
      <Column
        fill_width={true}
        padding_left={21}
        padding_right={21}
        padding_top={64}
        padding_bottom={40}
      >
        {SettingsList.chrome(nil, 44)}
        {Kati.Screens.AlbumDetail.hero(a)}
        {Kati.Screens.AlbumDetail.artist_row(a)}
        {Kati.Screens.AlbumDetail.dates(a)}
        {UI.eyebrow(Kati.Screens.AlbumDetail.tracklist_label(id))}
        {Kati.Screens.AlbumDetail.tracklist(id)}
        {Kati.Screens.AlbumDetail.dot_note()}
        {UI.eyebrow(Kati.Screens.AlbumDetail.history_label())}
        {Kati.Screens.AlbumDetail.history(a, id)}
        {Kati.Screens.AlbumDetail.note(a)}
        {Kati.Screens.AlbumDetail.actions()}
      </Column>
    </Scroll>
    """
  end

  @doc false
  @spec art_label() :: String.t()
  def art_label, do: Kati.UI.eyebrow_label(gettext("Art"))

  @doc false
  @spec rating_label_caption() :: String.t()
  def rating_label_caption, do: Kati.UI.eyebrow_label(gettext("Your rating"))

  @doc false
  @spec history_label() :: String.t()
  def history_label,
    do: gettext("Listen history · %{n} weeks", n: Kati.Locale.number(13))

  @doc """
  The month the pixel field's last column falls in.

  The drawing writes `MAY` and it was a literal; the field is ninety-one days
  ending TODAY, so the month it ends in is the device's. `Kati.Locale.date/2`
  is the calendar as well as the language.
  """
  @spec field_month() :: String.t()
  def field_month do
    Kati.UI.eyebrow_label(
      Kati.Time.today()
      |> Kati.Locale.date(:short)
      |> String.split(" ")
      |> List.last()
    )
  end

  @doc false
  @spec primary_label() :: String.t()
  def primary_label, do: gettext("Log a listen")

  @doc "The art tile beside the title and byline."
  @spec hero(map()) :: map()
  def hero(a) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="center">
        {Kati.Screens.AlbumDetail.art(a)}
        <Spacer size={15} />
        <Column weight={1.0}>
          <Text
            text={a.title}
            text_size={26}
            font_weight="bold"
            letter_spacing={Kati.Locale.tracking(-0.03)}
            text_color={:on_surface}
            max_lines={2}
          />
          <Spacer size={6} />
          <Text text={a.byline || ""} text_size={13.5} text_color={Palette.muted()} max_lines={1} />
        </Column>
      </Row>
      <Spacer size={20} />
    </Column>
    """
  end

  @doc """
  The paper square with the album's initial, or the artwork when there is any.

  Two clauses, and the first is the default — see the moduledoc. The `Art`
  label under the letter is the drawing's own placeholder text and it stays:
  it is what tells the reader the square is standing in for a cover rather than
  being one.
  """
  @spec art(map()) :: map()
  def art(%{art_seed: nil} = a) do
    ~MOB"""
    <Column
      width={86}
      height={86}
      corner_radius={10}
      background={Palette.placeholder()}
      align="center"
    >
      <Spacer weight={1.0} />
      <Text
        text={a.initial}
        text_size={30}
        font_weight="bold"
        text_align="center"
        text_color={Palette.sub()}
      />
      <Spacer size={2} />
      <Text
        text={Kati.Screens.AlbumDetail.art_label()}
        font_family={Kati.Locale.mono_face()}
        text_size={9.5}
        letter_spacing={Kati.Locale.tracking(0.12)}
        text_align="center"
        text_color={Palette.tertiary()}
      />
      <Spacer weight={1.0} />
    </Column>
    """
  end

  def art(a) do
    case Kati.Design.Images.poster(a.art_seed) do
      nil ->
        art(%{a | art_seed: nil})

      src ->
        ~MOB"""
        <Image src={src} width={86} height={86} corner_radius={10} content_mode="fill" />
        """
    end
  end

  @doc "The artist row, which pushes screen 77, or nothing when the album has no artist."
  @spec artist_row(map()) :: map() | []
  def artist_row(%{artist: nil}), do: []

  def artist_row(a) do
    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.SettingsList.card([
        Kati.UI.SettingsList.row(
          Kati.UI.SettingsList.icon_tile("person"),
          Kati.UI.SettingsList.body(a.artist, a.artist_line),
          Kati.UI.SettingsList.trailing(Kati.UI.SettingsList.chevron()),
          on_tap: {self(), :open_artist}
        )
      ])}
      <Spacer size={20} />
    </Column>
    """
  end

  @doc """
  Two dates and a rating, in screen 07's stat-trio typography with two tiles.

  The caption asks for exactly that: *two dates take the stat-trio typography
  with two tiles, alignment kept*. Keeping the alignment is why the rating sits
  beside them in a third tile rather than in its own band — three tiles is the
  arrangement the typography was drawn for.
  """
  @spec dates(map()) :: map()
  def dates(a) do
    ~MOB"""
    <Column fill_width={true}>
      <Row fill_width={true} align="top">
        <Column weight={1.0}>
          {Kati.Screens.AlbumDetail.stat_tile(gettext("First heard"), a.first_heard || "—")}
        </Column>
        <Spacer size={10} />
        <Column weight={1.0}>
          {Kati.Screens.AlbumDetail.stat_tile(gettext("Last played"), a.last_played || "—")}
        </Column>
      </Row>
      <Spacer size={10} />
      {Kati.Screens.AlbumDetail.rating_tile(a)}
      <Spacer size={24} />
    </Column>
    """
  end

  @doc false
  def stat_tile(label, value) do
    assigns = %{label: label, value: value}

    ~MOB"""
    <Column
      fill_width={true}
      background={Palette.card()}
      corner_radius={18}
      padding={14}
      shadow={Kati.Theme.shadow_card()}
    >
      <Text
        text={Kati.UI.eyebrow_label(@label)}
        font_family={Kati.Locale.mono_face()}
        text_size={9.5}
        letter_spacing={Kati.Locale.tracking(0.12)}
        text_color={Palette.muted()}
      />
      <Spacer size={9} />
      <Text
        text={@value}
        text_size={15}
        font_weight="bold"
        text_color={:on_surface}
        max_lines={1}
        font_family={Kati.Locale.face_prop()}
      />
    </Column>
    """
  end

  @doc false
  def rating_tile(a) do
    ~MOB"""
    <Column
      fill_width={true}
      background={Palette.card()}
      corner_radius={18}
      padding={14}
      shadow={Kati.Theme.shadow_card()}
    >
      <Text
        text={Kati.Screens.AlbumDetail.rating_label_caption()}
        font_family={Kati.Locale.mono_face()}
        text_size={9.5}
        letter_spacing={Kati.Locale.tracking(0.12)}
        text_color={Palette.muted()}
      />
      <Spacer size={9} />
      <Row fill_width={true} align="center">
        {Kati.Screens.BookDetail.stars(a.rating)}
        <Spacer size={9} />
        <Text
          text={a.rating_label || "—"}
          font_family={Kati.Locale.mono_face(a.rating_label || "—")}
          text_size={13}
          text_color={:on_surface}
          max_lines={1}
        />
      </Row>
    </Column>
    """
  end

  @doc "The tracklist, in running order. The no-id answer."
  @spec tracklist() :: map()
  def tracklist, do: tracklist(nil)

  @doc "One album's tracklist, in running order, by id."
  @spec tracklist(String.t() | nil) :: map()
  def tracklist(id) do
    rows =
      id
      |> Kati.Screens.AlbumDetail.tracks()
      |> Enum.map(&Kati.Screens.AlbumDetail.track_row/1)

    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.SettingsList.card(rows)}
      <Spacer size={10} />
    </Column>
    """
  end

  @doc false
  def track_row(t) do
    SettingsList.row(
      ~MOB"""
      <Text
        text={Kati.Locale.number(t.position)}
        font_family={Kati.Locale.mono_face(Kati.Locale.number(t.position))}
        text_size={11.5}
        text_color={Kati.Theme.Palette.tertiary()}
        width={22}
      />
      """,
      ~MOB"""
      <Row fill_width={true} align="center">
        <Text
          text={t.title}
          text_size={13.5}
          font_weight="semibold"
          text_color={:on_surface}
          max_lines={1}
          weight={1.0}
        />
        <Spacer size={10} />
        <Text
          text={t.duration || ""}
          font_family={Kati.Locale.mono_face(t.duration || "")}
          text_size={11.5}
          text_color={Kati.Theme.Palette.muted()}
        />
      </Row>
      """,
      SettingsList.trailing(Kati.Screens.AlbumDetail.track_trailing(t))
    )
  end

  @doc false
  def track_trailing(t) do
    assigns = %{plays: Kati.Locale.number(t.plays), today?: t.today?}

    ~MOB"""
    <Row align="center">
      {Kati.Screens.AlbumDetail.dot(@today?)}
      <Text
        text={@plays}
        font_family={Kati.Locale.mono_face(@plays)}
        text_size={12}
        text_color={Kati.Theme.Palette.sub()}
        width={22}
        text_align="right"
      />
    </Row>
    """
  end

  @doc false
  def dot(false), do: ~MOB"<Box width={0} height={0} fill_width={false} />"

  def dot(true) do
    ~MOB"""
    <Row align="center">
      <Box width={5} height={5} corner_radius={3} background={Kati.Theme.Palette.accent()} />
      <Spacer size={7} />
    </Row>
    """
  end

  @doc """
  The line that explains the dot.

  Drawn because the dot is the page's only recency signal and an unexplained
  coloured dot beside a number reads as an alert. `Kati.UI.SettingsList.note/2`
  is the same `info` row screen 27 uses.
  """
  @spec dot_note() :: map()
  def dot_note do
    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.SettingsList.note("info", gettext("The dot marks a track played today — the only recency signal here"))}
      <Spacer size={24} />
    </Column>
    """
  end

  @doc """
  The 13-week pixel field, matching screens 22 and 47.

  Thirteen weeks because that is what those two draw and the caption pins it —
  a field that is one length on the habits page and another here would be two
  different units of "recently" in one app.
  """
  @spec history(map()) :: map()
  def history(a), do: history(a, nil)

  @doc "The same band for one album by id — `history/1` when no id is named."
  @spec history(map(), String.t() | nil) :: map()
  def history(a, id) do
    ~MOB"""
    <Column fill_width={true}>
      <Column
        fill_width={true}
        background={Palette.card()}
        corner_radius={20}
        padding={15}
        shadow={Kati.Theme.shadow_card()}
      >
        {Kati.Screens.AlbumDetail.field_rows(id)}
        <Spacer size={11} />
        <Row fill_width={true} align="center">
          <Text
            text={Kati.Screens.AlbumDetail.field_month()}
            font_family={Kati.Locale.mono_face()}
            text_size={9.5}
            letter_spacing={Kati.Locale.tracking(0.12)}
            text_color={Palette.muted()}
          />
          <Spacer weight={1.0} />
          <Text
            text={a.plays_line}
            font_family={Kati.Locale.mono_face(a.plays_line)}
            text_size={11}
            text_color={Palette.sub()}
            max_lines={1}
          />
        </Row>
      </Column>
      <Spacer size={24} />
    </Column>
    """
  end

  @doc """
  The field's intensities, one per day over thirteen weeks.

  Read from the listens where there are any: a day with a sitting is lit at a
  strength that follows its minutes, so a long evening reads darker than a
  passing play. With nothing stored the drawing's own field is used, which is
  what `Kati.Music.Sample` is for.
  """
  @spec field() :: [non_neg_integer()]
  def field, do: field(nil)

  @doc "One album's field, by id — `field/0`'s answer when no id is named."
  @spec field(String.t() | nil) :: [non_neg_integer()]
  def field(id) do
    case shelved(id) do
      nil ->
        Sample.listen_field()

      %Album{} = album ->
        today = Kati.Time.today()
        by_day = Map.new(listens_of(album), &{&1.listened_on, &1.minutes || 0})

        for offset <- 90..0//-1 do
          case Map.get(by_day, Date.add(today, -offset)) do
            nil -> 0
            minutes when minutes >= 45 -> 3
            minutes when minutes >= 20 -> 2
            _short -> 1
          end
        end
    end
  end

  @doc """
  The cream card, or nothing.

  Same rule as screens 08 and 66: cream marks the user's own words, so an album
  nobody has written about has no warm rectangle waiting for one.
  """
  @spec note(map()) :: map() | []
  def note(%{note: nil}), do: []

  def note(a) do
    ~MOB"""
    <Column fill_width={true}>
      {Kati.UI.eyebrow(gettext("Your note"))}
      <Column fill_width={true} background={Palette.cream()} corner_radius={22} padding={17}>
        <Text
          text={a.note}
          text_size={14}
          line_height={Kati.Locale.leading(1.45)}
          text_color={Palette.cream_body()}
        />
        <Spacer size={8} />
        <Text
          text={a.note_on || ""}
          font_family={Kati.Locale.mono_face(a.note_on || "")}
          text_size={10.5}
          letter_spacing={Kati.Locale.tracking(0.12)}
          text_color={Palette.cream_meta()}
        />
      </Column>
      <Spacer size={24} />
    </Column>
    """
  end

  @doc "The two secondary actions — screen 66's row with one fewer."
  @spec secondary() :: [{String.t(), String.t(), atom()}]
  def secondary,
    do: [{"star", gettext("Rate"), :rate}, {"bookmarks", gettext("Add to list"), :add_to_list}]

  @doc "One ink button and two circular seconds — screen 66's row with one fewer."
  @spec actions() :: map()
  def actions do
    seconds =
      Kati.Screens.AlbumDetail.secondary()
      |> Enum.map(fn {icon, label, tag} -> Kati.Screens.BookDetail.second(icon, label, tag) end)
      |> Enum.intersperse(~MOB"<Spacer size={10} />")

    ~MOB"""
    <Column fill_width={true}>
      <Row
        fill_width={true}
        height={52}
        corner_radius={26}
        background={Palette.ink_fill()}
        align="center"
        on_tap={{self(), :log_listen}}
      >
        <Spacer weight={1.0} />
        <Text
          text={Kati.Screens.AlbumDetail.primary_label()}
          text_size={15}
          font_weight="bold"
          letter_spacing={Kati.Locale.tracking(-0.01)}
          text_color={Palette.on_ink()}
        />
        <Spacer weight={1.0} />
      </Row>
      <Spacer size={12} />
      <Row fill_width={true}>
        {seconds}
      </Row>
    </Column>
    """
  end

  @doc """
  The field itself: ninety-one 8pt cells, chunked at 27 to the row.

  Twenty-seven because that is what fits between the card's own padding at
  8 + 4, and it is the same chunk screen 47 uses — two fields drawn the same
  size in one app that wrapped at different counts would read as two units.

  `Kati.UI.pixel_field/2` is the wrong recipe here and deliberately not reused:
  its cells are 15pt on a 3pt gap with a four-step ramp, which is screen 07's
  contribution grid. This is a five-step ramp at 8pt on 4. Same idea, different
  drawing.
  """
  @spec field_rows() :: map()
  def field_rows, do: field_rows(nil)

  @doc "One album's field, chunked — `field_rows/0`'s answer when no id is named."
  @spec field_rows(String.t() | nil) :: map()
  def field_rows(id) do
    rows = Enum.chunk_every(Kati.Screens.AlbumDetail.field(id), 27)

    ~MOB"""
    <Column fill_width={true}>
      {Enum.map(rows, fn row -> Kati.Screens.AlbumDetail.field_row(row) end)}
    </Column>
    """
  end

  @doc false
  def field_row(row) do
    ~MOB"""
    <Column>
      <Row>
        {row |> Enum.map(&Kati.Screens.AlbumDetail.cell/1) |> Enum.intersperse(~MOB"<Spacer size={4} />")}
      </Row>
      <Spacer size={4} />
    </Column>
    """
  end

  @doc false
  def cell(level) do
    tone = Sample.tone(level)

    ~MOB"""
    <Box width={8} height={8} corner_radius={2} background={tone} />
    """
  end

  # The sheet is handed the id of the album this page is drawing. Screen 73 used
  # to re-read the shelf and take its first row, so a page opened on the third
  # album credited the play — and bumped the track counts — on the first (#84).
  #
  # Through `target/1` and not off `socket.assigns.album`, which is the second
  # half of that fix and the one the first build missed: the album this page
  # RESOLVED is the drawing whenever the id it was NAMED has been deleted, the
  # drawing has no `:id`, and `%{}` sends the sheet back to the shelf's first.
  # `target/1`'s doc has the whole of it.
  @doc """
  This page's member tuple for a list, or `nil` for a drawn fixture.

      iex> Kati.Screens.AlbumDetail.member(%{id: "abc"})
      {:album, "abc"}

      iex> Kati.Screens.AlbumDetail.member(%{title: "Drawn"})
      nil
  """
  @spec member(map()) :: {atom(), String.t()} | nil
  def member(%{id: id}) when is_binary(id), do: {:album, id}
  def member(_drawn), do: nil

  @doc false
  def handle_tap(:log_listen, socket),
    do:
      {:noreply,
       Mob.Socket.push_screen(
         socket,
         Kati.Screens.LogListen,
         Kati.Screens.LogListen.params_for(%{id: Kati.Screens.AlbumDetail.target(socket.assigns)})
       )}

  # The artist row names the person the page is drawing. Screen 77 used to
  # re-derive its subject from `Ash.read(Album, action: :shelf)`'s head, so an
  # album detail opened on the third record sent you to the FIRST record's
  # artist — #84's defect one row up from the sheet it was found in.
  def handle_tap(:open_artist, socket),
    do:
      {:noreply,
       Mob.Socket.push_screen(
         socket,
         Kati.Screens.ArtistDetail,
         Kati.Screens.ArtistDetail.params_for(socket.assigns.album)
       )}

  # Screen 180, and the album this page is drawing — through `target/1` for the
  # reason `:log_listen` above goes through it, and to screen 180 rather than
  # screen 33 because 33 is a sheet about a `Kati.Media.Watch`.
  #
  # `Kati.ScreenParamsSweepTest` carried this door on `@bare_pushes` with the
  # whole argument written out: *the only key `Kati.Screens.Rating` reads is
  # `:tracked_title_id`, and an album id put in that key would name a row
  # `Ash.get/2` can never find — making 33 rate an album is a screen build, not
  # a params fix.* This is that build, so the line comes off that list.
  def handle_tap(:rate, socket),
    do:
      {:noreply,
       Mob.Socket.push_screen(
         socket,
         Kati.Screens.RateAlbum,
         Kati.Screens.RateAlbum.params_for(%{id: Kati.Screens.AlbumDetail.target(socket.assigns)})
       )}

  # Board 334: the sheet over this page, carrying this album.
  def handle_tap(:add_to_list, socket) do
    album = socket.assigns.album || %{}

    {:noreply,
     Kati.Lists.Door.open(socket, Kati.Screens.AlbumDetail.member(album), Map.get(album, :title))}
  end

  def handle_tap(_tag, socket), do: {:noreply, socket}
end
