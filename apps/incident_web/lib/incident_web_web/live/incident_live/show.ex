defmodule IncidentWebWeb.IncidentLive.Show do
  use IncidentWebWeb, :live_view

  alias IncidentWeb.AIClient
  alias IncidentWeb.Incidents

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="space-y-8">
        <.header>
          {@incident.title}
          <:subtitle>
            Source: {@incident.source} • Created {Calendar.strftime(
              @incident.inserted_at,
              "%Y-%m-%d %H:%M"
            )}
          </:subtitle>
          <:actions>
            <.button variant="secondary" navigate={~p"/incidents"}>
              <.icon name="hero-arrow-left" /> Back
            </.button>
            <.button variant="ghost" navigate={~p"/incidents/#{@incident}/edit?return_to=show"}>
              <.icon name="hero-pencil-square" /> Edit
            </.button>
          </:actions>
        </.header>

        <div class="grid gap-4 lg:grid-cols-4">
          <article class="ic-card rounded-[1.25rem] p-5">
            <p class="ic-label">Status</p>
            <p class={[
              "mt-3 inline-flex",
              status_class(@incident.status)
            ]}>
              {@incident.status}
            </p>
          </article>
          <article class="ic-card rounded-[1.25rem] p-5">
            <p class="ic-label">Severity</p>
            <p class={[
              "mt-3 inline-flex",
              severity_class(@incident.severity)
            ]}>
              {@incident.severity || "pending"}
            </p>
          </article>
          <article class="ic-card rounded-[1.25rem] p-5 lg:col-span-2">
            <p class="ic-label">Tags</p>
            <div class="mt-3 flex flex-wrap gap-2">
              <span
                :for={tag <- @incident.tags}
                class="rounded-full bg-[#34343d] px-3 py-1 text-sm text-[#c7c4d7]"
              >
                {tag}
              </span>
              <span :if={Enum.empty?(@incident.tags)} class="text-sm text-[#908fa0]">
                No tags yet
              </span>
            </div>
          </article>
        </div>

        <div class="grid gap-6 xl:grid-cols-[1.2fr_0.8fr]">
          <section class="ic-card space-y-6 rounded-[1.5rem] p-6">
            <div>
              <p class="ic-label ic-label-cyan">Analysis Zone</p>
              <h2 class="mt-2 text-2xl font-semibold tracking-[-0.01em]">Root cause assessment</h2>
              <p class="mt-2 text-sm leading-6 text-[#c7c4d7]">
                The incident detail panel updates automatically when the Oban worker finishes the AI analysis.
              </p>
            </div>

            <div class="space-y-2">
              <h3 class="ic-label">Summary</h3>
              <p class="text-base leading-7 text-[#e4e1ed]">
                {@incident.summary || "Waiting for analysis."}
              </p>
            </div>

            <div class="space-y-2">
              <h3 class="ic-label">Root Cause</h3>
              <p class="text-base leading-7 text-[#e4e1ed]">
                {@incident.root_cause || "Pending analysis."}
              </p>
            </div>

            <div
              :if={@incident.error_message}
              class="rounded-[1rem] border border-[#ffb4ab33] bg-[rgba(147,0,10,0.22)] p-4 text-sm text-[#ffdad6]"
            >
              <p class="ic-label text-[#ffb4ab]">Analysis Error</p>
              <p class="mt-2">{@incident.error_message}</p>
            </div>

            <div class="grid gap-6 lg:grid-cols-2">
              <div>
                <h3 class="ic-label">Suggested Fixes</h3>
                <ul class="mt-3 space-y-2 text-sm leading-6">
                  <li
                    :for={fix <- @incident.suggested_fixes}
                    class="rounded-[1rem] border border-white/6 bg-[#292932] px-4 py-3 text-[#e4e1ed]"
                  >
                    {fix}
                  </li>
                  <li :if={Enum.empty?(@incident.suggested_fixes)} class="text-[#908fa0]">
                    No fixes yet
                  </li>
                </ul>
              </div>

              <div>
                <h3 class="ic-label">Commands To Run</h3>
                <ul class="mt-3 space-y-2 text-sm leading-6">
                  <li
                    :for={command <- @incident.commands_to_run}
                    class="ic-terminal rounded-[1rem] px-4 py-3"
                  >
                    {command}
                  </li>
                  <li :if={Enum.empty?(@incident.commands_to_run)} class="text-[#908fa0]">
                    No commands yet
                  </li>
                </ul>
              </div>
            </div>
          </section>

          <aside class="space-y-6">
            <section class="ic-card rounded-[1.5rem] p-6">
              <p class="ic-label ic-label-cyan">Logs Zone</p>
              <h2 class="mt-2 text-2xl font-semibold tracking-[-0.01em]">Raw Logs</h2>
              <pre class="ic-terminal mt-4 max-h-[30rem] overflow-auto rounded-[1rem] p-4 text-[13px] leading-6"><code>{@incident.raw_logs}</code></pre>
            </section>

            <section class="ic-card rounded-[1.5rem] p-6">
              <div class="flex items-center justify-between gap-4">
                <div>
                  <p class="ic-label">Correlation Zone</p>
                  <h2 class="mt-2 text-2xl font-semibold tracking-[-0.01em]">Similar Incidents</h2>
                </div>
                <.button variant="ghost" phx-click="refresh-similar">Refresh</.button>
              </div>
              <div class="mt-4 space-y-3">
                <article
                  :for={match <- @similar_incidents}
                  class="rounded-[1rem] border border-white/8 bg-[#292932] p-4"
                >
                  <div class="flex items-center justify-between gap-3">
                    <.link
                      navigate={~p"/incidents/#{match.incident_id}"}
                      class="font-semibold text-[#4cd7f6]"
                    >
                      {match.title}
                    </.link>
                    <span class="ic-mono text-xs font-semibold uppercase tracking-[0.2em] text-[#908fa0]">
                      {Float.round(match.similarity, 2)}
                    </span>
                  </div>
                  <p class="mt-3 text-sm text-[#e4e1ed]">{match.summary}</p>
                  <p class="mt-2 text-xs text-[#908fa0]">{match.root_cause}</p>
                </article>
                <p :if={Enum.empty?(@similar_incidents)} class="text-sm text-[#908fa0]">
                  No similar incidents yet.
                </p>
              </div>
            </section>
          </aside>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    incident = Incidents.get_incident!(id)
    if connected?(socket), do: Incidents.subscribe(id)

    {:ok,
     socket
     |> assign(:page_title, incident.title)
     |> assign(:incident, incident)
     |> assign(:similar_incidents, fetch_similar_incidents(incident))}
  end

  @impl true
  def handle_event("refresh-similar", _params, socket) do
    {:noreply,
     assign(socket, :similar_incidents, fetch_similar_incidents(socket.assigns.incident))}
  end

  @impl true
  def handle_info({_event, incident}, socket) do
    {:noreply,
     socket
     |> assign(:incident, incident)
     |> assign(:similar_incidents, fetch_similar_incidents(incident))}
  end

  defp fetch_similar_incidents(%{status: status}) when status in ["analyzing", "pending"], do: []

  defp fetch_similar_incidents(incident) do
    query =
      [incident.summary, incident.root_cause, incident.raw_logs]
      |> Enum.reject(&is_nil/1)
      |> Enum.join("\n")

    case AIClient.search_similar(query) do
      {:ok, %{"matches" => matches}} ->
        matches
        |> Enum.map(fn match ->
          %{
            incident_id: match["incident_id"],
            title: match["title"],
            similarity: match["similarity"],
            summary: match["summary"],
            root_cause: match["root_cause"]
          }
        end)
        |> Enum.reject(&(&1.incident_id == incident.id))

      _ ->
        []
    end
  end

  defp status_class("resolved"), do: "ic-status bg-[#123f31] text-[#78f0c6]"
  defp status_class("failed"), do: "ic-status bg-[#4a171d] text-[#ffb4ab]"
  defp status_class("analyzing"), do: "ic-status bg-[#49370f] text-[#ffd166]"
  defp status_class(_), do: "ic-status bg-[#34343d] text-[#c7c4d7]"

  defp severity_class("critical"), do: "ic-status bg-[#93000a] text-[#ffdad6]"
  defp severity_class("high"), do: "ic-status bg-[#703700] text-[#ffdcc5]"
  defp severity_class("medium"), do: "ic-status bg-[#4f3e15] text-[#ffcb66]"
  defp severity_class("low"), do: "ic-status bg-[#123f31] text-[#78f0c6]"
  defp severity_class(_), do: "ic-status bg-[#34343d] text-[#c7c4d7]"
end
