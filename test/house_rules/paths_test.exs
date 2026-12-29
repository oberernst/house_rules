defmodule HouseRules.PathsTest do
  use ExUnit.Case, async: true

  alias HouseRules.Paths

  test "a relative name matches a prefix at its start only" do
    assert Paths.under?("test/app/sync_test.exs", ["lib/", "test/"])
    refute Paths.under?("lib/app/test/sync.ex", ["test/"])
  end

  test "a leading ./ is read past" do
    assert Paths.under?("./lib/app/sync.ex", ["lib/"])
  end

  test "a file name is its own prefix" do
    assert Paths.under?("mix.exs", ["lib/", "mix.exs"])
    refute Paths.under?(".credo.exs", ["lib/", "mix.exs"])
  end

  test "an absolute name matches a prefix at any depth" do
    assert Paths.under?("/work/app/test/sync_test.exs", ["test/"])
    refute Paths.under?("/work/app/priv/seeds.exs", ["lib/", "test/"])
  end
end
