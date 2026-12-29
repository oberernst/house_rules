defmodule HouseRules.AliasedRemoteCallsTest do
  use Credo.Test.Case

  alias HouseRules.AliasedRemoteCalls

  test "a call through a multi-segment module name is an issue" do
    """
    defmodule Sample do
      def run, do: Ecto.Changeset.change(%{})
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(AliasedRemoteCalls)
    |> assert_issue(%{line_no: 2, trigger: "Ecto.Changeset.change"})
  end

  test "a call through an alias is clean" do
    """
    defmodule Sample do
      alias Ecto.Changeset

      def run, do: Changeset.change(%{})
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(AliasedRemoteCalls)
    |> refute_issues()
  end

  # Remote types share the call AST shape. Typespec bodies are skipped.
  test "a remote type inside a typespec is clean" do
    """
    defmodule Sample do
      @type t :: Ecto.Changeset.t()
      @spec run() :: Ecto.Changeset.t()
      @callback go() :: Ecto.Changeset.t()
      def run, do: :ok
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(AliasedRemoteCalls)
    |> refute_issues()
  end

  # `alias Ecto.{Changeset, Query}` is a call to `:{}` on the alias.
  test "a multi-alias is clean" do
    """
    defmodule Sample do
      alias Ecto.Adapters.{SQL, Postgres}
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(AliasedRemoteCalls)
    |> refute_issues()
  end

  test "a __MODULE__-rooted call is clean" do
    """
    defmodule Sample do
      def run, do: __MODULE__.Inner.go()
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(AliasedRemoteCalls)
    |> refute_issues()
  end
end
