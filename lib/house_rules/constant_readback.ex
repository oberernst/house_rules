defmodule HouseRules.ConstantReadback do
  use Credo.Check,
    base_priority: :high,
    category: :design,
    param_defaults: [paths: ["test/"]],
    explanations: [
      check: """
      A test pins behaviour a caller depends on. A test whose whole body
      compares a call without arguments to a literal reads a constant back:

          test "the limit" do
            assert Limits.max() == 5
          end

      It fails only when someone edits the constant, and then they edit the test.

      A file passes when the call may read state: the file has a `setup`, or
      uses a case template other than `ExUnit.Case`. An empty literal (`[]`,
      `%{}`, `nil`, `0`, `""`) passes, since it is the answer of an empty state.
      """,
      params: [paths: "The path prefixes the check covers."]
    ]

  alias Credo.Code
  alias HouseRules.Paths

  @comparisons [:==, :===]

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)

    case Paths.under?(source_file.filename, ctx.params.paths) do
      true -> issues(source_file, ctx)
      false -> []
    end
  end

  defp issues(source_file, ctx) do
    ast = SourceFile.ast(source_file)
    {_ast, stateful?} = Macro.prewalk(ast, false, &stateful/2)

    case stateful? do
      true -> []
      false -> source_file |> Code.prewalk(&walk/2, ctx) |> Map.fetch!(:issues)
    end
  end

  defp stateful({setup, _, [_ | _]} = node, _found) when setup in [:setup, :setup_all] do
    {node, true}
  end

  defp stateful({:use, _, [{:__aliases__, _, segments} | _]} = node, found) do
    {node, found or template?(segments)}
  end

  defp stateful(node, found), do: {node, found}

  defp template?([:ExUnit, :Case]), do: false

  defp template?(segments) do
    segments
    |> List.last()
    |> Atom.to_string()
    |> String.ends_with?("Case")
  end

  defp walk({:test, meta, [name, [{:do, body}]]} = ast, ctx) when is_binary(name) do
    case readback?(body) do
      true -> {ast, flag(ctx, meta)}
      false -> {ast, ctx}
    end
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp readback?({:assert, _, [{operator, _, [left, right]}]}) when operator in @comparisons do
    (constant_call?(left) and literal?(right)) or (literal?(left) and constant_call?(right))
  end

  defp readback?(_body), do: false

  defp constant_call?({{:., _, [{:__aliases__, _, _}, function]}, _, []})
       when is_atom(function) do
    true
  end

  defp constant_call?(_quoted), do: false

  defp literal?(empty) when empty in [[], nil, 0, ""], do: false
  defp literal?({:%{}, _, []}), do: false
  defp literal?({:%{}, _, pairs}), do: literal?(pairs)
  defp literal?({:{}, _, elements}), do: literal?(elements)
  defp literal?({:sigil_w, _, [{:<<>>, _, [text]}, _modifiers]}), do: is_binary(text)
  defp literal?({left, right}), do: literal?(left) and literal?(right)
  defp literal?(elements) when is_list(elements), do: Enum.all?(elements, &literal?/1)
  defp literal?(value), do: is_number(value) or is_binary(value) or is_atom(value)

  defp flag(ctx, meta) do
    issue =
      format_issue(ctx,
        message: "The test reads a constant back; pin behaviour a caller depends on.",
        trigger: "test",
        line_no: meta[:line],
        column: meta[:column]
      )

    put_issue(ctx, issue)
  end
end
