defmodule IncidentWebWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use IncidentWebWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://hexdocs.pm/phoenix/scopes.html)"

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class="ic-shell min-h-screen">
      <header class="ic-nav">
        <div class="mx-auto flex max-w-[1440px] items-center justify-between gap-6 px-6 py-5">
          <a href={~p"/incidents"} class="flex items-center gap-4">
            <div class="ic-glow-primary flex size-11 items-center justify-center rounded-xl border border-white/10 bg-[linear-gradient(180deg,rgba(128,131,255,0.35),rgba(19,19,27,0.92))]">
              <span class="ic-mono text-sm font-semibold tracking-[0.14em] text-[#c0c1ff]">AIC</span>
            </div>
            <div>
              <p class="ic-label">AI Incident Commander</p>
              <p class="text-sm font-medium text-[#e4e1ed]">Realtime diagnosis command center</p>
            </div>
          </a>

          <div class="flex items-center gap-3">
            <.button variant="secondary" navigate={~p"/incidents"}>Incident Queue</.button>
            <.button variant="ghost" navigate={~p"/incidents/new"}>Create Incident</.button>
          </div>
        </div>
      </header>

      <main class="px-4 py-8 sm:px-6 lg:px-8 xl:px-10">
        <div class="mx-auto max-w-[1440px] space-y-6">
          {render_slot(@inner_block)}
        </div>
      </main>

      <.flash_group flash={@flash} />
    </div>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end
end
