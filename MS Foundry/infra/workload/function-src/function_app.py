import json

import azure.functions as func

app = func.FunctionApp(http_auth_level=func.AuthLevel.ANONYMOUS)


@app.route(route="whoami", methods=["GET"])
def whoami(req: func.HttpRequest) -> func.HttpResponse:
    """Testendpoint; die eigentliche Absicherung erfolgt durch Easy Auth."""
    user = req.headers.get("x-ms-client-principal-name")
    if not user:
        return func.HttpResponse(
            "Kein Entra-Principal gefunden. Easy Auth pruefen.",
            status_code=401,
        )

    return func.HttpResponse(
        json.dumps({"message": "Entra ID und Function App funktionieren.", "user": user}),
        mimetype="application/json",
        status_code=200,
    )
