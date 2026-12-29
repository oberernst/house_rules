defmodule HouseRules.NoInlineDisable do
  use Credo.Check,
    base_priority: :high,
    category: :design,
    explanations: [
      check: """
      A check is switched off for a path in `.credo.exs`, where a reviewer
      reads every exception in one place. A `# credo:disable` comment is a
      finding.

      The issue names its file with a `./` prefix. Credo pairs a disable
      comment with an issue by file name, so no comment switches this check
      off.
      """
    ]

  @disable ~r/^#\s*credo:disable/i

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

    source_file
    |> SourceFile.source()
    |> comments()
    |> Enum.filter(&(&1.text =~ @disable))
    |> Enum.map(&issue(ctx, &1))
  end

  defp comments(source) do
    case Code.string_to_quoted_with_comments(source, emit_warnings: false) do
      {:ok, _quoted, comments} -> comments
      {:error, _reason} -> []
    end
  end

  defp issue(ctx, comment) do
    issue =
      format_issue(ctx,
        message: "A `credo:disable` comment; list the path under the check in `.credo.exs`.",
        trigger: "credo:disable",
        line_no: comment.line
      )

    %{issue | filename: detached(issue.filename)}
  end

  defp detached(filename) do
    case Path.type(filename) do
      :relative -> "./" <> filename
      _absolute -> filename
    end
  end
end
