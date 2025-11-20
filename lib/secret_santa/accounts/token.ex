defmodule SecretSanta.Accounts.Token do
  @moduledoc """
  Authentication tokens.
  """

  use SecretSanta.Resource,
    skip_docs?: true,
    domain: SecretSanta.Accounts,
    authorizers: [Ash.Policy.Authorizer],
    data_layer: AshPostgres.DataLayer,
    extensions: [
      AshAuthentication.TokenResource,
    ]

  # If using policies, add the following bypass:
  policies do
    # AshAuthentication itself
    bypass AshAuthentication.Checks.AshAuthenticationInteraction do
      authorize_if always()
    end
  end

  postgres do
    repo SecretSanta.Repo
    table "account_tokens"
  end
end
