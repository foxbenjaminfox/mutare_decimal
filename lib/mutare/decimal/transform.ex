defmodule Mutare.Decimal.Transform do
  @moduledoc """
  :decimal_transform — removes Decimal value-transforming calls.

  The family replaces a value-transforming Decimal call with its input, testing whether
  removing the transformation causes a test failure:

      Decimal.normalize(num)        # -> num
      Decimal.apply_context(num)    # -> num
      Decimal.abs(num)              # -> num
      Decimal.negate(num)           # -> num
      Decimal.sqrt(num)             # -> num
      Decimal.round(num, places)    # -> num

  A pipe stage collapses to what is piped into it: `num |> Decimal.normalize()` -> `num`.
  """

  @behaviour Mutare.Mutator

  alias Mutare.Calls
  alias Mutare.Mutator.Mutation

  @decimal Calls.module_key(Decimal)

  @removable MapSet.new([
               {:abs, 1},
               {:negate, 1},
               {:sqrt, 1},
               {:normalize, 1},
               {:apply_context, 1},
               {:round, 1},
               {:round, 2},
               {:round, 3}
             ])

  @variants [:abs, :negate, :sqrt, :normalize, :apply_context, :round]

  @impl Mutare.Mutator
  @spec name() :: :decimal_transform
  def name, do: :decimal_transform

  @doc "The removed-function labels accepted by qualified mutare ignore directives."
  @impl Mutare.Mutator
  @spec variants() :: [atom()]
  def variants, do: @variants

  @impl Mutare.Mutator
  @spec mutate(Macro.t()) :: :skip | [Mutare.Mutator.mutation()]
  def mutate(node) do
    with {@decimal, fun, [first | _rest] = args, _rebuild} <- Calls.resolved_call(node),
         true <- MapSet.member?(@removable, {fun, length(args)}) do
      [Mutation.tagged(first, fun)]
    else
      _unmatched -> :skip
    end
  end
end
