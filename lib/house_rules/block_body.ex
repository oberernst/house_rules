defmodule HouseRules.BlockBody do
  use Credo.Check,
    base_priority: :high,
    category: :readability,
    explanations: [
      check: """
      A function body that spans several lines sits in a `do ... end` block.
      The `, do:` form is for a body of one line, which the formatter may wrap
      onto the line after the head.
      """
    ]

  @definitions [:def, :defp, :defmacro, :defmacrop]
  @heredocs [~s("""), "'''"]

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

    {_quoted, ctx} =
      source_file
      |> SourceFile.source()
      |> quoted()
      |> Macro.prewalk(ctx, &walk/2)

    ctx.issues
  end

  # Literals keep their position only when encoded, and a heredoc or a list of
  # atoms is a body like any other.
  defp quoted(source) do
    options = [
      columns: true,
      token_metadata: true,
      unescape: false,
      emit_warnings: false,
      literal_encoder: &literal/2
    ]

    case Code.string_to_quoted(source, options) do
      {:ok, quoted} -> quoted
      {:error, _reason} -> nil
    end
  end

  defp literal(value, meta), do: {:ok, {:__block__, meta, [value]}}

  defp walk({kind, meta, [head, [{{:__block__, key, [:do]}, body}]]} = ast, ctx)
       when kind in @definitions do
    case key[:format] == :keyword and multiline?(body) do
      true -> {ast, flag(ctx, meta, name(head))}
      false -> {ast, ctx}
    end
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp multiline?(body) do
    {_body, lines} = Macro.prewalk(body, [], &collect/2)

    lines != [] and Enum.max(lines) > Enum.min(lines)
  end

  defp collect({_form, meta, arguments} = node, lines) when is_list(meta) do
    found =
      [meta[:line], meta[:closing][:line], meta[:end][:line], heredoc_end(meta, arguments)]
      |> Enum.filter(&is_integer/1)

    {node, found ++ lines}
  end

  defp collect(node, lines), do: {node, lines}

  defp heredoc_end(meta, [content]) when is_binary(content) do
    case meta[:delimiter] in @heredocs do
      true -> meta[:line] + newlines(content) + 1
      false -> nil
    end
  end

  defp heredoc_end(_meta, _arguments), do: nil

  defp newlines(content) do
    content
    |> String.split("\n")
    |> length()
    |> Kernel.-(1)
  end

  defp name({:when, _, [head | _]}), do: name(head)
  defp name({name, _, _}) when is_atom(name), do: Atom.to_string(name)
  defp name(_head), do: "def"

  defp flag(ctx, meta, name) do
    issue =
      format_issue(ctx,
        message: "`#{name}` has a multi-line body after `, do:`; use a `do ... end` block.",
        trigger: name,
        line_no: meta[:line]
      )

    put_issue(ctx, issue)
  end
end
