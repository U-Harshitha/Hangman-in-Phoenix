defmodule Hangman.ShowsTest do
  use ExUnit.Case, async: true

  alias Hangman.{Game, Shows}

  @words_dir Path.expand("../../priv/words", __DIR__)

  test "every show has a playable trivia bank in all three tiers" do
    for %{id: id, count: count, titles: titles, hit: hit, miss: miss} <- Shows.all() do
      assert count >= 30, "#{id} only has #{count} entries"
      assert titles != [] and hit != [] and miss != []

      tiers = id |> Shows.entries() |> Enum.frequencies_by(& &1.tier)

      for tier <- 1..3 do
        assert Map.get(tiers, tier, 0) >= 8, "#{id} has too few tier #{tier} questions"
      end

      for %{word: word, clue: clue} <- Shows.entries(id) do
        assert Game.letters(word) != [], "#{word} has no letters"
        assert clue != "", "#{word} has no clue"

        for part <- String.split(word, [" ", "-"]),
            part = String.replace(part, "'s", ""),
            String.length(part) >= 4 do
          refute String.contains?(String.downcase(clue), part), "clue gives away #{word}"
        end
      end
    end
  end

  test "no line in a word file is silently dropped" do
    for id <- Shows.ids() do
      lines =
        Path.join(@words_dir, "#{id}.txt")
        |> File.read!()
        |> String.split("\n", trim: true)
        |> Enum.reject(&String.starts_with?(&1, "#"))

      assert length(lines) == length(Shows.entries(id)), "#{id} has an invalid line"
    end
  end

  test "parse only accepts known channels" do
    assert Shows.parse("friends") == :friends
    assert Shows.parse("surf") == :surf
    assert Shows.parse("../etc/passwd") == nil
    assert Shows.parse(nil) == nil
  end

  test "random/3 draws from the difficulty's tier, honours exclusions and surfs" do
    for _ <- 1..40 do
      assert {:friends, %{tier: 1}} = Shows.random(:friends, :easy)
      assert {:big_bang, %{tier: 2}} = Shows.random(:big_bang, :normal)
      assert {:modern_family, %{tier: 3}} = Shows.random(:modern_family, :hard)
      {show, %{tier: 3}} = Shows.random(:surf, :hard)
      assert show in Shows.ids()
    end

    [only | rest] = :brooklyn_99 |> Shows.entries() |> Enum.filter(&(&1.tier == 3))
    assert {:brooklyn_99, ^only} = Shows.random(:brooklyn_99, :hard, Enum.map(rest, & &1.word))
  end

  test "episode titles cycle" do
    first = Shows.episode_title(:friends, 1)
    assert first =~ "The One"
    assert Shows.episode_title(:friends, 1 + length(Shows.get(:friends).titles)) == first
  end
end
