defmodule IncidentWeb.AIClient do
  @moduledoc false

  @type similar_match :: %{
          incident_id: String.t(),
          title: String.t(),
          similarity: float(),
          summary: String.t(),
          root_cause: String.t()
        }

  def analyze_incident(incident) do
    req()
    |> Req.post(
      url: "/analyze",
      json: %{
        incident_id: incident.id,
        title: incident.title,
        source: incident.source,
        raw_logs: incident.raw_logs
      }
    )
    |> decode_response()
  end

  def search_similar(query) when is_binary(query) do
    req()
    |> Req.post(url: "/search-similar", json: %{query: query})
    |> decode_response()
  end

  defp req do
    Req.new(
      base_url: Application.get_env(:incident_web, :ai_service_url, "http://localhost:8000"),
      receive_timeout: 30_000
    )
  end

  defp decode_response({:ok, %Req.Response{status: status, body: body}})
       when status in 200..299 and is_map(body) do
    {:ok, body}
  end

  defp decode_response({:ok, %Req.Response{status: _status, body: %{"detail" => detail}}}) do
    {:error, detail}
  end

  defp decode_response({:ok, %Req.Response{status: status, body: body}}) do
    {:error, "AI service returned status #{status}: #{inspect(body)}"}
  end

  defp decode_response({:error, exception}) do
    {:error, Exception.message(exception)}
  end
end
