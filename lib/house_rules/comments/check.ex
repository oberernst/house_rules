defmodule HouseRules.Comments.Check do
  @moduledoc """
  Builds the Credo check of one comment convention.

      defmodule HouseRules.Comments.Register do
        use HouseRules.Comments.Check, id: :register
      end

  The check reports the offenses `HouseRules.Comments.Review` files under that
  convention's id.
  """

  alias Credo.Check.Context
  alias Credo.Issue
  alias Credo.SourceFile
  alias HouseRules.Comments.Review
  alias HouseRules.Comments.Review.Cache
  alias HouseRules.Paths

  defmacro __using__(options) do
    id = Keyword.fetch!(options, :id)
    convention = Review.convention(id)
    explanation = "A comment #{convention.title}. The check reports #{convention.reports}."

    quote do
      use Credo.Check,
        base_priority: :high,
        category: :readability,
        param_defaults: [paths: ["lib/", "test/", "config/", "mix.exs"]],
        explanations: [check: unquote(explanation)]

      @impl Credo.Check
      def run(%Credo.SourceFile{} = source_file, params) do
        unquote(__MODULE__).issues(source_file, params, __MODULE__, unquote(id))
      end
    end
  end

  @doc "The Credo issues `check` raises in `source_file` for the convention `id`."
  @spec issues(SourceFile.t(), keyword(), module(), atom()) :: [Issue.t()]
  def issues(source_file, params, check, id) do
    ctx = Context.build(source_file, params, check)

    case Paths.under?(source_file.filename, ctx.params.paths) do
      true -> offenses(source_file, ctx, check, id)
      false -> []
    end
  end

  defp offenses(source_file, ctx, check, id) do
    source = SourceFile.source(source_file)

    source_file.filename
    |> Cache.offenses(source)
    |> Enum.filter(&(&1.check == id))
    |> Enum.map(fn offense ->
      check.format_issue(ctx,
        message: "Comment has #{offense.message}.",
        trigger: Issue.no_trigger(),
        line_no: offense.line
      )
    end)
  end
end
