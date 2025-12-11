# Custom Health API Spec

GET /health

Response:
{
  "status": "ok|warning|critical",
  "cpu": <int>,
  "memory": <int>,
  "disk": <int>
}