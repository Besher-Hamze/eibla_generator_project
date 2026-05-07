"""
خادم FastAPI يقرأ المشاريع من Excel (العنوان، الوصف، التقنيات).

التشغيل من هذا المجلد:
    pip install -r requirements.txt
    python server.py

ثم: http://localhost:8000
"""

from pathlib import Path
from typing import List

import requests
from fastapi import FastAPI, HTTPException
from fastapi.responses import FileResponse
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from chat import (
    initialize_vectordb,
    search_similar,
    search_projects,
    generate_response,
    format_history,
    DEFAULT_MODEL,
    TOP_K,
)

BASE_DIR = Path(__file__).resolve().parent
OLLAMA_TAGS_URL = "http://localhost:11434/api/tags"

app = FastAPI(title="مولد مشاريع التخرج - Excel")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

vectordb = None


class Message(BaseModel):
    role: str
    content: str


class ChatRequest(BaseModel):
    query: str
    history: List[Message] = []
    model: str = DEFAULT_MODEL


class SearchRequest(BaseModel):
    query: str
    k: int = 3


@app.on_event("startup")
def startup_event():
    global vectordb
    print("⏳ جاري تحميل قاعدة البيانات...")
    vectordb = initialize_vectordb()
    if vectordb:
        print("✅ الخادم جاهز على http://localhost:8000")
    else:
        print("⚠️ فشل تحميل قاعدة البيانات.")


@app.get("/")
def index():
    return FileResponse(BASE_DIR / "index.html")


@app.post("/api/chat")
def chat(request: ChatRequest):
    if vectordb is None:
        raise HTTPException(
            status_code=500,
            detail="قاعدة البيانات المتجهة غير مهيأة بعد.",
        )

    context = search_similar(request.query, vectordb, k=TOP_K)
    history_dicts = [m.model_dump() for m in request.history]
    history_text = format_history(history_dicts)

    response = generate_response(
        request.query,
        context,
        history_text,
        request.model,
    )

    return {"message": response}


@app.post("/api/search")
def search(request: SearchRequest):
    if vectordb is None:
        raise HTTPException(
            status_code=500,
            detail="قاعدة البيانات المتجهة غير مهيأة بعد.",
        )

    k = max(1, min(request.k, 10))
    results = search_projects(request.query, vectordb, k=k)
    return {"query": request.query, "count": len(results), "results": results}


@app.get("/api/health")
def health():
    return {"status": "ok", "db_loaded": vectordb is not None}


@app.get("/api/models")
def get_models():
    try:
        res = requests.get(OLLAMA_TAGS_URL, timeout=5)
        res.raise_for_status()
        data = res.json()
        models = sorted([m["name"] for m in data.get("models", [])])
        if not models:
            models = [DEFAULT_MODEL]
        default = DEFAULT_MODEL if DEFAULT_MODEL in models else models[0]
        return {"models": models, "default": default}
    except Exception as e:
        return {
            "models": [DEFAULT_MODEL],
            "default": DEFAULT_MODEL,
            "error": f"تعذر الاتصال بـ Ollama: {str(e)}",
        }


if __name__ == "__main__":
    import uvicorn

    uvicorn.run("server:app", host="0.0.0.0", port=8000)
