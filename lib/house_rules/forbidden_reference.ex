defmodule HouseRules.ForbiddenReference do
  use Credo.Check,
    base_priority: :high,
    category: :design,
    param_defaults: [rules: []],
    explanations: [
      check: """
      A rule closes a set of paths to a set of names.

          {HouseRules.ForbiddenReference,
           rules: [
             [
               names: [Req, {:httpc, :_}],
               outside: ["lib/my_app/http/"],
               message: "Outbound HTTP goes through MyApp.HTTP."
             ],
             [
               names: [{:use, Oban.Worker}],
               outside: ["lib/my_app/workers/"],
               message: "Workers live in lib/my_app/workers/."
             ],
             [names: [Mock, :with_mock], message: "Mox replaces Mock."]
           ]}

      A name is one of four forms. A module covers its submodules.
      `{Module, :function}` is one remote function, and `:_` stands for every
      function of the module. `{:use, Module}` is a `use`. A bare atom is a
      local call. Module names are read through the file's aliases.

      `inside:` lists the path prefixes a rule covers, and a rule without it
      covers every file. `outside:` lists the path prefixes a rule leaves open.
      """,
      params: [rules: "Keyword lists of `names:`, `message:`, `inside:` and `outside:`."]
    ]

  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    path = Path.relative_to_cwd(source_file.filename)
    rules = Enum.filter(ctx.params.rules, &covers?(&1, path))

    review(rules, source_file, ctx)
  end

  defp review([], _source_file, _ctx), do: []

  defp review(rules, source_file, ctx) do
    ast = SourceFile.ast(source_file)
    names = for rule <- rules, name <- Keyword.fetch!(rule, :names), do: {shape(name), rule}
    state = %{ctx: ctx, names: names, aliases: aliases(ast)}

    {_ast, state} = Macro.prewalk(ast, state, &walk/2)

    Enum.uniq_by(state.ctx.issues, &{&1.line_no, &1.message})
  end

  defp covers?(rule, path) do
    inside = Keyword.get(rule, :inside)
    outside = Keyword.get(rule, :outside, [])

    (inside == nil or under?(path, inside)) and not under?(path, outside)
  end

  defp under?(path, patterns), do: Enum.any?(patterns, &under_one?(path, &1))

  defp under_one?(path, %Regex{} = pattern), do: path =~ pattern
  defp under_one?(path, prefix) when is_binary(prefix), do: String.starts_with?(path, prefix)

  defp shape({:use, module}), do: {:use, segments(module)}
  defp shape({module, function}), do: {:remote, target(module), function}

  defp shape(name) when is_atom(name) do
    case elixir_module?(name) do
      true -> {:module, segments(name)}
      false -> {:local, name}
    end
  end

  defp target(module) do
    case elixir_module?(module) do
      true -> segments(module)
      false -> module
    end
  end

  defp elixir_module?(name) do
    name
    |> Atom.to_string()
    |> String.starts_with?("Elixir.")
  end

  defp segments(module) do
    module
    |> Module.split()
    |> Enum.map(&String.to_atom/1)
  end

  defp aliases(ast) do
    {_ast, found} = Macro.prewalk(ast, %{}, &collect_alias/2)

    found
  end

  defp collect_alias({:alias, _, [{:__aliases__, _, segments} | options]} = node, found) do
    full = resolve(segments, found)

    {node, Map.put(found, alias_name(full, options), full)}
  end

  defp collect_alias(
         {:alias, _, [{{:., _, [{:__aliases__, _, base}, :{}]}, _, children}]} = node,
         found
       ) do
    root = resolve(base, found)

    found =
      for {:__aliases__, _, child} <- children, reduce: found do
        found -> put_child(found, child, root)
      end

    {node, found}
  end

  defp collect_alias(node, found), do: {node, found}

  defp put_child(found, child, root) do
    name = List.last(child)

    Map.put(found, name, root ++ child)
  end

  defp alias_name(_full, [[{:as, {:__aliases__, _, [name]}}]]), do: name
  defp alias_name(full, _options), do: List.last(full)

  defp resolve([head | tail] = segments, aliases) when is_atom(head) do
    case aliases do
      %{^head => full} -> full ++ tail
      _unknown -> segments
    end
  end

  defp resolve(segments, _aliases), do: segments

  defp walk({:__aliases__, meta, segments} = node, state) do
    full = resolve(segments, state.aliases)
    written = written(segments)

    hits =
      for {{:module, forbidden}, rule} <- state.names,
          List.starts_with?(full, forbidden),
          do: rule

    {node, flag(state, hits, meta, written)}
  end

  defp walk({{:., _, [module, function]}, meta, arguments} = node, state)
       when is_atom(function) and is_list(arguments) do
    called = called(module, state.aliases)

    hits =
      for {{:remote, ^called, forbidden}, rule} <- state.names,
          forbidden in [:_, function],
          do: rule

    {node,
     flag(state, hits, Keyword.delete(meta, :column), "#{Macro.to_string(module)}.#{function}")}
  end

  defp walk({:use, meta, [{:__aliases__, _, segments} | _]} = node, state) do
    full = resolve(segments, state.aliases)
    hits = for {{:use, ^full}, rule} <- state.names, do: rule

    {node, flag(state, hits, meta, "use #{written(segments)}")}
  end

  defp walk({name, meta, arguments} = node, state) when is_atom(name) and is_list(arguments) do
    hits = for {{:local, ^name}, rule} <- state.names, do: rule

    {node, flag(state, hits, meta, Atom.to_string(name))}
  end

  defp walk(node, state), do: {node, state}

  defp written(segments), do: Enum.map_join(segments, ".", &segment/1)

  defp segment(name) when is_atom(name), do: Atom.to_string(name)
  defp segment(quoted), do: Macro.to_string(quoted)

  defp called({:__aliases__, _, segments}, aliases), do: resolve(segments, aliases)
  defp called(module, _aliases), do: module

  defp flag(state, [], _meta, _written), do: state

  defp flag(state, rules, meta, written) do
    issues =
      Enum.map(rules, fn rule ->
        format_issue(state.ctx,
          message: message(rule, written),
          trigger: written,
          line_no: meta[:line],
          column: meta[:column]
        )
      end)

    %{state | ctx: put_issue(state.ctx, issues)}
  end

  defp message(rule, written) do
    case Keyword.get(rule, :message) do
      nil -> "`#{written}` is closed to this path."
      message -> "`#{written}`: #{message}"
    end
  end
end
