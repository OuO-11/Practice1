from fastapi import FastAPI
from fastapi.responses import StreamingResponse
import ollama
import uvicorn

app = FastAPI()

# Async 전용 클라이언트를 사용하여 비동기 효율성을 높입니다.
client = ollama.AsyncClient(host="http://100.76.222.72:11434")

@app.get("/ask_stream")
async def ask_stream(prompt: str):
    async def generate():
        try:
            # async client와 await를 사용하여 비동기 스트리밍을 구현합니다.
            async for chunk in await client.generate(model='gemma2:9B', prompt=prompt, stream=True):
                yield chunk['response']
        except Exception as e:
            yield f"Error: {str(e)}"

    return StreamingResponse(generate(), media_type="text/plain")

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)