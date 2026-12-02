# Models

| model | provider/endpoint | context | effort | vision | notes |
|---|---|---|---|---|---|
| openai-compatible/zai-org/glm-5.3-flash | https://api-sf1-cdn.deploy.com/api/v1 (personal API, key MODEL_API_KEY) | 1M (user) | `high` set in env; TODO whether accepted | yes (user); VISION=on | MAX_OUTPUT_TOKENS 65536 (endpoint accepts up to ~1M); user's example uses temperature 0, top_p 0.95 (the harness does not send them) |
