defmodule Kati.Backup.Catalog do
  @moduledoc """
  What goes in a backup, what stays out, and why — in one list.

  This module is the answer to #64's first requirement: *"Enumerate every Ash
  resource and mark each `:backup` / `:cache` / `:secret`."* It is a literal
  table rather than something derived, because "is this the user's own work?"
  is a judgement about meaning that no introspection can make. What **is**
  derived is the column list of each backed-up table, read from the resource
  itself — so a new column is in the backup the day it exists, and cannot be
  forgotten.

  `Kati.BackupCatalogTest` fails the build if a resource in any domain is
  missing from both lists, so a resource added in a later round cannot quietly
  fall out of the backup.

  ## The classification test

  A table is **`:backup`** when a row in it can hold something the user
  authored — typed, ticked, rated, planned, corrected — that no network and no
  re-seed can reproduce. Everything else is out:

    * **`:cache`** — third-party metadata behind a `fetched_at` eviction sweep.
      Restoring it would be restoring someone else's data, months after the
      terms it was fetched under allowed it to be kept, and it re-fetches on
      its own. `Kati.Media.CachedTitle` and `Kati.Meals.LicensedFood`.
    * **`:bundled`** — the CC0 corpus shipped in `priv/`. Identical on every
      install, so a copy in the file is bytes for nothing.
    * **`:internal`** — a development spike, a table Mob owns, or sync
      machinery the device rebuilds for itself from the rows that *are*
      carried.
    * **`:device_bound`** — a *column*, not a table: an opaque handle into a
      keystore this device has and the next one does not.

  "Sync machinery" is where the line inside `Kati.Sync` falls, and it falls
  between the two tables rather than around the domain. `Kati.Sync.OutboxEntry`
  is a queue of intentions whose every column is true only of this device and
  this session, and the edits in it are already applied to `events`, which is
  carried. `Kati.Sync.RejectedChange` is the opposite: it is the losing half of
  a conflict, held so the user can put it back, and its `properties` are
  property values **the user typed**. Nothing re-fetches them. Dropping them
  from the backup would make a restore finish the job the merge deliberately
  refused to do, so it is `:backup` — at the cost of `schema_version` 2 and the
  `Kati.Backup.Upgrade` step that lets a version-1 file go on opening.

  ## Dropped columns, and why that is not silent loss

  Three columns are written as `null` into the payload:

    * `recipe_ingredients.bundled_food_id` and `recipe_ingredients.licensed_food_id`
      point into tables the backup does not carry, and SQLite enforces foreign
      keys, so a restore would fail on the reference. What is lost is
      **provenance only** — the ingredient row carries its own name, amount,
      unit, aisle and all seven nutrition figures, so the recipe restores whole
      and correct.
    * `calendar_accounts.credentials_ref` is a handle into the device keystore
      (#55). Carrying it would restore an account that claims a key the new
      phone has never seen.

  Every one of them is counted into the manifest's `dropped_columns`, so the
  loss is stated in the file rather than discovered later. Any attribute marked
  `sensitive?: true` is dropped by the same mechanism, automatically.

  ## Insert order

  `entries/0` is in foreign-key order: a parent is always before its children,
  and a `:replace` restore deletes in exactly the reverse. `Kati.BackupCatalogTest`
  proves the order rather than trusting the comment, by walking each resource's
  `belongs_to` relationships.
  """

  alias Kati.Backup.Error

  @format "kati.backup"
  @format_version 1

  # Bump this — and the fingerprint in `Kati.BackupCatalogTest` — whenever a
  # backed-up column is added, removed, renamed, or changes encoding. The test
  # is what makes the rule real: it fails on the change, not on the next
  # restore of a file the change silently broke.
  #
  #   * **1** — the first format.
  #   * **2** — `sync_rejected_changes` joined the backup. A version-1 file has
  #     no such member, so `Kati.Backup.Upgrade`'s 1 -> 2 step supplies an empty
  #     one before anything looks for it.
  #   * **10** — `recipes` gained `bookmarked` with screen 45's disc. Nothing
  #     moves, for the same reason 8 -> 9 moves nothing: a missing column takes
  #     the attribute default, where a missing table would raise.
  #   * **11** — `tracked_titles` gained `private`, which screen 98's share card
  #     reads: *Hide titles I marked private* was a switch with nothing to
  #     mark. Nothing moves, for 10's reason — a version-10 file has no such
  #     column and every row takes the attribute default of `false`, which is
  #     what a title nobody has marked is.
  #   * **14** — `media_events` arrived: what happened to a title, in the order
  #     it happened. A version-13 file has none and none can be derived — a
  #     status column says where a title is, never when it got there — so a
  #     restored 13 has a history that starts on the day it was upgraded.
  #   * **15** — `tracked_titles` gained `anime_override` and `cached_titles`
  #     gained `original_language`: the two columns board 152's anime rules
  #     need, and had neither. Nothing moves, for 10's reason — a version-14
  #     file has no such columns and every row takes the attribute default,
  #     which for `anime_override` is `NULL`: *I have not said*, and that is
  #     the truth about every title written before there was anywhere to say
  #     it.
  #   * **18** — `followed_authors` arrived: the people whose next book you
  #     want to hear about (board 307). It has no parent, and nothing derives
  #     it — an author is a free string on `books` and following one is a
  #     statement the reader made, so a version-17 file restores with nobody
  #     followed, which is what that device had.
  #   * **17** — `list_memberships` gained `book_id` and `album_id`, and
  #     `tracked_title_id` became nullable: a list holds a film, a series, a
  #     book or an album (board 332). Exactly one of the three is set, and the
  #     store holds that with a CHECK.
  #   * **16** — `lists` and `list_memberships` arrived: hand-made lists and
  #     what is in them. A version-15 file has neither and neither can be
  #     derived, so a restored 15 has no lists — which is what that device had.
  #   * **19** — `tracked_titles` gained `numbering`: how the reader wants a
  #     show's episodes counted (screens 34 and 153). Nothing moves, for 10's
  #     reason — a version-18 row takes `NULL`, *I have not said*, and inherits
  #     `Kati.Media.Numbering.default/1`, which is what that device showed.
  #   * **20** — `events` gained `tracked_title_id` and `alarm_minutes` (#124):
  #     the title a scheduled watch is for, and its reminder. Nothing moves —
  #     a version-19 row takes `NULL` for both, an event with no title and no
  #     reminder, which is what every event was on that device.
  #   * **21** — `tracked_titles` gained `watch_on`: the service a title is
  #     watched on. A version-20 row takes `NULL`, a title nobody placed.
  #   * **22** — `health_medications` gained `days`: the weekdays a prescription
  #     falls on. A version-21 row takes `[]`, every day — see `due_on?/2`.
  @schema_version 23

  # Every domain whose resources must be classified. Not read from
  # `:ash_domains`: that key is host-only config and is `nil` on a phone
  # (`Kati.Runtime`'s moduledoc), so a device-side check would silently pass by
  # finding nothing.
  @domains [
    Kati.Books,
    Kati.Calendars,
    Kati.Media,
    Kati.Meals,
    Kati.Goals,
    Kati.Habits,
    Kati.Health,
    Kati.Lists,
    Kati.Money,
    Kati.Music,
    Kati.Notifications,
    Kati.Services,
    Kati.Sync
  ]

  @entries [
    %{table: "calendar_accounts", resource: Kati.Calendars.Account, drop: [:credentials_ref]},
    %{table: "calendars", resource: Kati.Calendars.Calendar, drop: []},
    %{table: "events", resource: Kati.Calendars.Event, drop: []},
    %{table: "event_occurrence_overrides", resource: Kati.Calendars.Override, drop: []},
    %{table: "sync_rejected_changes", resource: Kati.Sync.RejectedChange, drop: []},
    # A habit is a name somebody wrote and a tick per day they kept it. Nothing
    # regenerates either, and a streak is a count over those ticks — a restore
    # that dropped them would reset every streak on screen 22 to nothing,
    # silently, on the one operation the reader runs because they lost a phone.
    %{table: "habits", resource: Kati.Habits.Habit, drop: []},
    %{table: "habit_ticks", resource: Kati.Habits.Tick, drop: []},
    %{table: "tracked_titles", resource: Kati.Media.TrackedTitle, drop: []},
    %{table: "media_watches", resource: Kati.Media.Watch, drop: []},
    # Both are user-authored and neither is derivable. A content warning is
    # something a person typed about a story after reading it, and Kati has no
    # source that could regenerate one — Open Library carries none and
    # StoryGraph's are its own dataset. A preference is a decision about what
    # they would rather not be shown, which is the last thing a restore should
    # silently forget.
    %{table: "media_content_warnings", resource: Kati.Media.ContentWarning, drop: []},
    %{table: "media_warning_preferences", resource: Kati.Media.WarningPreference, drop: []},
    # A name the reader taught Kati, and nothing could regenerate it: there is
    # no shared id between a media player and a title database — see
    # `Kati.Media.TitleAlias` — so *this is the show that announces itself as
    # “Sousou no Frieren”* exists only because somebody answered a question.
    # Losing it on a restore means being asked all of them again.
    %{table: "media_title_aliases", resource: Kati.Media.TitleAlias, drop: []},
    # The reader's own history — what they added, dropped, and why. Nothing can
    # regenerate it: `Kati.Media.TrackedTitle.status` says where a title IS, and
    # every change to it overwrites the one before. Losing this on a restore
    # would leave a shelf with no story behind it, which is what screen 15 is.
    %{table: "media_events", resource: Kati.Media.Event, drop: []},
    # Hand-made lists. Nothing derives one: a list is a thing the reader made and
    # named. `list_memberships` is NOT here — it points at `books` and
    # `music_albums` as well as `tracked_titles` now, and `entries/0` is in
    # foreign-key order, so it sits below all three.
    %{table: "lists", resource: Kati.Lists.List, drop: []},
    %{table: "foods", resource: Kati.Meals.Food, drop: []},
    %{table: "recipes", resource: Kati.Meals.Recipe, drop: []},
    %{
      table: "recipe_ingredients",
      resource: Kati.Meals.RecipeIngredient,
      drop: [:bundled_food_id, :licensed_food_id]
    },
    %{table: "meal_plans", resource: Kati.Meals.MealPlan, drop: []},
    %{table: "meal_plan_slots", resource: Kati.Meals.MealPlanSlot, drop: []},
    %{table: "meal_logs", resource: Kati.Meals.MealLog, drop: []},
    %{table: "shopping_list_items", resource: Kati.Meals.ShoppingListItem, drop: []},
    # All three are the user's, and none of them is re-fetchable. Open Library
    # can supply a cover and a page count; it cannot supply the page you are on,
    # the sitting you logged on Tuesday, or the sentence you copied out. This is
    # the same line `tracked_titles` and `media_watches` fall on and for the
    # same reason: a title's metadata is somebody else's, what you did with it
    # is yours.
    %{table: "books", resource: Kati.Books.Book, drop: []},
    %{table: "book_reading_sessions", resource: Kati.Books.ReadingSession, drop: []},
    %{table: "book_notes", resource: Kati.Books.Note, drop: []},
    # Board 307's Follow row. A name the reader typed nowhere and chose
    # anyway — no source supplies it, no sweep rebuilds it, and losing it in a
    # restore would silently switch off screen 25's New books alerts. No
    # foreign key, so its position in this list is free; it sits with the rest
    # of the books.
    %{table: "followed_authors", resource: Kati.Books.FollowedAuthor, drop: []},
    # The same line as books, one domain over. MusicBrainz can supply a
    # tracklist and Cover Art Archive an image; neither can supply the evening
    # you played it, the note you left, or the count a scrobble import brought
    # in. `music_tracks` is carried for the counts alone — the titles and
    # durations would re-fetch, and the plays would not.
    %{table: "music_artists", resource: Kati.Music.Artist, drop: []},
    %{table: "music_albums", resource: Kati.Music.Album, drop: []},
    %{table: "music_tracks", resource: Kati.Music.Track, drop: []},
    %{table: "music_listens", resource: Kati.Music.Listen, drop: []},
    # What is in each list, written after all three tables a membership can
    # point at. Its order is a thing the reader chose and nothing derives it.
    %{table: "list_memberships", resource: Kati.Lists.Membership, drop: []},
    # What you pay for and what you have said is not yours. JustWatch can list
    # every service in a country; only this device knows which three of them
    # are on your card, what they cost you, and which ones you have ruled out.
    %{table: "services", resource: Kati.Services.Service, drop: []},
    # A goal is a number somebody meant to reach; an expense is a thing they
    # bought. Neither is derivable from anything and neither re-fetches.
    %{table: "goals", resource: Kati.Goals.Goal, drop: []},
    %{table: "expenses", resource: Kati.Money.Expense, drop: []},
    # Readings and doses. Nothing here is fetched from anywhere and nothing
    # re-derives — screen 109's own note is that no scale is connected — so
    # losing them in a restore would lose the whole record.
    %{table: "health_medications", resource: Kati.Health.Medication, drop: []},
    %{table: "health_readings", resource: Kati.Health.Reading, drop: []},
    %{table: "health_doses", resource: Kati.Health.Dose, drop: []},
    %{table: "sleep_nights", resource: Kati.Health.SleepNight, drop: []},
    %{table: "workouts", resource: Kati.Health.Workout, drop: []}
  ]

  @excluded [
    %{
      resource: Kati.Media.CachedTitle,
      class: :cache,
      why:
        "Third-party title metadata under a provider's terms, behind a fetched_at " <>
          "eviction sweep. The user's half references it by {source, source_id} as a " <>
          "value, so nothing is orphaned by leaving it out, and it re-fetches."
    },
    %{
      resource: Kati.Media.CachedSeason,
      class: :cache,
      why:
        "A provider's season inventory — names, poster paths, episode counts, air " <>
          "dates — behind the same fetched_at eviction sweep as cached_titles. The " <>
          "user's half names a season by its number on tracked_titles.progress_season, " <>
          "so nothing is orphaned by leaving it out, and it re-fetches."
    },
    %{
      resource: Kati.Media.CachedEpisode,
      class: :cache,
      why:
        "A provider's episode records — names, runtimes, air dates, numbering — behind " <>
          "the same fetched_at eviction sweep. It holds nothing the user did: a tick is " <>
          "a media_watches row, which IS carried, and it names its episode by the " <>
          "provider id it can re-fetch, so a restore without this table loses no progress."
    },
    %{
      resource: Kati.Meals.LicensedFood,
      class: :cache,
      why:
        "Food data under someone else's licence, with a not-null fetched_at so the " <>
          "eviction sweep reaches it. Re-fetched, never re-distributed."
    },
    %{
      resource: Kati.Meals.BundledFood,
      class: :bundled,
      why:
        "The CC0 corpus shipped in priv/. Byte-identical on every install, so a copy " <>
          "in the backup is size for nothing."
    },
    %{
      resource: Kati.Notifications.Pending,
      class: :internal,
      why:
        "Kati's own record of what it believes is armed on THIS device's platform. Every " <>
          "row is a claim about an OS-level alarm that a restored phone has never held, and " <>
          "the whole set is recomputed from the domains on the next foreground anyway — " <>
          "`Kati.Notifications.Reconcile` reconciles rather than accumulates, so carrying it " <>
          "would restore a belief about a platform rather than a fact about the user."
    },
    %{
      resource: Kati.Sync.OutboxEntry,
      class: :internal,
      why:
        "A queue of in-flight intentions, not a record of anything. Its state is true " <>
          "only of this device and this session: idempotency_key names a request a " <>
          "restored phone cannot ask about, :in_flight means a socket that is already " <>
          "closed, and account_id points at an account whose credentials_ref the backup " <>
          "drops. The edit itself is not in here — it is already applied to events, " <>
          "which is carried, and local_rev exceeding synced_rev is what re-queues it."
    }
  ]

  @doc "The archive's format marker, written into every manifest."
  @spec format() :: String.t()
  def format, do: @format

  @doc "The file-layout version: manifest shape, member names, hashing."
  @spec format_version() :: pos_integer()
  def format_version, do: @format_version

  @doc "The row-shape version. See the moduledoc for when it moves."
  @spec schema_version() :: pos_integer()
  def schema_version, do: @schema_version

  @doc "Every domain whose resources this module is required to classify."
  @spec domains() :: [module()]
  def domains, do: @domains

  @doc "The backed-up tables, parents before children."
  @spec entries() :: [map()]
  def entries, do: @entries

  @doc "The backed-up table names, in insert order."
  @spec tables() :: [String.t()]
  def tables, do: Enum.map(@entries, & &1.table)

  @doc "The resources that are deliberately absent, each with its reason."
  @spec excluded() :: [map()]
  def excluded, do: @excluded

  @doc "The entry for one table, or an error naming the file that asked for it."
  @spec fetch(String.t()) :: {:ok, map()} | {:error, Error.t()}
  def fetch(table) do
    case Enum.find(@entries, &(&1.table == table)) do
      nil ->
        Error.error(
          :unknown_resource,
          "This backup contains data for #{table}, which this version of Kati does not know about.",
          %{table: table, known: tables()}
        )

      entry ->
        {:ok, entry}
    end
  end

  @doc """
  Every attribute of a backed-up resource, sorted by name.

  Sorted so the payload's column order — and therefore the bytes, and therefore
  the SHA-256 — does not depend on the order someone happened to declare the
  attributes in.
  """
  @spec attributes(map()) :: [Ash.Resource.Attribute.t()]
  def attributes(entry) do
    entry.resource
    |> Ash.Resource.Info.attributes()
    |> Enum.sort_by(& &1.name)
  end

  @doc "The column names of a backed-up table, sorted."
  @spec columns(map()) :: [atom()]
  def columns(entry), do: entry |> attributes() |> Enum.map(& &1.name)

  @doc """
  The columns written as `null` — the declared drops plus anything the resource
  marks `sensitive?`.
  """
  @spec dropped_columns(map()) :: [atom()]
  def dropped_columns(entry) do
    sensitive =
      entry
      |> attributes()
      |> Enum.filter(& &1.sensitive?)
      |> Enum.map(& &1.name)

    (entry.drop ++ sensitive) |> Enum.uniq() |> Enum.sort()
  end

  @doc """
  A hash over every backed-up table and column.

  `Kati.BackupCatalogTest` pins this to a literal. A column added to a
  backed-up resource moves it, the test fails, and whoever added the column is
  told to bump `schema_version/0` — which is the only thing that makes the
  version rule mean anything.
  """
  @spec fingerprint() :: String.t()
  def fingerprint do
    @entries
    |> Enum.map_join("\n", fn entry ->
      cols = entry |> columns() |> Enum.map_join(",", &Atom.to_string/1)
      "#{entry.table}:#{cols}"
    end)
    |> then(&:crypto.hash(:sha256, &1))
    |> Base.encode16(case: :lower)
  end
end
