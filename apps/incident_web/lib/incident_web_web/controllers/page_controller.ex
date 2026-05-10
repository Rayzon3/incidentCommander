defmodule IncidentWebWeb.PageController do
  use IncidentWebWeb, :controller

  def home(conn, _params) do
    redirect(conn, to: ~p"/incidents")
  end
end
