defmodule Kati.Media.RateLimit do
  @moduledoc """
  One request per interval, per catalogue, for the APIs that ask for it.

  MusicBrainz answers more than one anonymous request a second with **503**,
  and that 503 is not distinguished from an outage by `Kati.Media.Provider`.
  Found on the phone: a search returned no rows and said nothing, because the
  request was throttled and the section had no way to tell.

  Lives under `Kati.Supervisor` rather than in a screen: a screen is transient
  (`AGENTS.md`) and a rate table that dies with it forgets what it just sent.

  The wait happens in the CALLER — the catalogue's fetch runs in a task — so a
  throttle never blocks a render.
  """

  use Agent

  @doc false
  def start_link(_opts), do: Agent.start_link(fn -> %{} end, name: __MODULE__)

  @doc """
  How long a caller owes before asking `key` again, in milliseconds.

  `nil` means the key has never been asked: no wait. The default has to be
  `nil` and not `0`, because `System.monotonic_time/1` is **negative** on the
  BEAM — `now - 0` was a large negative, so the FIRST call slept for the age
  of the VM. That is why the album search never answered on the phone: the
  MusicBrainz fetch was still waiting when the screen had long moved on.

      iex> Kati.Media.RateLimit.wait_for(nil, -1_000_000, 1_000)
      0

      iex> Kati.Media.RateLimit.wait_for(-1_000, -500, 1_000)
      500

      iex> Kati.Media.RateLimit.wait_for(-1_000, 0, 1_000)
      0
  """
  @spec wait_for(integer() | nil, integer(), pos_integer()) :: non_neg_integer()
  def wait_for(nil, _now, _interval_ms), do: 0
  def wait_for(last, now, interval_ms), do: max(0, interval_ms - (now - last))

  @doc false
  def reset do
    Agent.update(__MODULE__, fn _times -> %{} end)
  catch
    :exit, _reason -> :ok
  end

  @doc """
  Block until `key` may be asked again, then mark it asked. No-op with no
  limiter running (a test that never started the app's supervisor).
  """
  @spec take(atom(), pos_integer()) :: :ok
  def take(key, interval_ms \\ 1_000) do
    now = System.monotonic_time(:millisecond)

    wait =
      Agent.get_and_update(__MODULE__, fn times ->
        wait = wait_for(Map.get(times, key), now, interval_ms)
        {wait, Map.put(times, key, now + wait)}
      end)

    if wait > 0, do: Process.sleep(wait)
    :ok
  catch
    :exit, _reason -> :ok
  end
end
