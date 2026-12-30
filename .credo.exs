%{
  configs: [
    %{
      name: "default",
      files: %{
        included: ["lib/", "test/", "mix.exs"],
        excluded: [~r"/_build/", ~r"/deps/"]
      },
      strict: true,
      checks: %{
        extra: [
          {HouseRules.AliasedRemoteCalls, []},
          {HouseRules.BlockBody, []},
          {HouseRules.ConstantReadback, []},
          {HouseRules.FlatCallArguments, []},
          {HouseRules.GenericNames, []},
          {HouseRules.MoxVerifyOnExit, []},
          {HouseRules.NoDoPrefix, []},
          {HouseRules.NoInlineDisable, []},
          {HouseRules.NoSleepInTests, []},
          {HouseRules.NoThen, []},
          {HouseRules.OneModulePerFile, []},
          {HouseRules.Comments.Templates, []},
          {HouseRules.Comments.Register, []},
          {HouseRules.Comments.CausalChain, []},
          {HouseRules.Comments.Semicolon, []},
          {HouseRules.Comments.Aside, []},
          {HouseRules.Comments.Justification, []},
          {HouseRules.Comments.Length, []},
          {HouseRules.Comments.Divider, []},
          {HouseRules.Comments.Addressee, []},
          {HouseRules.Comments.Marker, []},
          {HouseRules.Comments.CommentedCode, []},
          {HouseRules.Comments.DocChannel, []},
          {HouseRules.Comments.DurationUnit, []},
          {HouseRules.Comments.Restatement, []},
          {HouseRules.Comments.Suppression, []},
          {HouseRules.Comments.FirstPerson, []},
          {HouseRules.Comments.Placeholder, []},
          {HouseRules.Comments.Provenance, []},
          {HouseRules.Comments.Temporal, []},
          {HouseRules.Comments.Caller, []},
          {HouseRules.Comments.Narration, []},
          {HouseRules.Comments.Signpost, []},
          {HouseRules.Comments.Personification, []},
          {HouseRules.Comments.ColonList, []},
          {HouseRules.Comments.StrandedVerb, []},
          {HouseRules.Comments.Vocabulary, []},
          {HouseRules.Comments.Copula, []},
          {HouseRules.Comments.Participle, []},
          {HouseRules.Comments.Parallelism, []},
          {HouseRules.Comments.Idiom, []},
          {HouseRules.Comments.Filler, []},
          {HouseRules.Comments.Intensifier, []},
          {HouseRules.Comments.Vague, []},
          {HouseRules.Comments.Emphasis, []},
          {HouseRules.Comments.Question, []},
          {HouseRules.Comments.Symbol, []},
          {HouseRules.Comments.RepeatedWord, []},
          {HouseRules.Comments.Language, []}
        ]
      }
    }
  ]
}
