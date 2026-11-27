defmodule Kati.MediaRateLimitTest do
  @moduledoc """
  The one-a-second gate in front of MusicBrainz.

  The first call must not wait: `System.monotonic_time/1` is negative on the
  BEAM, and defaulting the stored time to `0` made the first request sleep for
  the age of the VM — the album search never answered on the phone.
  """

  use ExUnit.Case, async: false

  alias Kati.Media.RateLimit

  setup do
    # The limiter is a `Kati.Supervisor` child in the running app and nothing
    # at all in the host suite, so it is started here when absent — and reset
    # rather than restarted when present, since the app's own instance is the
    # one the catalogue tests share.
    unless Process.whereis(RateLimit), do: start_supervised!(RateLimit)
    RateLimit.reset()
    :ok
  end

  doctest Kati.Media.RateLimit

  test "the first call on a key goes straight through" do
    RateLimit.reset()
    started = System.monotonic_time(:millisecond)
    assert :ok = RateLimit.take(:musicbrainz, 500)
    assert System.monotonic_time(:millisecond) - started < 200
  end

  test "the second call waits the interval" do
    assert :ok = RateLimit.take(:musicbrainz, 300)

    started = System.monotonic_time(:millisecond)
    assert :ok = RateLimit.take(:musicbrainz, 300)
    waited = System.monotonic_time(:millisecond) - started

    assert waited >= 200
    assert waited < 1_000
  end

  test "keys wait independently" do
    assert :ok = RateLimit.take(:musicbrainz, 1_000)

    started = System.monotonic_time(:millisecond)
    assert :ok = RateLimit.take(:openlibrary, 1_000)
    assert System.monotonic_time(:millisecond) - started < 200
  end
end
