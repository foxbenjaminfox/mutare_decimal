defmodule Mutare.Decimal.DivRemTest do
  use ExUnit.Case, async: true

  import Mutare.Test

  alias Mutare.Decimal.DivRem

  @mutators [DivRem]

  defp diffs(source), do: diffs_for(source, @mutators, :decimal_div_rem)

  defp module_with(body) do
    """
    defmodule DecimalDivRemSample do
      #{body}
    end
    """
  end

  describe "div_rem tuple-order mutation" do
    test "Decimal.div_rem/2 becomes remainder then integer quotient" do
      assert diffs(module_with("def calc(a, b), do: Decimal.div_rem(a, b)")) ==
               [
                 {"Decimal.div_rem(a, b)",
                  "case Decimal.div_rem(a, b) do\n  {quotient, remainder} -> {remainder, quotient}\nend"}
               ]
    end

    test "swaps the result while evaluating each piped operand once in order" do
      source = module_with("def calc(left, right), do: left.() |> Decimal.div_rem(right.())")
      {[module], mutants} = compile_metamutant(source, @mutators)

      calculate = fn ->
        result =
          module.calc(
            fn ->
              send(self(), {:operand, :left})
              5
            end,
            fn ->
              send(self(), {:operand, :right})
              2
            end
          )

        assert_received {:operand, first}
        assert_received {:operand, second}
        refute_received {:operand, _}
        assert {first, second} == {:left, :right}
        result
      end

      assert observe_mutant(
               mutants,
               {"left.() |> Decimal.div_rem(right.())", ~r/^case /},
               calculate
             ) == {{Decimal.new(2), Decimal.new(1)}, {Decimal.new(1), Decimal.new(2)}}
    end
  end

  describe "written forms" do
    test "an aliased Decimal call keeps the alias" do
      source = """
      defmodule DecimalDivRemAliasSample do
        alias Decimal, as: D
        def calc(a, b), do: D.div_rem(a, b)
      end
      """

      assert diffs(source) == [
               {"D.div_rem(a, b)",
                "case D.div_rem(a, b) do\n  {quotient, remainder} -> {remainder, quotient}\nend"}
             ]
    end

    test "an imported Decimal call stays bare as the case subject" do
      source = """
      defmodule DecimalDivRemImportSample do
        import Decimal
        def calc(a, b), do: div_rem(a, b)
      end
      """

      assert diffs(source) == [
               {"div_rem(a, b)",
                "case div_rem(a, b) do\n  {quotient, remainder} -> {remainder, quotient}\nend"}
             ]
    end

    test "a piped call becomes the case subject over the whole pipe" do
      assert diffs(module_with("def calc(a, b), do: a |> Decimal.div_rem(b)")) ==
               [
                 {"a |> Decimal.div_rem(b)",
                  "case a |> Decimal.div_rem(b) do\n  {quotient, remainder} -> {remainder, quotient}\nend"}
               ]
    end
  end

  describe "scope and metadata" do
    test "skips non-Decimal calls and wrong arities" do
      assert diffs(module_with("def calc(a, b), do: Other.div_rem(a, b)")) == []
      assert diffs(module_with("def calc(a, b, c), do: Decimal.div_rem(a, b, c)")) == []
    end

    test "declares tuple-order variants" do
      assert DivRem.variants() == [:tuple_order]
    end

    test "tags the mutation by tuple order" do
      result =
        Mutare.transform_string(module_with("def calc(a, b), do: Decimal.div_rem(a, b)"),
          mutators: @mutators
        )

      assert Enum.map(result.mutants, & &1.variant) == [["tuple_order"]]
    end

    test "qualified ignore suppresses the tuple-order mutation" do
      result =
        Mutare.transform_string(
          module_with(
            "def calc(a, b), do: Decimal.div_rem(a, b) # mutare:ignore[decimal_div_rem:tuple_order]"
          ),
          mutators: @mutators
        )

      assert [%{ignored: true, variant: ["tuple_order"]}] = result.mutants
    end

    test "every div_rem mutant compiles" do
      source = module_with("def calc(a, b), do: Decimal.div_rem(a, b)")

      assert_metamutant_compiles(source, @mutators)
    end

    test "an imported div_rem mutant compiles" do
      source = """
      defmodule DecimalDivRemImportedCompileSample do
        import Decimal
        def calc(a, b), do: div_rem(a, b)
      end
      """

      assert_metamutant_compiles(source, @mutators)
    end
  end
end
