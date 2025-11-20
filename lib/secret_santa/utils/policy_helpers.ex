defmodule SecretSanta.Utils.PolicyHelpers do
  @moduledoc """
  A collection of helper macros and functions to write coherent Ash policies
  """

  @doc """
  Injects the policy bypass for `AshAuthentication`
  """
  @spec aa_bypass() :: Macro.t()
  defmacro aa_bypass() do
    quote generated: true do
      bypass AshAuthentication.Checks.AshAuthenticationInteraction do
        authorize_if always()
      end
    end
  end

  @doc """
  Injects the default admin bypass policy statement
  """
  @spec admin_bypass() :: Macro.t()
  defmacro admin_bypass() do
    quote generated: true do
      # System will bypass anything
      bypass actor_attribute_equals(:admin, true) do
        authorize_if always()
      end
    end
  end

  @doc """
  Always allow the create action
  """
  @spec always_create() :: Macro.t()
  defmacro always_create() do
    quote generated: true do
      policy action_type(:create) do
        authorize_if always()
      end
    end
  end

  @doc """
  Injects the default system bypass policy statement
  """
  @spec system_bypass() :: Macro.t()
  defmacro system_bypass() do
    quote generated: true do
      # System will bypass anything
      bypass actor_attribute_equals(:system, true) do
        authorize_if always()
      end
    end
  end

  @doc false
  defmacro allow_all_if_actor_relates_via(path) do
    quote generated: true do
      # System will bypass anything
      policy always() do
        authorize_if relates_to_actor_via(unquote(path))
        authorize_if relating_to_actor(unquote(path))
        forbid_if always()
      end
    end
  end

  @doc false
  @spec __using__(opts :: Keyword.t()) :: Macro.t()
  defmacro __using__(_opts) do
    module = __MODULE__

    quote generated: true, location: :keep do
      require unquote(module)

      import unquote(module),
        only: [
          aa_bypass: 0,
          admin_bypass: 0,
          allow_all_if_actor_relates_via: 1,
          always_create: 0,
          system_bypass: 0,
        ]
    end
  end
end
