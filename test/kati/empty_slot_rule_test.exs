defmodule Kati.EmptySlotRuleTest do
  # AGENTS.md's layout rule, enforced. The renderer gives a spacer with no
  # positive size `weight: 1`, so an "empty" Spacer in a Row takes the free
  # width — the defect that truncated book detail's Follow row.
  use ExUnit.Case, async: true

  @sources Path.expand("../../lib/**/*.ex", __DIR__)

  test "no screen or component draws a zero-size Spacer" do
    offenders =
      for path <- Path.wildcard(@sources),
          line <- code_lines(path),
          Regex.match?(~r/<Spacer\b[^>]*size=\{\s*0\s*\}/, line),
          do: {Path.relative_to(path, Path.expand("../..", __DIR__)), String.trim(line)}

    assert offenders == [],
           "an empty slot is `[]` or a zero-size Box, never a sizeless Spacer: " <>
             inspect(offenders)
  end

  # Doc and comment prose quotes the tag; only the markup is scanned.
  defp code_lines(path) do
    path
    |> File.read!()
    |> String.split("\n")
    |> Enum.reduce({[], false}, fn line, {kept, in_doc?} ->
      trimmed = String.trim_leading(line)

      doc_open? =
        (String.starts_with?(trimmed, "@doc") or
           String.starts_with?(trimmed, "@moduledoc")) and
          String.ends_with?(trimmed, "\"\"\"")

      cond do
        in_doc? and trimmed == "\"\"\"" -> {kept, false}
        in_doc? -> {kept, true}
        doc_open? -> {kept, true}
        String.starts_with?(trimmed, "#") -> {kept, false}
        true -> {[line | kept], false}
      end
    end)
    |> elem(0)
  end
end
