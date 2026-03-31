"""
Run directory: repository root or web_design/backend
Dependencies: fastapi, uvicorn, python-multipart, anndata, numpy, pandas, scipy
Inputs: web_design/data/reference/*, uploaded h5ad files in web_design/data/uploads/
Outputs: JSON API responses, future derived results in web_design/data/derived/
"""

from fastapi import FastAPI, File, HTTPException, Query, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel

from .services.annotation import (
    annotate_program,
    load_annotation_store,
    resolve_api_key,
    upsert_annotation_record,
    write_annotation_store,
)
from .services.browser import get_browser_manifest, get_browser_program
from .services.expression import get_cached_program_payload, inspect_uploaded_h5ad, prepare_expression_cache, score_uploaded_h5ad
from .services.gwas import get_gwas_program
from .services.paths import WEB_ROOT, data_layout_manifest


app = FastAPI(title="GPD Website Backend", version="0.1.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


class ExpressionScoreRequest(BaseModel):
    upload_id: str
    program_id: str
    coordinate_preference: str | None = None


class ExpressionPrepareRequest(BaseModel):
    upload_id: str
    force: bool = False


class AnnotationRequest(BaseModel):
    provider: str
    model: str
    program_id: str
    api_key: str | None = None
    save_record: bool = False


@app.get("/health")
def healthcheck() -> dict:
    return {"status": "ready", "message": "Backend is reachable."}


@app.get("/api/health")
def api_healthcheck() -> dict:
    return {"status": "ready", "message": "Backend is reachable."}


@app.get("/api/site/manifest")
def site_manifest() -> dict:
    return {
        "status": "ready",
        "message": "Website directory and API contract manifest.",
        "payload": data_layout_manifest(),
    }


@app.get("/api/browser/manifest")
def browser_manifest() -> dict:
    return {
        "status": "ready",
        "message": "Browser manifest loaded from the web_design reference data root.",
        "payload": get_browser_manifest(),
    }


@app.get("/api/browser/program/{program_id}")
def browser_program(program_id: str) -> dict:
    return {
      "status": "ready",
      "message": f"Browser payload for {program_id}.",
      "payload": get_browser_program(program_id),
    }


@app.post("/api/annotate")
def annotate_program_api(request: AnnotationRequest) -> dict:
    provider = str(request.provider or "").strip()
    model = str(request.model or "").strip()
    program_id = str(request.program_id or "").strip()

    if not provider or not model or not program_id:
        raise HTTPException(
            status_code=400,
            detail="Fields `provider`, `model`, and `program_id` are required.",
        )

    api_key = resolve_api_key(provider, request.api_key)
    if not api_key:
        raise HTTPException(status_code=400, detail=f"Missing API key for provider `{provider}`.")

    try:
        record = annotate_program(
            program_id=program_id,
            provider=provider,
            model=model,
            api_key=api_key,
        )
        if request.save_record:
            store = load_annotation_store()
            upsert_annotation_record(store, record)
            write_annotation_store(store)
    except Exception as error:  # pragma: no cover - runtime-oriented path
        raise HTTPException(status_code=400, detail=str(error)) from error

    return {
        "ok": True,
        "status": "ready",
        "message": f"Annotation generated for {record['program_id']}.",
        "saved": bool(request.save_record),
        "record": {
            "program_id": record["program_id"],
            "provider": record["provider"],
            "provider_label": record["provider_label"],
            "model": record["model"],
            "generated_at": record["generated_at"],
            "confidence_level": record["confidence_level"],
            "program_mode": record.get("program_mode", ""),
            "pipeline_trace": record.get("pipeline_trace", {}),
            "structured": record.get("structured", {}),
            "markdown": record["markdown"],
        },
        "payload": {
            "saved": bool(request.save_record),
            "record": {
                "program_id": record["program_id"],
                "provider": record["provider"],
                "provider_label": record["provider_label"],
                "model": record["model"],
                "generated_at": record["generated_at"],
                "confidence_level": record["confidence_level"],
                "program_mode": record.get("program_mode", ""),
                "pipeline_trace": record.get("pipeline_trace", {}),
                "structured": record.get("structured", {}),
                "markdown": record["markdown"],
            },
        },
    }


@app.post("/api/expression/inspect")
async def expression_inspect(file: UploadFile = File(...)) -> dict:
    if not file.filename.lower().endswith(".h5ad"):
        raise HTTPException(status_code=400, detail="Only .h5ad uploads are supported.")

    try:
        payload = inspect_uploaded_h5ad(await file.read(), file.filename)
    except Exception as error:  # pragma: no cover - runtime-oriented path
        raise HTTPException(status_code=400, detail=str(error)) from error

    return {
        "status": "ready",
        "message": "h5ad file inspected successfully.",
        "payload": payload,
    }


@app.post("/api/expression/score")
def expression_score(request: ExpressionScoreRequest) -> dict:
    try:
        payload = score_uploaded_h5ad(
            upload_id=request.upload_id,
            program_id=request.program_id,
            coordinate_preference=request.coordinate_preference,
        )
    except Exception as error:  # pragma: no cover - runtime-oriented path
        raise HTTPException(status_code=400, detail=str(error)) from error

    return {
        "status": "ready",
        "message": f"Program score computed for {request.program_id}.",
        "payload": payload,
    }


@app.post("/api/expression/prepare")
def expression_prepare(request: ExpressionPrepareRequest) -> dict:
    try:
        payload = prepare_expression_cache(
            upload_id=request.upload_id,
            force=request.force,
        )
    except Exception as error:  # pragma: no cover - runtime-oriented path
        raise HTTPException(status_code=400, detail=str(error)) from error

    return {
        "status": "ready",
        "message": f"Program cache prepared for {request.upload_id}.",
        "payload": payload,
    }


@app.get("/api/expression/program/{upload_id}/{program_id}")
def expression_program(
    upload_id: str,
    program_id: str,
    coordinate_preference: str | None = Query(default=None),
) -> dict:
    try:
        payload = get_cached_program_payload(
            upload_id=upload_id,
            program_id=program_id,
            coordinate_preference=coordinate_preference,
        )
    except Exception as error:  # pragma: no cover - runtime-oriented path
        raise HTTPException(status_code=400, detail=str(error)) from error

    return {
        "status": "ready",
        "message": f"Cached program payload loaded for {program_id}.",
        "payload": payload,
    }


@app.get("/api/gwas/program/{program_id}")
def gwas_program(program_id: str) -> dict:
    return {
        "status": "scaffold",
        "message": f"GWAS scaffold payload for {program_id}.",
        "payload": get_gwas_program(program_id),
    }


app.mount(
    "/annotation-eval",
    StaticFiles(directory=str(WEB_ROOT / "annotation_eval" / "page"), html=True),
    name="annotation_eval",
)
app.mount("/", StaticFiles(directory=str(WEB_ROOT / "site"), html=True), name="site")
