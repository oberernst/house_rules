defmodule HouseRules.GenericNamesTest do
  use Credo.Test.Case

  alias HouseRules.GenericNames

  test "a test module passes, since its subject carries the name" do
    """
    defmodule App.SchemaHelperTest do
    end
    """
    |> to_source_file("test/app/schema_helper_test.exs")
    |> run_check(GenericNames)
    |> refute_issues()
  end

  test "an allowed module name passes at any depth" do
    """
    defmodule App.DataCase do
    end
    """
    |> to_source_file("test/support/data_case.ex")
    |> run_check(GenericNames)
    |> refute_issues()
  end

  test "the allowed param admits a module and a function by name" do
    """
    defmodule App.ErrorHelpers do
      def swagger_info, do: %{}
    end
    """
    |> to_source_file("lib/app/error_helpers.ex")
    |> run_check(GenericNames, allowed: [ErrorHelpers, :swagger_info])
    |> refute_issues()
  end

  test "a function named with a generic word is an issue" do
    """
    defmodule Sample do
      def build_payload(alert), do: alert
    end
    """
    |> to_source_file()
    |> run_check(GenericNames)
    |> assert_issue(%{line_no: 2, trigger: "build_payload"})
  end

  test "a plural generic word and a listed name at its arity are issues" do
    """
    defmodule Sample do
      def list_items(org), do: org
      def process(alert, options), do: {alert, options}
    end
    """
    |> to_source_file()
    |> run_check(GenericNames)
    |> assert_issues_match([%{line_no: 2}, %{line_no: 3, trigger: "process"}])
  end

  test "a module whose last segment has a generic word is an issue" do
    """
    defmodule Sample.AlertHelpers do
    end
    """
    |> to_source_file()
    |> run_check(GenericNames)
    |> assert_issue(%{line_no: 1, trigger: "AlertHelpers"})
  end

  test "domain names are clean, including words that only contain a generic one" do
    """
    defmodule Sample.SearchResponse do
      def map_search_response(response, org), do: {response, org}
      def process(alert), do: alert
      def database_url(config), do: config
      def informed?(user), do: user
    end
    """
    |> to_source_file()
    |> run_check(GenericNames)
    |> refute_issues()
  end

  test "a callback under @impl and an allowed name are clean" do
    """
    defmodule Sample do
      @impl true
      def handle_data(frame, state), do: {frame, state}

      @impl GenServer
      @doc false
      def handle_info(message, state), do: {message, state}

      def handle_info(:tick, state, _extra), do: state
    end
    """
    |> to_source_file()
    |> run_check(GenericNames)
    |> refute_issues()
  end

  test "the words param replaces the list" do
    """
    defmodule Sample do
      def build_payload(alert), do: alert
      def build_blob(alert), do: alert
    end
    """
    |> to_source_file()
    |> run_check(GenericNames, words: ["blob"])
    |> assert_issue(%{line_no: 3})
  end
end
