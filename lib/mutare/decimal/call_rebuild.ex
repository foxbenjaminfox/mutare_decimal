defmodule Mutare.Decimal.CallRebuild do
  @moduledoc false

  alias Mutare.AST

  @type rebuild :: (atom(), [Macro.t()] -> Macro.t())

  @spec decimal(Macro.t(), atom(), [Macro.t()], rebuild()) :: rebuild()
  # The import resolves the original name/arity, but a changed signature can
  # collide with a local definition or another import. The qualified call keeps the
  # original call's meta, as Mutare's own requalifying rebuild does.
  def decimal({fun, meta, args}, original_fun, original_args, rebuild)
      when is_atom(fun) and is_list(args) do
    fn new_fun, new_args ->
      if new_fun != original_fun or length(new_args) != length(original_args) do
        {{:., [], [AST.absolute_alias([:Decimal]), new_fun]}, meta, new_args}
      else
        rebuild.(new_fun, new_args)
      end
    end
  end

  def decimal(_node, _original_fun, _original_args, rebuild), do: rebuild

  @doc false
  # Meta-insensitive structural equality, for skipping operand reversals whose
  # operands are the same written expression (the reversal re-renders the
  # original program).
  @spec same_node?(Macro.t(), Macro.t()) :: boolean()
  def same_node?(left, right), do: strip(left) == strip(right)

  defp strip(node) do
    Macro.prewalk(node, fn
      {form, meta, args} when is_list(meta) -> {form, [], args}
      other -> other
    end)
  end
end
