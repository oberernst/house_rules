defmodule HouseRules.NoInlineDisableTest do
  use Credo.Test.Case

  alias Credo.Check.ConfigComment
  alias Credo.CLI.Filter
  alias HouseRules.NoInlineDisable

  # The issue names its file with a `./` prefix, which `run_check/2` reads past.
  defp issues(source) do
    source
    |> to_source_file("lib/sample.ex")
    |> NoInlineDisable.run([])
  end

  test "a disable comment for the next line is an issue" do
    source = """
    defmodule Sample do
      # credo:disable-for-next-line Credo.Check.Readability.Specs
      def run, do: :ok
    end
    """

    assert [%{line_no: 2}] = issues(source)
  end

  test "a file-wide disable comment leaves its own issue standing" do
    source = """
    # credo:disable-for-this-file
    defmodule Sample do
    end
    """

    comment = ConfigComment.new("disable-for-this-file", "", 1)
    exec = %Credo.Execution{config_comment_map: %{"lib/sample.ex" => [comment]}}

    assert [issue] = issues(source)
    refute Filter.ignored_by_config_comment?(issue, exec)
  end

  test "the text inside a string and an enable comment are clean" do
    source = ~S'''
    defmodule Sample do
      # credo:enable-for-this-file
      def text do
        """
        # credo:disable-for-this-file
        """
      end
    end
    '''

    assert issues(source) == []
  end
end
