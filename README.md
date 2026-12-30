# house_rules

Credo checks for house style. One `mix credo --strict` run covers the code rules and the comment conventions of a project.

## Install

```elixir
def deps do
  [
    {:house_rules, github: "oberernst/house_rules", tag: "v0.1.6", only: [:dev, :test], runtime: false}
  ]
end
```

`house_rules` needs Credo 1.7.19 or later. List each check a project runs under `checks` in its `.credo.exs`. This repository's own `.credo.exs` lists all of them.

## Code checks

| Check | Reports |
|---|---|
| `HouseRules.AliasedRemoteCalls` | a remote call through a multi-segment module name |
| `HouseRules.BlockBody` | a `, do:` definition whose body spans several lines |
| `HouseRules.ConstantReadback` | a test whose whole body compares a call without arguments to a literal |
| `HouseRules.FlatCallArguments` | a remote call or a pipe inside the arguments of a remote call |
| `HouseRules.ForbiddenReference` | a module, remote function, `use` or local call in a path a rule closes to it |
| `HouseRules.GenericNames` | a function or module named with a generic container word |
| `HouseRules.MoxVerifyOnExit` | a test module that uses Mox without `setup :verify_on_exit!` |
| `HouseRules.NoDoPrefix` | a function whose name starts with `do_` |
| `HouseRules.NoInlineDisable` | a `# credo:disable` comment |
| `HouseRules.NoSleepInTests` | `Process.sleep/1` and `:timer.sleep/1` under `test/` |
| `HouseRules.NoThen` | `then/2` |
| `HouseRules.OneModulePerFile` | a second `defmodule` in a file under `lib/` |

`mix credo explain HouseRules.ForbiddenReference` prints the rule format. A project closes paths to names in its own `.credo.exs`:

```elixir
{HouseRules.ForbiddenReference,
 rules: [
   [names: [Req, {:httpc, :_}], outside: ["lib/my_app/http/"], message: "Outbound HTTP goes through MyApp.HTTP."],
   [names: [Mock, :with_mock], message: "Mox replaces Mock."]
 ]}
```

## Exceptions

A check is switched off for a path with Credo's `files` parameter, in `.credo.exs`:

```elixir
{HouseRules.NoSleepInTests, files: %{excluded: ["test/my_app/clock_test.exs"]}}
```

A check's own scope is its `paths` parameter, a list of path prefixes. `NoSleepInTests` covers `test/`, and the exclusion above leaves that scope as it is.

`HouseRules.NoInlineDisable` reports every `# credo:disable` comment, and no comment switches it off.

## Comment checks

The comment checks review every comment and documentation string against conventions anchored on NASA SWE-061:

> "Comments: An English description in the code that explains the logic of the code. (Quality code is usually self-documenting by default.) The use of quality commenting gives quality code better maintainability and easier understandability."
>
> [NASA Software Engineering Handbook, SWE-061, revision C](https://swehb.nasa.gov/display/SWEHBVC/SWE-061+-+Coding+Standards)

[docs/swe-061.md](docs/swe-061.md) lists the clauses and the convention for each. [docs/comment-corpora.md](docs/comment-corpora.md) records the rate of every convention in 13 reference corpora, with their SHAs.

A unit is one of:

- a run of `#` lines
- a comment trailing code on the same line
- a `<%!-- --%>` or `<!-- -->` comment in a `~H` sigil or a `.heex` file
- a paragraph or list entry of a `@moduledoc`, `@doc`, `@typedoc` or `@shortdoc` string

Indented samples, fenced blocks, tables and `iex>` lines are skipped. The word checks also skip inline code and quoted text.

Each convention is one check under `HouseRules.Comments`: `Register`, `CausalChain`, `Semicolon`, `Aside`, `Justification`, `Length`, `Divider`, `Addressee`, `Marker`, `CommentedCode`, `DocChannel`, `DurationUnit`, `Restatement`, `Suppression`, `FirstPerson`, `Placeholder`, `Provenance`, `Temporal`, `Caller`, `Narration`, `Signpost`, `Personification`, `ColonList`, `StrandedVerb`, `Vocabulary`, `Copula`, `Participle`, `Parallelism`, `Idiom`, `Filler`, `Intensifier`, `Vague`, `Emphasis`, `Question`, `Symbol`, `RepeatedWord`, `Language`. `mix credo explain HouseRules.Comments.Register` prints what a convention reports.

The comment checks cover `lib/`, `test/`, `config/` and `mix.exs` (their `paths` parameter), so a project lists `config/` and `mix.exs` under `files.included` in its `.credo.exs`. `HouseRules.Comments.Templates` reads the `.heex` files under `lib/`, which Credo does not load, and reports each offense with its convention's id.

These checks replace `mix comments` from [comment_review](https://github.com/oberernst/comment_review).
