from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from routers import strategy, battle_ws, commentary

app = FastAPI(
    title="AI Arena Server",
    description="자연어 전략 → 행동 트리 변환 + 실시간 전투 서버",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(strategy.router)
app.include_router(battle_ws.router)
app.include_router(commentary.router)


@app.get("/")
async def root():
    return {"message": "AI Arena Server is running", "version": "1.0.0"}


@app.get("/health")
async def health():
    return {"status": "ok"}


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("main:app", host="0.0.0.0", port=8001, reload=True)
