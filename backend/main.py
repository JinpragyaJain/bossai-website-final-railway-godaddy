import os
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from dotenv import load_dotenv
from database import init_db
from enquiry import router as enquiry_router

load_dotenv()


@asynccontextmanager
async def lifespan(app: FastAPI):
    init_db()
    yield


app = FastAPI(title="BossAI Backend API", version="1.0.0", lifespan=lifespan)

default_origins = [
    "https://bossaitech.com",
    "https://www.bossaitech.com",
    "http://localhost:3000",
    "http://127.0.0.1:3000",
]

env_origins = os.getenv("ALLOWED_ORIGINS", "").strip()
origins = (
    [o.strip() for o in env_origins.split(",") if o.strip()]
    if env_origins and env_origins != "*"
    else default_origins
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(enquiry_router)


@app.get("/")
def root():
    return {"service": "BossAI Backend API", "status": "running", "docs": "/docs"}


@app.get("/health")
def health_check():
    return {"status": "ok", "database": "neon-postgresql"}

