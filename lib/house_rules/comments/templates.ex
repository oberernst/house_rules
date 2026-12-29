defmodule HouseRules.Comments.Templates do
  use Credo.Check,
    run_on_all: true,
    base_priority: :high,
    category: :readability,
    param_defaults: [roots: ["lib"], excluded: []],
    explanations: [
      check: """
      The comment conventions hold in `.heex` templates. Credo reads `.ex` and
      `.exs` files, so this check reads every `.heex` file under `roots` itself
      and reports each offense under its convention's id.
      """,
      params: [
        roots: "The directories searched for `.heex` files.",
        excluded: "Template paths left unread."
      ]
    ]

  alias Credo.Check
  alias Credo.Check.Params
  alias Credo.Execution
  alias Credo.Execution.ExecutionIssues
  alias Credo.Issue
  alias Credo.Priority
  alias HouseRules.Comments.Review

  @impl true
  def run_on_all_source_files(exec, _source_files, params) do
    roots = Params.get(params, :roots, __MODULE__)
    excluded = Params.get(params, :excluded, __MODULE__)

    issues =
      exec
      |> Execution.working_dir()
      |> templates(roots)
      |> Enum.reject(&(&1 in excluded))
      |> Enum.flat_map(&issues/1)

    ExecutionIssues.append(exec, issues)

    :ok
  end

  @doc "The issues of one template's `source`."
  @spec issues(String.t(), String.t()) :: [Issue.t()]
  def issues(path, source) do
    path
    |> Review.review(source)
    |> Enum.map(&issue/1)
  end

  defp issues(path) do
    source = File.read!(path)

    issues(path, source)
  end

  @doc "The `.heex` files under `roots`, as paths relative to the current directory."
  @spec templates(String.t(), [String.t()]) :: [String.t()]
  def templates(working_dir, roots) do
    roots
    |> Enum.flat_map(fn root -> expand(working_dir, root) end)
    |> Enum.map(&Path.relative_to_cwd/1)
    |> Enum.sort()
  end

  defp expand(working_dir, root) do
    [working_dir, root, "**/*.heex"]
    |> Path.join()
    |> Path.wildcard()
  end

  defp issue(offense) do
    %Issue{
      check: __MODULE__,
      category: :readability,
      priority: Priority.to_integer(:high),
      filename: offense.file,
      message: "Comment has #{offense.message} (#{offense.check}).",
      trigger: Issue.no_trigger(),
      line_no: offense.line,
      exit_status: Check.to_exit_status(:readability)
    }
  end
end
