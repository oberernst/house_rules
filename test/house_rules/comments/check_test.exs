defmodule HouseRules.Comments.CheckTest do
  use Credo.Test.Case

  alias HouseRules.Comments.Marker
  alias HouseRules.Comments.Register
  alias HouseRules.Comments.Restatement

  @source """
  defmodule Sample do
    # TODO: the rate would double here.
    def rate, do: 2

    # Hash the user id.
    defp hash_user_id(id), do: :erlang.phash2(id)
  end
  """

  test "a convention's check reports its own offenses, with the matched text" do
    @source
    |> to_source_file("lib/sample.ex")
    |> run_check(Register)
    |> assert_issue(%{line_no: 2, message: "Comment has counterfactual: would."})
  end

  test "a second convention reads the same unit and reports its own offense" do
    @source
    |> to_source_file("lib/sample.ex")
    |> run_check(Marker)
    |> assert_issue(%{line_no: 2, message: "Comment has a work marker: TODO."})
  end

  test "a comment that restates its function is an issue of the restatement check" do
    @source
    |> to_source_file("lib/sample.ex")
    |> run_check(Restatement)
    |> assert_issue(%{line_no: 5})
  end

  test "a file with no offense of the convention is clean" do
    """
    defmodule Sample do
      # Postgres advisory locks are 64-bit.
      def key(id), do: :erlang.phash2(id)
    end
    """
    |> to_source_file("lib/sample.ex")
    |> run_check(Register)
    |> refute_issues()
  end

  test "a file outside the covered paths is clean" do
    @source
    |> to_source_file(".credo.exs")
    |> run_check(Marker)
    |> refute_issues()
  end

  test "an edited file under the same name is reviewed again" do
    first = to_source_file("# TODO: one.\ndefmodule Sample do\nend\n", "lib/edited.ex")
    second = to_source_file("defmodule Sample do\nend\n", "lib/edited.ex")

    first
    |> run_check(Marker)
    |> assert_issue()

    second
    |> run_check(Marker)
    |> refute_issues()
  end
end
