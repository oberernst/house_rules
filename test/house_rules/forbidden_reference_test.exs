defmodule HouseRules.ForbiddenReferenceTest do
  use Credo.Test.Case

  alias HouseRules.ForbiddenReference

  defp check(source, path, rules) do
    source
    |> to_source_file(path)
    |> run_check(ForbiddenReference, rules: rules)
  end

  describe "a module name" do
    @rules [[names: [Req], outside: ["lib/app/http/"], message: "HTTP goes through App.HTTP."]]

    test "a call on the module is an issue carrying the rule's message" do
      """
      defmodule App.Sync do
        def run(url), do: Req.get(url)
      end
      """
      |> check("lib/app/sync.ex", @rules)
      |> assert_issue(%{
        line_no: 2,
        trigger: "Req",
        message: "`Req`: HTTP goes through App.HTTP."
      })
    end

    test "a submodule reached through an alias is an issue at the alias and at the call" do
      """
      defmodule App.Sync do
        alias Req.Request

        def run(url), do: Request.new(url: url)
      end
      """
      |> check("lib/app/sync.ex", @rules)
      |> assert_issues_match([%{line_no: 2}, %{line_no: 4, trigger: "Request"}])
    end

    test "a file under an outside prefix is clean" do
      """
      defmodule App.HTTP.Client do
        def run(url), do: Req.get(url)
      end
      """
      |> check("lib/app/http/client.ex", @rules)
      |> refute_issues()
    end

    test "a module that only ends in the name, or hangs off __MODULE__, is clean" do
      """
      defmodule App.Sync do
        alias __MODULE__.Req, as: Local

        def run(url), do: {App.Adapters.Req.get(url), __MODULE__.Req.get(url), Local.get(url)}
      end
      """
      |> check("lib/app/sync.ex", @rules)
      |> refute_issues()
    end
  end

  describe "a module named in a multi-alias" do
    test "the child and its later use are issues inside the covered path only" do
      rules = [[names: [App.Main.Writer], inside: ["lib/app/mcp/"]]]

      source = """
      defmodule App.Tool do
        alias App.Main.{Reader, Writer}

        def run(row), do: {Reader.get(row), Writer.put(row)}
      end
      """

      source
      |> check("lib/app/mcp/tool.ex", rules)
      |> assert_issues_match([%{line_no: 2, trigger: "Writer"}, %{line_no: 4, trigger: "Writer"}])

      source
      |> check("lib/app/orders.ex", rules)
      |> refute_issues()
    end
  end

  describe "a remote function" do
    test "one function of an Elixir module is an issue and its siblings are clean" do
      rules = [[names: [{Map, :fetch!}], inside: ["lib/app/frame.ex"]]]

      """
      defmodule App.Frame do
        def read(frame), do: {Map.fetch!(frame, :seq), Map.get(frame, :sender)}
      end
      """
      |> check("lib/app/frame.ex", rules)
      |> assert_issue(%{line_no: 2, trigger: "Map.fetch!"})
    end

    test "every function of an Erlang module is an issue under :_" do
      rules = [[names: [{:httpc, :_}]]]

      """
      defmodule App.Sync do
        def run(url), do: :httpc.request(url)
      end
      """
      |> check("lib/app/sync.ex", rules)
      |> assert_issue(%{line_no: 2, trigger: ":httpc.request"})
    end
  end

  describe "a use" do
    @rules [[names: [{:use, Oban.Worker}], outside: ["lib/app/workers/"]]]

    test "the use is an issue and a plain reference to the module is clean" do
      """
      defmodule App.Sweep do
        use Oban.Worker, queue: :default

        def backoff(job), do: Oban.Worker.backoff(job)
      end
      """
      |> check("lib/app/sweep.ex", @rules)
      |> assert_issue(%{line_no: 2, trigger: "use Oban.Worker"})
    end
  end

  describe "a local call" do
    test "the call is an issue and a variable of that name is clean" do
      rules = [[names: [:with_mock], message: "Mox replaces Mock."]]

      """
      defmodule App.SyncTest do
        test "syncs" do
          with_mock = 1
          with_mock(HTTP, [get: fn _url -> :ok end], do: with_mock)
        end
      end
      """
      |> check("test/app/sync_test.exs", rules)
      |> assert_issue(%{line_no: 4, trigger: "with_mock"})
    end
  end

  test "a check without rules is clean" do
    """
    defmodule App.Sync do
      def run(url), do: Req.get(url)
    end
    """
    |> to_source_file("lib/app/sync.ex")
    |> run_check(ForbiddenReference)
    |> refute_issues()
  end
end
